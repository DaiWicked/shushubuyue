# 叔叔不约（shushubuyue.net）被动侦察记录

对 `https://www.shushubuyue.net/#/` 的公开信息被动收集。本轮只做 DNS 查询、公开静态文件下载、普通 HTTP 请求与 TLS 读取，不包含漏洞利用或任何主动扫描。

- **目标**：`https://www.shushubuyue.net/#/`
- **执行时间**：2026-12-17 00:03 — 00:08（UTC+8）
- **完整报告**：[reports/2026-12-17-passive-recon.md](reports/2026-12-17-passive-recon.md)

## 关键发现

| 级别 | 发现 |
| --- | --- |
| 中 | 前端主 JS 硬编码飞书机器人 Webhook，拿到前端包即可向对应群发消息，建议立刻重置（详情见报告 F1） |
| 低 | 生产首页带 `?debug` 即加载并初始化 vConsole 调试面板 |
| 低 | `www` 缺少 HSTS/CSP/X-Frame-Options 等安全头；`https://shushubuyue.net` 会 301 到 `http://www…` |
| 低 | 前端 bundle 泄露构建机路径 `/Users/ssby-1/Desktop/huawei/weiwen.cer`、`weiwenProRelease.p7b` |
| 提示 | 后端 API 暴露 `X-Powered-By: Express`，安全接口 CORS 为 `*`；前端可枚举约 48 个 `account/`、`admin/` 接口，鉴权待授权验证 |

## 目录结构

```text
.
├── README.md                              # 项目首页（本文件）
├── 网址.txt                                # 原始目标记录
├── reports/
│   └── 2026-12-17-passive-recon.md       # 被动侦察详细报告
├── recon/
│   └── raw/                               # 原始证据：响应头、首页、JS/CSS、robots、sitemap、DNS/TLS
│       ├── assets/                        # 前端打包产物
│       ├── http-headers.txt
│       ├── endpoints.txt
│       ├── endpoints-full.txt
│       └── ...
└── scripts/
    ├── passive-recon.sh                   # 被动步骤复现脚本
    └── extract-endpoints.mjs              # 从打包 JS 中提取接口/URL 字符串
```

## 技术栈速览

- 静态 SPA：UniApp H5（Vue）+ Vite 构建，hash 路由
- 托管：阿里云 CDN（Tengine）+ OSS，`appId: __UNI__965011F`
- 后端：`api.shushubuyue.net:43121`（安全/账号类）、`:43301`（支付类，Express）；`fc.unclenoway.net`（短信/函数计算）
- 第三方：腾讯验证码、百度 Angelia 统计、Tailwind 2.2.19

## 复现

```bash
# 在工作区根目录执行（仅需 curl / nslookup / openssl / node）
bash scripts/passive-recon.sh
node scripts/extract-endpoints.mjs recon/raw/assets/index-ioCbvXQp.js
```

## 说明

- 本轮为**被动检查**，未经验证的内容均标注为“待授权后主动验证”。
- 主动验证（越权、注入、上传、验证码绕过等）需另行确认授权范围后再进行。
