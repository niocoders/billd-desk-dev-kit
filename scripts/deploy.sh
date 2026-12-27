#!/usr/bin/env bash
# ============================================================
# BilldDesk 全栈 Linux 一键部署脚本
# 模式：
#   ./scripts/deploy.sh              # 仅启动基础设施（MySQL + Redis + Coturn），供本地二开直连
#   ./scripts/deploy.sh --full       # 拉取源码 + 构建并启动全栈服务（Server + Web + Admin + DB + Coturn）
#   ./scripts/deploy.sh --https      # 全栈服务 + Caddy 自动申请 HTTPS 证书（生产推荐）
# ============================================================

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

MODE="${1:-infra}"

if ! command -v docker >/dev/null 2>&1; then
  echo "[ERROR] 未检测到 Docker，请先安装：curl -fsSL https://get.docker.com | sh" >&2
  exit 1
fi

if docker compose version >/dev/null 2>&1; then
  COMPOSE_CMD=(docker compose)
else
  COMPOSE_CMD=(docker-compose)
fi

rand_str() {
  local len="${1:-24}"
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex "$((len / 2))"
  else
    tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$len"
  fi
}

# 1. 初始化 .env 并自动替换所有占位弱密码
if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "[*] 首次部署，初始化 .env 配置..."
  read -rp "请输入服务器公网 IP（Coturn P2P/中继必填）: " IN_IP
  read -rp "请输入主域名（如 desk.example.com，将自动衍生 admin- 和 api- 子域名）: " IN_DOMAIN
  read -rp "请输入申请 HTTPS 证书的邮箱（可选）: " IN_EMAIL

  IN_IP="${IN_IP:-127.0.0.1}"
  IN_DOMAIN="${IN_DOMAIN:-desk.example.com}"
  IN_EMAIL="${IN_EMAIL:-admin@${IN_DOMAIN}}"

  sed -i \
    -e "s|^PUBLIC_IP=.*|PUBLIC_IP=${IN_IP}|" \
    -e "s|^DOMAIN=.*|DOMAIN=${IN_DOMAIN}|" \
    -e "s|^WEB_DOMAIN=.*|WEB_DOMAIN=${IN_DOMAIN}|" \
    -e "s|^ADMIN_DOMAIN=.*|ADMIN_DOMAIN=admin-${IN_DOMAIN}|" \
    -e "s|^API_DOMAIN=.*|API_DOMAIN=api-${IN_DOMAIN}|" \
    -e "s|^TURN_REALM=.*|TURN_REALM=${IN_DOMAIN}|" \
    -e "s|^ACME_EMAIL=.*|ACME_EMAIL=${IN_EMAIL}|" \
    -e "s|^MYSQL_ROOT_PASSWORD=.*|MYSQL_ROOT_PASSWORD=$(rand_str 24)|" \
    -e "s|^MYSQL_PASSWORD=.*|MYSQL_PASSWORD=$(rand_str 24)|" \
    -e "s|^REDIS_PASSWORD=.*|REDIS_PASSWORD=$(rand_str 24)|" \
    -e "s|^JWT_SECRET=.*|JWT_SECRET=$(rand_str 64)|" \
    -e "s|^TURN_PASSWORD=.*|TURN_PASSWORD=$(rand_str 20)|" \
    .env
  echo "[OK] 已生成强随机密码并写入 .env"
fi

# 2. 同步 Coturn / ICE / Secret 配置
chmod +x ./scripts/init-repos.sh ./scripts/sync-config.sh ./scripts/healthcheck.sh
if [[ "$MODE" == "--full" || "$MODE" == "--https" ]]; then
  if [[ ! -d ./repos/billd-desk-server || ! -d ./repos/billd-desk || ! -d ./repos/billd-desk-admin ]]; then
    echo "[*] 检测到源码尚未拉取，正在自动执行 init-repos.sh ..."
    ./scripts/init-repos.sh
  fi
fi

./scripts/sync-config.sh

# 若存在商用 UI 覆盖层且已拉取前端源码，自动注入 Web 端商用深色界面
if [[ -f ./client-overlay/apply-overlay.mjs && -f ./repos/billd-desk/package.json ]]; then
  if command -v node >/dev/null 2>&1; then
    echo "[*] 注入商用级深色 UI 覆盖层到 repos/billd-desk (Web 端)..."
    node ./client-overlay/apply-overlay.mjs ./repos/billd-desk --web
  else
    echo "[*] 宿主机未装 Node，使用临时 node:20-alpine 容器注入商用 UI 覆盖层..."
    docker run --rm -v "${ROOT_DIR}:/work" -w /work node:20-alpine \
      node /work/client-overlay/apply-overlay.mjs /work/repos/billd-desk --web
  fi
fi

# 3. 启动 Docker Compose
cd "${ROOT_DIR}/server"
case "$MODE" in
  --https)
    echo "[*] 启动 BilldDesk 全栈 + Caddy 自动 HTTPS 模式..."
    "${COMPOSE_CMD[@]}" --env-file ../.env -f docker-compose.yml -f docker-compose.https.yml --profile full up -d --build
    ;;
  --full)
    echo "[*] 启动 BilldDesk 全栈容器（不含 Caddy，可自行用 Nginx 反代）..."
    "${COMPOSE_CMD[@]}" --env-file ../.env -f docker-compose.yml --profile full up -d --build
    ;;
  *)
    echo "[*] 仅启动基础设施（MySQL + Redis + Coturn），适合本地二开直连调试..."
    "${COMPOSE_CMD[@]}" --env-file ../.env -f docker-compose.yml up -d
    ;;
esac

# 读取回显信息
set -a
# shellcheck disable=SC1091
source "${ROOT_DIR}/.env"
set +a

echo ""
echo "============================================================"
echo "[OK] BilldDesk 部署步骤已执行完毕！"
echo "============================================================"
echo "Web 浏览器远控端 : https://${WEB_DOMAIN}"
echo "Web 设备管理后台 : https://${ADMIN_DOMAIN}"
echo "后端 API / WS    : https://${API_DOMAIN} (内部端口 ${SERVER_PORT})"
echo "STUN / TURN      : turn:${PUBLIC_IP}:${TURN_PORT} (用户: ${TURN_USER})"
echo "客户端对接清单   : ${ROOT_DIR}/generated/client-endpoints.json"
echo "------------------------------------------------------------"
echo "云服务器安全组必开端口："
echo "  TCP: 80, 443, ${TURN_PORT}, ${TURN_TLS_PORT}"
echo "  UDP: 443, ${TURN_PORT}, ${TURN_MIN_PORT}-${TURN_MAX_PORT} (WebRTC 中继媒体流)"
echo "============================================================"
