# BilldDesk 全栈深度二次开发指南（MIT 商用友好）

本指南帮助你从零快速上手修改 **BilldDesk** 的服务端、Web 管理后台、Web 浏览器远控端和 Windows/macOS 桌面客户端，打造你自己的自有品牌远程控制软件。

---

## 一、全栈仓库分工与目录定位

执行 `scripts/init-repos` 后，所有代码统一集中在 `repos/` 下：

| 目录 | 技术栈 | 核心职责 | 常见二开点 |
| :--- | :--- | :--- | :--- |
| `repos/billd-desk-server` | Node.js + Koa2 + TypeScript + Sequelize + Socket.IO | 账号鉴权、设备心跳/在线列表、WebRTC 信令转发、管理后台接口 | 对接企业 SSO/企微/飞书、新增设备权限/分组策略、操作审计日志、计费/套餐 |
| `repos/billd-desk-admin` | Vue 3 + Vite + Naive UI + TypeScript | Web 设备与用户管理后台 | 自定义品牌门户、设备在线监控、**一键从管理台打开 Web 远控**、批量群控/屏幕墙 |
| `repos/billd-desk` | Vue 3 + Vite + Electron + WebRTC | **同时编译为 Web 浏览器远控端 & 桌面客户端** | 替换 Logo/软件名、预置服务端地址与 TURN 凭据（免用户手动配置）、自定义快捷键/工具栏/虚拟屏入口 |
| `repos/billd-desk-flutter` | Flutter 3 + WebRTC（可选） | Android / iOS 移动端 App | 手机远控电脑、触控键盘与云键位扩展 |

---

## 二、让用户「下载即用、零配置」的 4 个核心改法

要做出像 UU 远程一样的开箱体验，二开客户端时只需改这 4 处：

1. **固化后端 API & WebSocket 地址**：
   - 查看 `scripts/sync-config` 生成的 `generated/client-endpoints.json`；
   - 将其中的 `apiBaseUrl`（`https://api-desk.example.com`）与 `wsUrl`（`wss://api-desk.example.com`）写入 `repos/billd-desk` 与 `repos/billd-desk-admin` 的环境配置（`src/spec-config.ts` 或 `.env.production`）。
2. **固化自建 Coturn（STUN / TURN）凭据**：
   - 将 `generated/client-endpoints.json` 中的 `iceServers` 写入前端 WebRTC 配置，这样无论公司内网还是 4G/5G 手机热点都能自动 P2P 打洞或无缝切中继。
   - **安全增强建议（生产进阶）**：后续可在 `billd-desk-server` 中用 Coturn `use-auth-secret`（HMAC-SHA1 临时凭据）动态下发短期 TURN 密码，避免把静态密码写死在客户端。
3. **品牌换皮（OEM）**：
   - 修改 `repos/billd-desk/electron-builder.json5` 中的 `appId`、`productName`、安装目录名及图标（`.ico` / `.icns`）；
   - 修改 `index.html` 标题、登录页 Logo 与关于页版权信息（保留 MIT 版权声明即可闭源商用）。
4. **从 Web 管理台直接一键操控任意在线设备**：
   - 在 `billd-desk-admin` 的设备列表表格操作列新增一个「Web 远程」按钮，拼接目标设备 ID 与短期一次性免密 Token，新开标签页跳转至 `https://${WEB_DOMAIN}/?deviceId=xxx&token=xxx`，即可实现**后台一键接管全部受控设备**。

---

## 三、办公零延迟与画质调优清单

1. **必须全链路 HTTPS / WSS**：
   - 浏览器端 `navigator.mediaDevices`、WebCodecs 硬解、剪贴板 API、全屏快捷键锁定在非 `localhost` 环境下**强制要求 HTTPS**。直接使用本套件的 `deploy.sh --https`（Caddy）或 `server/nginx/billd-desk.conf` 即可满足。
2. **Coturn 务必使用 `network_mode: host` 并填写真实公网 IP**：
   - `turnserver.conf` 中的 `external-ip` 一旦写错，跨网 WebRTC ICE 协商必定卡在 `checking` 状态导致黑屏。
   - 云服务器安全组务必放行 **UDP 3478** 以及 **`49152-49352/udp`**（可根据并发连接数按需扩到 500–2000 个端口）。
3. **提升办公文字清晰度与跟手感**：
   - 编解码器优先协商 **H.265 (HEVC)** 或 **AV1**（现代 Chrome/Edge 与 Electron 均支持硬件编解码），办公场景开启 **4:4:4 / 高画质模式** 避免文字彩边；
   - 桌面被控端若为无显示器主机，可搭配开源 [VirtualDrivers/Virtual-Display-Driver](https://github.com/VirtualDrivers/Virtual-Display-Driver) 虚拟出 1080P/2K/4K 屏幕，结合黑屏隐私模式使用。

---

## 四、本地开发前置环境提示

如果要在当前这台 Windows 机器上直接跑 BilldDesk 本地二开与客户端打包，建议安装以下工具：
1. **Node.js 20 LTS**（用于跑 `billd-desk-server`、`billd-desk-admin` 和 `billd-desk` Electron）
2. **pnpm**（安装 Node.js 后执行 `corepack enable` 即可）
3. **Docker Desktop**（本地一键起 MySQL + Redis + Coturn，避免本机装一堆数据库）
4. 如需二开移动端 App，再额外安装 **Flutter SDK 3.x**

> **提示**：`galaxy-s10/billd-desk` 上游迭代非常快，开始深度二开前建议先在 `repos/` 内为三个仓库分别切出自己的固定分支（如 `git checkout -b custom-main`），锁定一个可稳定编译运行的 Commit，再按需 cherry-pick 上游更新。
