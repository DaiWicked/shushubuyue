# 被动侦察报告 — shushubuyue.net

| 项目 | 内容 |
| --- | --- |
| 目标 | `https://www.shushubuyue.net/#/`（互联网公开站点） |
| 时间 | 2026-12-17 00:03 — 00:08（UTC+8） |
| 方法 | 被动信息收集：DNS 解析、公开文件下载、普通 HTTP GET/HEAD、TLS 证书读取、前端公开 JS 静态分析 |
| 未执行 | 目录/参数爆破、注入测试、越权访问验证、口令尝试、任何漏洞利用 |
| 授权说明 | 用户说明为朋友网站；本轮只做被动检查，主动验证需另行确认范围 |

## 1. 发现摘要

| 编号 | 级别 | 发现 | 证据 |
| --- | --- | --- | --- |
| F1 | 中 | 前端主 JS 中硬编码了飞书自定义机器人 Webhook，任何拿到前端包的人都能向对应群组发消息 | `recon/raw/assets/index-ioCbvXQp.js` |
| F2 | 低 | 生产首页在 URL 带 `?debug` 时会加载并初始化 vConsole 调试面板 | `recon/raw/index.html`、`/libs/vconsole.min.js` |
| F3 | 低 | `www` 响应缺少 HSTS、CSP、X-Frame-Options、X-Content-Type-Options、Referrer-Policy 等安全头；根域 HTTPS 会 301 跳到 `http://www…`（一次明文跳转） | `recon/raw/http-headers.txt` |
| F4 | 低 | 前端 bundle 泄露构建机本机路径（macOS 用户目录、推送证书/描述文件名） | `recon/raw/assets/index-ioCbvXQp.js` |
| F5 | 提示 | 后端 API 暴露 `X-Powered-By: Express` 指纹，安全接口 CORS 为 `*` | `recon/raw/http-headers.txt` |
| F6 | 提示 | 前端直接列出约 48 个 `account/`、`admin/` 接口路径，其中含 3 个 `admin/` 前缀接口，鉴权情况待授权后验证 | `recon/raw/endpoints-full.txt` |
| F7 | 提示 | `robots.txt` 暴露 `/admin/` 与关联站点 `pingzishuo.com`；`sitemap.xml` 的 `lastmod` 停在 2024-12-19 | `recon/raw/robots.txt`、`recon/raw/sitemap.xml` |
| F8 | 提示 | TLS 证书（Let's Encrypt 泛域名）2027-01-21 到期，需确认自动续期 | `recon/raw/tls.txt` |

## 2. 基础设施

- **DNS**：`www.shushubuyue.net` 与 `shushubuyue.net` 均 CNAME 到 `www.shushubuyue.net.w.cdngslb.com`，解析到 `183.253.58.25`（阿里云 CDN 节点）。
- **NS**：`vip3.alidns.com` / `vip4.alidns.com`。
- **TXT**：含 `google-site-verification=9yoYdpXfjbmTWkcmUYJSG_kcge6jgVJtScRqP08B7CE`。
- **Web 层**：`Server: Tengine`；响应带大量 `x-oss-request-id`、`x-oss-cdn-auth: success` 等头，说明静态资源实际落在**阿里云 OSS + CDN**，前端为纯静态 SPA。
- **TLS**：`CN=shushubuyue.net`，`DNS:*.shushubuyue.net, DNS:shushubuyue.net`，签发者 Let's Encrypt（YR2），有效期 2026-10-23 至 2027-01-21。
- **证书透明日志**（crt.sh）中出现的子域：`*.shushubuyue.net`、`api`、`caddytest`、`qiniu2`、`ssl`、`woqu`、`www`、`shushubuyue.net`。其中 `woqu→120.221.28.136`、`ssl→183.253.58.30`、`caddytest→106.53.114.116`，`qiniu2` 未解析出地址。

## 3. 站点与前端技术栈

- 首页标题：`叔叔不约 - 匿名聊天网 | 真实有趣的匿名社交平台`。
- **UniApp H5（Vue）由 Vite 构建**的 SPA：
  - `index.html` 引用 `./assets/index-ioCbvXQp.js`（约 521 KB）与 2 个 CSS；
  - 配置 `appId: "__UNI__965011F"`，uni-app 运行时 `compilerVersion: "4.57"`；
  - 主题变量 `window.THEME = 'shushubuyue'`，按 hostname 选择「叔叔不约 / 瓶子说」主题；
  - 路由为 hash 路由：`/#/login`、`/#/chat`、`/#/explore` 等。
- 外部资源：
  - `https://cdn.shushubuyue.net/ajax/libs/tailwindcss/2.2.19/tailwind.min.css`（Tailwind 2.2.19，2022 年版本，建议升级）；
  - 腾讯验证码 `https://turing.captcha.qcloud.com/TJCaptcha.js`；
  - 阿里云短信 SDK `https://fc.unclenoway.net/account/aliyun-sms/sdk`；
  - 百度 Angelia 统计 `https://fxgate.baidu.com/angelia/fcagl.js`。
- 页面公开联系信息：`contact@shushubuyue.net`，微博/B 站 `shushubuyue`。
- 首页末尾附带一个指向 `https://knot.chat/` 的隐藏外链（`rel="dofollow"`，SEO 友链），内容与业务无关，可留意是否有意放置。

## 4. 域名与后端主机

前端 JS 里出现的后端配置（`const ow = {…}`）：

| 角色 | 地址 | 被动观察 |
| --- | --- | --- |
| FC / SMS_BASE_URL | `https://fc.unclenoway.net` | 腾讯云函数类响应（`X-Fc-Request-Id`） |
| SECURITY_BASE_URL | `https://api.shushubuyue.net:43121` | `Tengine` + `X-Powered-By: Express`；根路径 404；`Access-Control-Allow-Origin: *`；自定义端口 43121 |
| PAY_BASE_URL | `https://api.shushubuyue.net:43301` | Express；根路径 200，JSON：`{"err":"该购买方式已停用，请在【瓶子说公众号】重新进入购买。"}` |
| FC 受限回退 | `https://fc.shushubuyue.net` | `Server: TencentEdgeOne`，`X-Fc-Error-Type: FCCommonError`，根路径 404 |
| 一键登录配置 | `v2.shushubuyue.net`、`ssbyapp.shushubuyue.net`、`pzs.shushubuyue.net`、`www.shushubuyue.com` | 均返回同一套 SPA 的不同主题（OSS 直出 `Server: AliyunOSS`），每个域配了不同 `SceneCode` |
| 关联品牌 | `pingzishuo.com`（主题「瓶子说」） | 同 CDN/OSS 体系，带 HSTS（`max-age=5184000`） |
| 公告/其它 | `notice.shushubuyue.net`、`notice.gengleyuan.com`、`server08.unclenoway.net`、`ipv6.unclenowayapi.com` | 仅从 JS/证书中提取到域名，未逐台验证 |
| 边缘函数 | `change-age-ssby-…fcapp.run`、`pzs-note-center-…fcapp.run`、`fc-mp-…next.bspapp.com` | 出现在前端 JS 的功能性调用地址里 |

> 说明：以上主机仅做了 DNS 解析和根路径的普通 GET/HEAD，没有对任何接口做参数探测。

## 5. 敏感信息与配置泄露（重点）

1. **飞书机器人 Webhook 写死在前端**（F1）
   - 完整地址：`https://open.feishu.cn/open-apis/bot/v2/hook/5c108819-eb09-4997-963a-b5cdd604dfe8`
   - 风险：拿到该 URL 的任何人都可以向机器人所在群发送自定义文本/卡片消息，可用于群内钓鱼、刷屏或伪造系统通知。建议**立刻在飞书后台重置/删除该机器人**，并把通知逻辑挪到服务端。
2. **构建机本机路径泄露**（F4）
   - `/Users/ssby-1/Desktop/huawei/weiwen.cer`
   - `/Users/ssby-1/Desktop/huawei/weiwenProRelease.p7b`
   - 推测为 Apple 推送证书与描述文件路径，说明打包时未清理路径字符串；泄露了开发者用户名 `ssby-1` 与目录命名，属低危信息泄露，建议从构建产物中剔除。
   - 同时可见 `__UNI__965011F` 等 App 标识。
3. **前端完整接口清单**（F6）
   - 约 48 条，已整理到 `recon/raw/endpoints-full.txt`，例如：
     - `account/account/login/`、`account/aliyun-sms/create-user-with-password`、`account/aliyun-sms/get-auth-token`、`account/aliyun-sms/get-phone-with-token`
     - `account/real-name-face/init|confirm`、`account/risk-sms/send|check`、`account/vip-wallet/*`、`account/lost-found/*`
     - 3 个 `admin/` 前缀接口：`admin/ad-all-convert/convert`、`admin/ad-all-convert/reactivate`、`admin/uni-app-ad-convert/report-reactivate`（都在 FC 域下，从前端代码直接调用，是否有鉴权需要授权后验证）。
   - 这些只是「路径暴露」，本身不是漏洞；真正的鉴权/越权问题需要在授权范围内主动测试。

## 6. HTTP 安全配置观察

- **www.shushubuyue.net 响应头**：只有 `Server`、`Content-Type`、`Via`、`ETag`、`x-oss-*` 等；**没有** `Strict-Transport-Security`、`Content-Security-Policy`、`X-Frame-Options`、`X-Content-Type-Options`、`Referrer-Policy`、`Permissions-Policy`。
- **跳转链**：
  - `http://www.shushubuyue.net/` → 301 → `https://www.shushubuyue.net/`（正常升级）
  - `https://shushubuyue.net/` → 301 → `http://www.shushubuyue.net/`（**HTTPS 根域会先把用户送到明文 HTTP**，再升级回 HTTPS；建议改为直接 `https://www.…`，并给根域/子域加 `includeSubDomains` 的长周期 HSTS）
- 根域 301 响应带 `Strict-Transport-Security: max-age=86400`（仅 1 天，偏短）。
- `api.shushubuyue.net:43121` 响应带 `X-Powered-By: Express`、`Access-Control-Allow-Origin: *`、`Access-Control-Allow-Headers: …, yourHeaderFeild`（疑似拼写错误的自定义头）；`api:43301` 同样暴露 Express 指纹和通配 CORS。浏览器 CORS 通配是否会带来实际风险，要看其鉴权方式（Cookie/Token）——留待授权后验证。
- 常规敏感路径探测（仅单次 GET）：
  - `.git/config` → 302 到 `/`（CDN 拦截，未泄露）；
  - `.env`、`config.json`、`version.json`、两个 `*.js.map` → 404（无 sourcemap 泄露）；
  - `security.txt`、`.well-known/security.txt` → 404；
  - `/api/`、`/admin/` → 200 但内容就是 SPA 首页（hash 路由回退），并非管理后台暴露。
- **调试入口**（F2）：首页内联脚本检测 URL 查询参数 `debug`，只要带 `?debug` 就动态插入 `https://www.shushubuyue.net/libs/vconsole.min.js`（该文件 200，约 250 KB）并 `new VConsole()`。这意味着任何访问者都能在生产环境打开调试面板；vConsole 会显示 `console.log` 输出、网络请求等，若日志里带敏感信息可被利用。建议改为仅内部测试包启用或删除该逻辑。

## 7. robots.txt / sitemap.xml

- `robots.txt` 禁止抓取 `/api/`、`/#/login`、`/#/register`、`/#/chat`、`/#/settings`、`/admin/`，并声明两个 Sitemap：
  - `https://pingzishuo.com/sitemap.xml`
  - `https://shushubuyue.net/sitemap.xml`
- `sitemap.xml` 同时列出 `pingzishuo.com` 与 `shushubuyue.net` 两个主题首页/`explore`，`lastmod` 均为 `2024-12-19`，已明显过期。
- 这些属于公开 SEO 配置，暴露了关联域名与路径结构（低敏感）。

## 8. 建议（按优先级）

| 优先级 | 建议 |
| --- | --- |
| P1 | 立刻重置/删除前端泄露的飞书 Webhook，改为服务端发送通知；检查该机器人历史消息有无异常 |
| P1 | 确认 `admin/*` 三个接口与 `api:43121` 的鉴权实现；在授权范围内做一次越权/未授权访问验证 |
| P2 | 关闭生产环境的 `?debug` → vConsole 逻辑，或仅在内部构建开启 |
| P2 | 补全安全响应头（HSTS `includeSubDomains` 且至少 6 个月、CSP、X-Frame-Options、X-Content-Type-Options、Referrer-Policy）；根域跳转改为直接跳 `https://www` |
| P2 | 评估 `Access-Control-Allow-Origin: *` 是否必要，敏感接口收敛到白名单 Origin；关闭 `X-Powered-By` |
| P3 | 清理构建产物里的本机路径（`/Users/ssby-1/...`） |
| P3 | 升级 Tailwind 2.2.19 等较旧前端依赖 |
| P3 | 更新 `sitemap.xml` 的 `lastmod`；确认 TLS 证书自动续期（2027-01-21 到期） |
| P3 | 检查页面末尾 `knot.chat` 外链是否为有意放置 |

## 9. 待授权后的主动验证清单（本轮未做）

- `admin/ad-all-convert/*`、`admin/uni-app-ad-convert/report-reactivate` 未授权直连是否可调用（IDOR/未授权访问）；
- `/account/*` 接口中带 `userId`、`chatId`、`lostFoundById` 等参数的对象级越权；
- `api:43121` 登录态校验、Token 是否可伪造/复用、CORS 通配的实际影响；
- `account/aliyun-sms/*` 一键登录/短信流程的重放与频率限制；
- 上传/分享类接口（`explore/share/generate`、`feedback/submit`）的输入校验；
- 验证码（腾讯验证码、`account/captcha/*`）是否可绕过。

## 10. 证据与复现

- 原始响应/文件：`recon/raw/`
  - `index.html`、`assets/index-ioCbvXQp.js`、`assets/*.css`
  - `http-headers.txt`、`robots.txt`、`sitemap.xml`、`tls.txt`、`dns.txt`、`crt.json`
  - `endpoints.txt`、`endpoints-full.txt`
- 脚本：
  - `scripts/passive-recon.sh`（复现全部被动步骤）
  - `scripts/extract-endpoints.mjs`（从打包 JS 提取 URL/接口字符串）
