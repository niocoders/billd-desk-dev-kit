# BilldDesk Dev Kit — 类 UU 远程开源全栈一键部署与云打包套件

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](https://opensource.org/licenses/MIT)
[![Build Desktop Client](https://github.com/niocoders/billd-desk-dev-kit/actions/workflows/build-client.yml/badge.svg)](https://github.com/niocoders/billd-desk-dev-kit/actions/workflows/build-client.yml)

面向 **低延迟办公、全平台客户端、账号登录与设备管理、P2P 优先打洞、Web 浏览器直控所有设备、MIT 商用友好深度二次开发** 的一体化部署与 CI/CD 打包工程套件。

基于开源 MIT 生态 [galaxy-s10/billd-desk](https://github.com/galaxy-s10/billd-desk)（Vue 3 + Electron + WebRTC + Node.js + Naive UI）整合封装，补齐了**单行服务端一键安装、Coturn P2P/中继编排、Caddy 自动 HTTPS/WSS 反代**以及 **GitHub Actions 三端客户端自动云打包发版**。

---

## 系统架构

```mermaid
flowchart LR
    subgraph Clients["多端控制 / 被控端"]
        Win["Windows / macOS / Linux<br/>(Electron + Vue3 + WebRTC)"]
        Web["任意浏览器 Web 端<br/>(免装客户端直控)"]
        Admin["Web 管理后台<br/>(设备列表 / 分组 / 屏幕墙)"]
    end

    subgraph Server["Linux 一键部署服务端 (Docker Compose)"]
        Caddy["Caddy / Nginx<br/>自动 HTTPS + WSS"]
        API["billd-desk-server<br/>Node.js + Koa2 + Socket.IO"]
        DB["MySQL 8 + Redis 7"]
        TURN["Coturn STUN / TURN<br/>P2P 打洞 + 中继兜底"]
    end

    Win & Web & Admin -->|HTTPS / WSS| Caddy
    Caddy --> API
    API --> DB
    Win <-->|WebRTC P2P 优先| Web
    Win -.->|跨网对称 NAT 自动切中继| TURN
    Web -.->|中继兜底| TURN
```

---

## 核心特性

| 能力 | 说明 |
| :--- | :--- |
| **服务端单行一键安装** | 全新 Linux 服务器一条 `curl \| bash` 命令自动装 Docker、开防火墙、生成强随机密码、申请 HTTPS 证书并启动全栈 |
| **GitHub Actions 客户端云打包** | 本地零编译环境，一键触发云端并行编译 **Windows (`.exe`) / macOS (`.dmg`) / Linux (`.AppImage`)** 并发布到 Releases |
| **Web 操控所有设备 + Web 管理台** | 内置 `billd-desk` Web 端与 `billd-desk-admin` 管理后台，打开浏览器登录即可查看并操控全部在线设备 |
| **P2P 优先 + 自建 Coturn 中继** | 局域网与同城跨网优先走 WebRTC P2P 低延迟直连，复杂公司 NAT 自动无缝切自建 TURN 中继 |
| **最适合全栈二开（MIT 协议）** | Web 端与桌面端共用同一套 Vue 3 + WebRTC 代码，后端 Node.js + TS，MIT 协议支持自由换皮与闭源商用 |

---

## 一、服务端单行一键安装（Linux）

### 1. 前置准备
1. 将以下 3 条域名解析到你的服务器公网 IP（假设主域名为 `desk.example.com`）：
   * `desk.example.com`（Web 浏览器远控端）
   * `admin-desk.example.com`（Web 管理后台）
   * `api-desk.example.com`（后端 API & WebSocket 信令）
2. 在云服务器安全组放行端口：
   * **TCP**：`80`、`443`、`3478`、`5349`
   * **UDP**：`443`、`3478`、`49152-49352`（WebRTC 中继媒体流）

### 2. 一键执行安装

在全新 Ubuntu / Debian / Rocky / Alma / CentOS 服务器上运行：

```bash
curl -fsSL https://raw.githubusercontent.com/niocoders/billd-desk-dev-kit/main/install-server.sh | sudo bash
```

> 国内服务器拉取 GitHub 缓慢时，可加镜像加速前缀：
> ```bash
> curl -fsSL https://raw.githubusercontent.com/niocoders/billd-desk-dev-kit/main/install-server.sh | sudo MIRROR_PREFIX=https://gh-proxy.com/ bash
> ```

安装完成后会自动打印访问地址、健康检查结果以及 GitHub Actions 客户端打包所需的配置清单。后续可随时执行运维自检：

```bash
cd /opt/billd-desk
sudo ./scripts/healthcheck.sh
```

---

## 二、GitHub Actions 自动云打包客户端

无需在本地折腾 Electron / 跨平台打包环境，直接在 GitHub 云端出包：

1. 进入本仓库 **Settings → Secrets and variables → Actions**，填入服务端安装结束后输出的参数：
   * **Variables**：
     * `BRAND_NAME`：自定义软件名称（例如 `MyRemoteDesk`）
     * `APP_ID`：自定义应用包名（例如 `com.niocoders.remotedesk`）
     * `PROD_DOMAIN`：主域名（例如 `desk.example.com`）
     * `API_BASE_URL`：`https://api-desk.example.com`
     * `WS_URL`：`wss://api-desk.example.com`
     * `TURN_HOST`：服务器公网 IP
     * `TURN_PORT`：`3478`
   * **Secrets**：
     * `TURN_USER`：Coturn 用户名（默认 `billd`）
     * `TURN_PASSWORD`：Coturn 密码
2. 打开 **Actions → Build Desktop Client → Run workflow**：
   * 填写 `release_tag`（如 `v1.0.0`）点击运行，或直接推送 `git tag v1.0.0 && git push origin v1.0.0`；
   * 约 3–6 分钟后即可在仓库 **Releases** 页面直接下载 Windows / macOS / Linux 安装包！

---

## 三、本地全栈二次开发（Windows / macOS / Linux）

### Windows（PowerShell，推荐 Node.js 20 LTS + pnpm + Docker Desktop）

```powershell
# 1. 拉取 billd-desk / billd-desk-server / billd-desk-admin 源码到 ./repos/
powershell -ExecutionPolicy Bypass -File .\scripts\init-repos.ps1

# 2. 复制并编辑 .env，然后自动生成 Coturn 与前后端对接配置
Copy-Item .env.example .env
powershell -ExecutionPolicy Bypass -File .\scripts\sync-config.ps1

# 3. 仅启动 MySQL + Redis + Coturn 基础设施容器，本地热更新调试前后端
docker compose --env-file .env -f server/docker-compose.yml up -d

# 4. 本地打包 Windows 客户端（或推送代码后交给 GitHub Actions 云打包）
powershell -ExecutionPolicy Bypass -File .\scripts\build-desktop.ps1
```

更多二开细节（换皮、免配置打包、后台一键 Web 接管全部设备、4:4:4 办公画质调优）请阅读：[docs/SECONDARY_DEV_GUIDE.md](docs/SECONDARY_DEV_GUIDE.md)。

---

## 目录结构

```text
billd-desk-dev-kit/
├── README.md                          # 项目说明与快速上手
├── install-server.sh                  # Linux 服务端单行 curl | bash 一键安装脚本
├── .env.example                       # 全栈唯一统一环境变量模板
├── .github/workflows/
│   └── build-client.yml               # GitHub Actions Win/macOS/Linux 自动云打包与发版
├── server/
│   ├── docker-compose.yml             # MySQL 8 + Redis 7 + Coturn + 源码多阶段构建 Server/Web/Admin
│   ├── docker-compose.https.yml       # Caddy 自动 HTTPS + WSS 反代叠加配置
│   ├── docker/
│   │   ├── Dockerfile.server          # billd-desk-server 多阶段构建
│   │   └── Dockerfile.web             # billd-desk Web 端 & admin 管理台通用构建
│   ├── coturn/turnserver.conf.template # Coturn STUN/TURN 生产级配置模板
│   ├── caddy/Caddyfile                # Caddy 自动 HTTPS + WebSocket 反代
│   └── nginx/billd-desk.conf          # 宿主机 Nginx HTTPS + WebSocket 反代
├── scripts/
│   ├── init-repos.ps1 / .sh           # 一键克隆/更新全部 MIT 仓库到 ./repos/
│   ├── sync-config.ps1 / .sh          # 读取 .env 自动同步 Coturn / ICE / 后端 Secret 配置
│   ├── deploy.sh                      # Linux 服务端编排部署脚本
│   ├── healthcheck.sh                 # MySQL / Redis / Coturn / API / Web / Admin 全链路自检
│   └── build-desktop.ps1              # Windows 本地 Electron 客户端构建脚本
└── docs/
    └── SECONDARY_DEV_GUIDE.md         # 深度二开手册
```

## License

本部署与二开工程套件采用 [MIT License](https://opensource.org/licenses/MIT) 开源。
