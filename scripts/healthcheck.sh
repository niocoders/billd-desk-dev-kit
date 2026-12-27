#!/usr/bin/env bash
# ============================================================
# BilldDesk 全栈健康自检脚本
# 检查 MySQL / Redis / Coturn (3478 UDP/TCP) / Server / Web / Admin
# ============================================================

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -f "${ROOT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${ROOT_DIR}/.env"
  set +a
fi

PASS=0
FAIL=0
ok()   { echo "[PASS] $*"; PASS=$((PASS + 1)); }
fail() { echo "[FAIL] $*"; FAIL=$((FAIL + 1)); }

echo "=== BilldDesk 全栈健康检查 ==="

for cname in billd-mysql billd-redis billd-coturn; do
  if docker ps --format '{{.Names}}' | grep -qx "$cname"; then
    ok "基础容器 ${cname} 运行中"
  else
    fail "基础容器 ${cname} 未运行"
  fi
done

# 检查 Coturn 端口
TURN_PORT="${TURN_PORT:-3478}"
if (echo >/dev/tcp/127.0.0.1/"$TURN_PORT") >/dev/null 2>&1; then
  ok "Coturn TCP ${TURN_PORT} 监听正常"
else
  fail "Coturn TCP ${TURN_PORT} 不可达"
fi

if command -v ss >/dev/null 2>&1; then
  if ss -ulnp 2>/dev/null | grep -q ":${TURN_PORT} "; then
    ok "Coturn UDP ${TURN_PORT} 监听正常（STUN/TURN 打洞可用）"
  else
    fail "未检测到 Coturn UDP ${TURN_PORT} 监听"
  fi
fi

# 检查全栈容器（如已开启 --profile full）
SERVER_PORT="${SERVER_PORT:-4300}"
if docker ps --format '{{.Names}}' | grep -qx 'billd-desk-server'; then
  if (echo >/dev/tcp/127.0.0.1/"$SERVER_PORT") >/dev/null 2>&1; then
    ok "billd-desk-server (:${SERVER_PORT}) 端口响应正常"
  else
    fail "billd-desk-server 容器运行中，但端口 ${SERVER_PORT} 无响应"
  fi
fi

for item in "billd-desk-web:8080" "billd-desk-admin:8081"; do
  IFS=':' read -r cname port <<< "$item"
  if docker ps --format '{{.Names}}' | grep -qx "$cname"; then
    if command -v curl >/dev/null 2>&1; then
      code="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${port}/" || echo '000')"
      if [[ "$code" =~ ^(200|301|302|304)$ ]]; then
        ok "${cname} (127.0.0.1:${port}) 返回 HTTP ${code}"
      else
        fail "${cname} (127.0.0.1:${port}) 返回异常 HTTP ${code}"
      fi
    fi
  fi
done

echo "==============================="
echo "结果汇总: 通过 ${PASS} 项，失败 ${FAIL} 项"
[[ $FAIL -eq 0 ]]
