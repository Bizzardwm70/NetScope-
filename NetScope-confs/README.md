# NetScope 测速 CONF 配置包

面向国内主流网站真实资源的 NetScope 测速配置：阿里、百度、腾讯、米哈游（安装器 + 游戏包）、字节跳动（抖音安装包），另附网易云音乐与 Cloudflare 通用基线。所有地址均在 **2027-01-01** 以 `User-Agent: NetScope/1.2` 实测可访问（下行 HTTP 200/206，Cloudflare 上行分块 POST 返回 200）。

## 快速开始

1. 把需要的 `.conf` 文件传到手机（或直接复制文件文本）。
2. 打开 NetScope → **测速** → **测速设置** → **CONF** → **导入 .conf**（或粘贴）→ **应用 CONF**。
3. 顶部出现测速上限（默认 30 秒），点 **开始测速**，看实时下行与近 30 秒趋势。
4. 测完下行后，导入 `upload/cloudflare-upload.conf` 点开始，测上行；对比两次结果即可。

> 默认 `seconds=30`、`limit_mb=0`、`connections=1`、`mode=download`。下行达到 30 秒即自动停止，不需要下完 7 GiB 的游戏包。

## 测试矩阵

| 厂商 | 资源 | 类型 | 大小 | 配置文件 | 方向 · 源站 |
| --- | --- | --- | --- | --- | --- |
| 阿里 | 阿里云镜像站 · Ubuntu 索引包 | 系统镜像 | 39.3 MiB | `aliyun/aliyun-mirror-ubuntu-ls-lr-download.conf` | 下行 · `mirrors.aliyun.com` |
| 阿里 | 钉钉 Windows 安装包 8.2.0 | 安装包 | 438.9 MiB | `aliyun/aliyun-dingtalk-win-download.conf` | 下行 · `dtapp-cast.dingtalk.com` |
| 百度 | 百度网盘 Windows 安装包 8.10.3.102 | 安装包 | 503.9 MiB | `baidu/baidu-netdisk-win-download.conf` | 下行 · `issuepcdn.baidupcs.com` |
| 腾讯 | 微信 Windows 安装包（最新） | 安装包 | 270.0 MiB | `tencent/tencent-wechat-win-download.conf` | 下行 · `dldir1.qq.com` |
| 腾讯 | 腾讯云镜像站 · Ubuntu 索引包 | 系统镜像 | 39.4 MiB | `tencent/tencent-cloud-mirror-ubuntu-ls-lr-download.conf` | 下行 · `mirrors.cloud.tencent.com` |
| 米哈游 | 原神 Windows 官方安装器（2026-10-27 构建） | 游戏安装器 | 225.1 MiB | `mihoyo/mihoyo-genshin-setup-download.conf` | 下行 · `autopatchcn.yuanshen.com` |
| 米哈游 | 崩坏：星穹铁道 4.4.0 游戏包 001 | 游戏资源 | 7.0 GiB | `mihoyo/mihoyo-starrail-4.4.0-game-download.conf` | 下行 · `autopatchcn.bhsr.com` |
| 米哈游 | 绝区零 3.3.0 预下载游戏包 001 | 游戏资源 | 7.7 GiB | `mihoyo/mihoyo-zzz-3.3.0-predownload-game-download.conf` | 下行 · `autopatchcn.juequling.com` |
| 字节跳动 | 抖音 Windows 客户端 8.8.1 x64 | 安装包 | 363.3 MiB | `bytedance/bytedance-douyin-win-x64-download.conf` | 下行 · `lf-douyin-pc-web.douyinstatic.com` |
| 网易 | 网易云音乐 Windows 安装包（最新版跳转） | 安装包 | 144.9 MiB | `netease/netease-cloudmusic-win-download.conf` | 下行 · `music.163.com` |
| 基线 | Cloudflare 100 MB 下行基线 | 通用基线 | 95.4 MiB | `baseline/cloudflare-download-100mb.conf` | 下行 · `speed.cloudflare.com` |
| 通用 | Cloudflare 公开上行端点（所有站点共用） | 上行测速 | — | `upload/cloudflare-upload.conf` | 上行 · `speed.cloudflare.com` |

大小按校验时 `Content-Range` / `Content-Length` 计算；游戏分包与跳转端点会随版本变化。

## 上下行怎么测（重要）

- **下行**：每个站点配置都是 `mode=download`，真实读取该站点 CDN 上的安装包、镜像索引或游戏包分卷，测的是“到该网站资源的下载速度”。
- **上行**：这些静态资源 CDN（腾讯 COS/CDN、百度 PCDN、阿里 CDN、米哈游 CDN、字节 CDN 等）只提供文件下载，**不提供免登录的匿名上传接口**，所以无法把上行流量发到同一 CDN。上行统一用 `upload/cloudflare-upload.conf`，向 Cloudflare 公开测速端点 `https://speed.cloudflare.com/__up` 连续分块 POST；这是本包实测可用、可无限持续发送的通用上行端点。
- 因此每个站点是“**站点下行 + Cloudflare 上行**”两次独立测试，而不是一条配置里同时跑完。每个下载配置里已经写好同样的 `upload_url`：不想另导文件时，把 `mode=download` 改成 `mode=upload` 再应用，就能直接测上行（流量发往 Cloudflare）。
- 上下行结果分开记录：先导入 `*-download.conf` 记下行，再导入 `upload/cloudflare-upload.conf` 记上行。IPv4 / IPv6、Wi-Fi 名称与协商速率、蜂窝运营商/制式/频段等标注由 NetScope 自动读取，不受 CONF 影响。

## 为什么没有 `mode=both`

当前已安装的 **v1.3.0** 中，`mode=both` 的下载阶段会一直占用全部时长 / 流量额度（`seconds=0` 时更会持续下载），上行阶段实际拿不到时间片，`both` 测不到上行。因此本包拆成独立的 `mode=download` 和 `mode=upload` 两份配置，v1.3.0 可直接使用。若后续版本把时间 / 流量额度分给下载与上行两个阶段，再把 `download_url` 与 `upload_url` 合进同一个 `mode=both` 配置即可。

## 参数说明

| 键 | 默认 | 说明 |
| --- | --- | --- |
| `seconds` | `30` | 测速时长（秒），上限 600；设 `0` 且 `limit_mb=0` 为不限时，需手动停止 |
| `limit_mb` | `0` | 流量上限（MB），`0` 为不按流量限制；与时长上限先到先停；例如 `100` 约等于 100 MB |
| `mode` | `download` / `upload` | `download` 只测下行，`upload` 只测上行；本包不使用 `both`（原因见上） |
| `connections` | `1` | 并发连接数 1~4；单流便于横向对比，想压满高带宽可改 2 或 4 |
| `download_url` | 站点资源 | 下行地址；上行配置里不会使用 |
| `upload_url` | Cloudflare `__up` | 上行地址；下载配置里不会使用，只用于改成 `mode=upload` 时 |

兼容别名（`duration`、`data_limit_mb`、`threads` 等）与其他写法见根目录 [README](../README.md#conf-测速配置)。

## 文件结构

```text
NetScope-confs/
├── README.md                 # 本说明
├── catalog.json              # 机器可读清单（URL、大小、状态、来源）
├── aliyun/                   # 阿里：镜像索引 + 钉钉安装包
├── baidu/                    # 百度：百度网盘安装包
├── tencent/                  # 腾讯：微信安装包 + 腾讯云镜像
├── mihoyo/                   # 米哈游：原神安装器、星穹铁道/绝区零游戏包
├── bytedance/                # 字节跳动：抖音 x64 客户端
├── netease/                  # 网易：网易云音乐安装包
├── baseline/                 # Cloudflare 100 MB 下行基线
├── upload/                   # Cloudflare 通用上行
└── tools/verify_confs.py     # 配置格式与清单一致性校验
```

## 校验与维护

- 下行验证：使用 `NetScope/1.2` UA 发起 `Range: bytes=0-1023` 请求，确认最终 HTTP 200/206 并记录 `Content-Range` 中的文件大小；Cloudflare 下行不支持 Range，改用普通 GET 验证前 1 MB（`bytes=1000000`）；Cloudflare 上行用 1 MiB 分块 `POST` 验证，响应头 `cf-meta-upload-bytes: 1048576`。
- 安装包与游戏包换版本后会更换路径。若测速报 `HTTP 404` / `HTTP 403`，需要更新 `download_url`。米哈游游戏包可用官方启动器接口刷新：`https://hyp-api.mihoyo.com/hyp/hyp-connect/api/getGamePackages?launcher_id=jGHBHlcOq1&game_ids%5B%5D=<game_id>`，其中星穹铁道 `64kMb5iAWu`、绝区零 `x6znKlJ0xK`；原神安装器解析端点为 `https://ys-api.mihoyo.com/event/download_porter/link/ys_cn/official/pc_default`。
- 离线校验：`python tools/verify_confs.py`，会按三端解析规则检查每个 `.conf`，并核对 `catalog.json` 中的文件、模式与 URL。
- 这些地址均为官方公开下载端点，仅用于网络测速，请勿高频滥用或用于其他用途。

生成日期：2027-01-01 · 版本：v1.0.0
