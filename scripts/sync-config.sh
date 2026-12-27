#!/usr/bin/env bash
# ============================================================
# 读取根目录 .env，一键同步生成 Coturn 配置、WebRTC ICE 与后端 Secret 参考
# 用法：./scripts/sync-config.sh
# ============================================================

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${1:-${ROOT_DIR}/.env}"

if [[ ! -f "$ENV_FILE" ]]; then
  cp "${ROOT_DIR}/.env.example" "$ENV_FILE"
  echo "[WARN] 未找到 .env，已从 .env.example 生成，请核对域名与公网 IP。"
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

PUBLIC_IP="${PUBLIC_IP:-127.0.0.1}"
API_DOMAIN="${API_DOMAIN:-api-desk.example.com}"
WEB_DOMAIN="${WEB_DOMAIN:-desk.example.com}"
ADMIN_DOMAIN="${ADMIN_DOMAIN:-admin-desk.example.com}"
SERVER_PORT="${SERVER_PORT:-4300}"
MYSQL_DATABASE="${MYSQL_DATABASE:-billd_desk}"
MYSQL_USER="${MYSQL_USER:-billd}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-billd123456}"
MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-root123456}"
REDIS_PASSWORD="${REDIS_PASSWORD:-}"
JWT_SECRET="${JWT_SECRET:-change-me-jwt-secret}"
TURN_PORT="${TURN_PORT:-3478}"
TURN_TLS_PORT="${TURN_TLS_PORT:-5349}"
TURN_MIN_PORT="${TURN_MIN_PORT:-49152}"
TURN_MAX_PORT="${TURN_MAX_PORT:-49352}"
TURN_USER="${TURN_USER:-billd}"
TURN_PASSWORD="${TURN_PASSWORD:-billd123456}"
TURN_REALM="${TURN_REALM:-$WEB_DOMAIN}"

# 1. 渲染 server/coturn/turnserver.conf
TPL="${ROOT_DIR}/server/coturn/turnserver.conf.template"
OUT="${ROOT_DIR}/server/coturn/turnserver.conf"

sed \
  -e "s|__TURN_PORT__|${TURN_PORT}|g" \
  -e "s|__TURN_TLS_PORT__|${TURN_TLS_PORT}|g" \
  -e "s|__PUBLIC_IP__|${PUBLIC_IP}|g" \
  -e "s|__TURN_MIN_PORT__|${TURN_MIN_PORT}|g" \
  -e "s|__TURN_MAX_PORT__|${TURN_MAX_PORT}|g" \
  -e "s|__TURN_USER__|${TURN_USER}|g" \
  -e "s|__TURN_PASSWORD__|${TURN_PASSWORD}|g" \
  -e "s|__TURN_REALM__|${TURN_REALM}|g" \
  "$TPL" > "$OUT"

echo "[OK] 已生成 Coturn 配置: ${OUT}"

# 2. 生成前端 / 客户端对接清单
GEN_DIR="${ROOT_DIR}/generated"
mkdir -p "$GEN_DIR"

cat > "${GEN_DIR}/client-endpoints.json" <<EOF
{
  "apiBaseUrl": "https://${API_DOMAIN}",
  "wsUrl": "wss://${API_DOMAIN}",
  "webClientUrl": "https://${WEB_DOMAIN}",
  "adminUrl": "https://${ADMIN_DOMAIN}",
  "iceServers": [
    { "urls": "stun:${PUBLIC_IP}:${TURN_PORT}" },
    {
      "urls": "turn:${PUBLIC_IP}:${TURN_PORT}",
      "username": "${TURN_USER}",
      "credential": "${TURN_PASSWORD}"
    }
  ]
}
EOF
echo "[OK] 已生成前端/客户端对接清单: ${GEN_DIR}/client-endpoints.json"

# 3. 生成后端 Secret 参考文件
cat > "${GEN_DIR}/server-secret.reference.ts" <<EOF
// 由 billd-desk-dev-kit/scripts/sync-config.sh 根据 .env 自动生成
// 请核对 repos/billd-desk-server/src/secret/secret.example.ts 字段名后同步至 secret-prod.ts / secret-dev.ts

export const JWT_SECRET = '${JWT_SECRET}';

export const MYSQL_CONFIG = {
  host: 'mysql',          // 本地直连开发时改为 '127.0.0.1'
  port: 3306,
  database: '${MYSQL_DATABASE}',
  username: '${MYSQL_USER}',
  password: '${MYSQL_PASSWORD}',
  docker: {
    MYSQL_ROOT_PASSWORD: '${MYSQL_ROOT_PASSWORD}',
  },
};

export const REDIS_CONFIG = {
  host: 'redis',          // 本地直连开发时改为 '127.0.0.1'
  port: 6379,
  password: '${REDIS_PASSWORD}',
  database: 0,
};

export const PROJECT_PORT = ${SERVER_PORT};
EOF
echo "[OK] 已生成服务端 Secret 参考文件: ${GEN_DIR}/server-secret.reference.ts"

SECRET_DIR="${ROOT_DIR}/repos/billd-desk-server/src/secret"
if [[ -d "$SECRET_DIR" && ! -f "${SECRET_DIR}/secret-prod.ts" ]]; then
  cp "${GEN_DIR}/server-secret.reference.ts" "${SECRET_DIR}/secret-prod.ts"
  echo "[OK] 已自动初始化 ${SECRET_DIR}/secret-prod.ts"
fi
