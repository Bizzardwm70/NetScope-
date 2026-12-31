# -*- coding: utf-8 -*-
"""NetScope CONF 配置包校验工具（离线解析 + 可选在线探测）。

用法:
    python tools/verify_confs.py            # 仅离线校验格式与 catalog 一致性
    python tools/verify_confs.py --online   # 额外用 curl 探测下行 / 上行地址
"""
import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

PACK = Path(__file__).resolve().parent.parent
ALLOWED_MODES = {"download", "upload", "both"}
UPLOAD_URL = "https://speed.cloudflare.com/__up"


def parse_conf(text):
    """与 Android / HarmonyOS / iOS 三端一致的最小解析实现。"""
    values = {}
    errors = []
    for index, raw in enumerate(text.splitlines(), start=1):
        line = raw.split("#", 1)[0].split(";", 1)[0].strip()
        if not line or line.startswith("["):
            continue
        match = re.search(r"[=:]", line)
        if not match:
            errors.append(f"第 {index} 行格式错误: {line}")
            continue
        key = re.sub(r"[\s_-]", "", line[: match.start()].strip().lower())
        value = line[match.end():].strip().strip("\"'")
        values[key] = value

    config = {"errors": errors, "raw": values}

    def int_of(keys):
        for key in keys:
            if key not in values:
                continue
            try:
                n = int(values[key])
            except ValueError:
                errors.append(f"{key} 需要非负整数: {values[key]}")
                return None
            if n < 0:
                errors.append(f"{key} 不能为负数")
                return 0
            return n
        return None

    config["seconds"] = int_of(["seconds", "duration", "durationsec", "time", "testseconds"]) or 0
    config["limit_mb"] = int_of(["limitmb", "datalimitmb", "maxmb", "trafficlimitmb", "mb"]) or 0
    if values.get("unlimited", "").lower() in {"true", "1", "yes", "on"}:
        config["seconds"] = 0
        config["limit_mb"] = 0
    if config["seconds"] > 600:
        errors.append("seconds 超过 600，解析器会截断为 600")
        config["seconds"] = 600
    if config["limit_mb"] > 100000:
        errors.append("limit_mb 超过 100000，解析器会截断")
        config["limit_mb"] = 100000

    mode = (values.get("mode") or values.get("testmode") or "both").lower()
    if mode not in ALLOWED_MODES:
        errors.append(f"mode 应为 download / upload / both: {mode}")
        mode = "both"
    config["mode"] = mode

    config["connections"] = int_of(["connections", "threads", "concurrency"]) or 1
    if not 1 <= config["connections"] <= 4:
        errors.append("connections 范围 1~4")
        config["connections"] = 1

    default_down = "https://speed.cloudflare.com/__down?bytes=100000000"
    server = values.get("server", "")
    base = (values.get("server") or values.get("url") or "").rstrip("/")
    config["download_url"] = (
        values.get("downloadurl")
        or values.get("downurl")
        or (f"{base}/__down?bytes=100000000" if base else default_down)
    )
    config["upload_url"] = (
        values.get("uploadurl")
        or values.get("upurl")
        or (f"{base}/__up" if base else UPLOAD_URL)
    )
    for key in ("download_url", "upload_url"):
        if not config[key].startswith(("http://", "https://")):
            errors.append(f"{key} 需以 http(s):// 开头: {config[key]}")
    del server
    return config


def check_offline():
    catalog = json.loads((PACK / "catalog.json").read_text(encoding="utf-8"))
    indexed = {item["file"]: item for item in catalog["items"]}
    indexed[catalog["upload_endpoint"]["file"]] = {
        "mode": "upload",
        "url": catalog["upload_endpoint"]["url"],
    }
    problems = []
    seen = set()
    for path in sorted(PACK.rglob("*.conf")):
        rel = path.relative_to(PACK).as_posix()
        seen.add(rel)
        text = path.read_text(encoding="utf-8")
        if text.startswith("\ufeff"):
            problems.append(f"{rel}: 含 UTF-8 BOM，建议去掉")
        config = parse_conf(text)
        if config["errors"]:
            problems.append(f"{rel}: 解析错误 {config['errors']}")
        if config["mode"] == "both":
            problems.append(f"{rel}: 不应使用 mode=both（v1.3.0 测不到上行）")
        if config["connections"] != 1:
            problems.append(f"{rel}: connections 预期为 1: {config['connections']}")
        if config["seconds"] != 30 or config["limit_mb"] != 0:
            problems.append(f"{rel}: 预期 seconds=30 / limit_mb=0")
        if config["upload_url"] != UPLOAD_URL:
            problems.append(f"{rel}: upload_url 应为 {UPLOAD_URL}")
        item = indexed.get(rel)
        if item is None:
            problems.append(f"{rel}: catalog.json 中没有对应条目")
            continue
        if item["mode"] != config["mode"]:
            problems.append(f"{rel}: catalog mode={item['mode']} 与文件 mode={config['mode']} 不一致")
        expected_url = config["upload_url"] if config["mode"] == "upload" else config["download_url"]
        if item["url"] != expected_url:
            problems.append(f"{rel}: catalog url 与配置中的测速地址不一致")
    for rel in indexed:
        if rel not in seen:
            problems.append(f"catalog.json 指向的 {rel} 不存在")

    items = [i for i in catalog["items"] if i["vendor"] != "基线"]
    vendors = []
    for item in items:
        if item["vendor"] not in vendors:
            vendors.append(item["vendor"])
    print(f"configs: {len(seen)} 个 .conf；资源条目: {len(items)} 个；厂商: {' / '.join(vendors)}；上行: 1 个")
    if problems:
        print("FAIL")
        for p in problems:
            print("  -", p)
        return False
    print("OK 离线校验通过：格式、默认参数、catalog 文件 / 模式 / URL 全部一致")
    return True


def curl_headers(args, timeout):
    try:
        proc = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="ignore", timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as exc:
        return None, str(exc)
    header = proc.stdout.replace("\r", "")
    statuses = re.findall(r"(?m)^HTTP/[^ ]+ +([0-9]+)", header)
    return (int(statuses[-1]) if statuses else None), proc.stderr.strip()


def check_online():
    curl = shutil.which("curl")
    if not curl:
        print("SKIP 在线校验：未找到 curl")
        return True
    catalog = json.loads((PACK / "catalog.json").read_text(encoding="utf-8"))
    ok = True
    for item in catalog["items"]:
        url = item["url"]
        if url.startswith("https://speed.cloudflare.com/__down"):
            url = "https://speed.cloudflare.com/__down?bytes=1000000"
            extra = []
        else:
            extra = ["-r", "0-1023"]
        status, err = curl_headers(
            [curl, "-sS", "-L", "-m", "40", "-o", "NUL", "-D", "-", "-A", "NetScope/1.2", *extra, url], 50
        )
        good = status in (200, 206)
        ok = ok and good
        print(f"  [{'OK' if good else 'FAIL'}] {item['file']}: HTTP {status}" + (f" ({err[:80]})" if err else ""))
    payload = PACK / "tools" / "_upload_1m.bin"
    try:
        payload.write_bytes(b"0" * 1048576)
        status, err = curl_headers(
            [
                curl, "-sS", "-m", "40", "-o", "NUL", "-D", "-", "-A", "NetScope/1.2",
                "-H", "Content-Type: application/octet-stream", "-H", "Transfer-Encoding: chunked",
                "-X", "POST", "--data-binary", f"@{payload}", catalog["upload_endpoint"]["url"],
            ],
            50,
        )
        good = status == 200
        ok = ok and good
        print(f"  [{'OK' if good else 'FAIL'}] {catalog['upload_endpoint']['file']}: HTTP {status}" + (f" ({err[:80]})" if err else ""))
    finally:
        payload.unlink(missing_ok=True)
    print("OK 在线校验通过" if ok else "FAIL 在线校验存在失败项")
    return ok


def main():
    parser = argparse.ArgumentParser(description="校验 NetScope CONF 配置包")
    parser.add_argument("--online", action="store_true", help="额外用 curl 探测下行 / 上行地址")
    args = parser.parse_args()
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ok = check_offline()
    if args.online:
        ok = check_online() and ok
    raise SystemExit(0 if ok else 1)


if __name__ == "__main__":
    main()
