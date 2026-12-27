#!/usr/bin/env bash
# ============================================================
# BilldDesk 服务端单行一键安装脚本（支持 curl -fsSL ... | bash）
# 适用系统：Ubuntu 20.04+/22.04+/24.04+, Debian 11+/12+, Rocky/Alma/CentOS 8+
#
# 一键运行示例：
#   curl -fsSL https://raw.githubusercontent.com/niocoders/billd-desk-dev-kit/main/install-server.sh | sudo bash
#
# 可选环境变量覆盖：
#   REPO_URL=https://github.com/niocoders/billd-desk-dev-kit.git
#   INSTALL_DIR=/opt/billd-desk
#   DEPLOY_MODE=--https   # 可选: --https (默认自动SSL) | --full (自配Nginx) | infra (仅DB+Coturn)
#   MIRROR_PREFIX=https://gh-proxy.com/
# ============================================================

set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-/opt/billd-desk}"
BRANCH="${BRANCH:-main}"
DEPLOY_MODE="${DEPLOY_MODE:---https}"
MIRROR_PREFIX="${MIRROR_PREFIX:-}"
REPO_URL="${REPO_URL:-https://github.com/niocoders/billd-desk-dev-kit.git}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    error "请使用 root 权限运行本脚本（sudo bash）。"
    exit 1
  fi
else
  SUDO=""
fi

if [[ "$REPO_URL" == "__GITHUB_REPO_URL__" || -z "$REPO_URL" ]]; then
  error "请先通过 REPO_URL 传入你的 GitHub 仓库地址，例如："
  echo "  REPO_URL=https://github.com/你的用户名/billd-desk-dev-kit.git bash install-server.sh"
  exit 1
fi

# 1. 安装基础依赖（curl / git / openssl）
install_pkg() {
  if command -v apt-get >/dev/null 2>&1; then
    $SUDO apt-get update -y
    $SUDO apt-get install -y "$@"
  elif command -v dnf >/dev/null 2>&1; then
    $SUDO dnf install -y "$@"
  elif command -v yum >/dev/null 2>&1; then
    $SUDO yum install -y "$@"
  else
    warn "未识别的包管理器，请确保已安装: $*"
  fi
}

MISSING_PKGS=()
for cmd in curl git openssl; do
  command -v "$cmd" >/dev/null 2>&1 || MISSING_PKGS+=("$cmd")
done
if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
  info "正在安装基础依赖: ${MISSING_PKGS[*]} ..."
  install_pkg "${MISSING_PKGS[@]}"
fi

# 2. 自动安装 Docker 与 Docker Compose 插件
if ! command -v docker >/dev/null 2>&1; then
  info "未检测到 Docker，正在自动安装 Docker ..."
  curl -fsSL https://get.docker.com | $SUDO sh
  $SUDO systemctl enable --now docker || true
  ok "Docker 安装完成。"
fi

if ! docker compose version >/dev/null 2>&1 && ! command -v docker-compose >/dev/null 2>&1; then
  info "正在安装 docker-compose-plugin ..."
  install_pkg docker-compose-plugin || true
fi

# 3. 克隆或更新部署套件到 /opt/billd-desk
CLONE_URL="$REPO_URL"
if [[ -n "$MIRROR_PREFIX" && "$REPO_URL" == https://github.com/* ]]; then
  CLONE_URL="${MIRROR_PREFIX%/}/${REPO_URL}"
fi

$SUDO mkdir -p "$(dirname "$INSTALL_DIR")"
if [[ -d "${INSTALL_DIR}/.git" ]]; then
  info "检测到已有目录 ${INSTALL_DIR}，拉取最新配置..."
  $SUDO git -C "$INSTALL_DIR" pull --ff-only
else
  info "正在克隆部署套件到 ${INSTALL_DIR} ..."
  $SUDO git clone --depth 1 -b "$BRANCH" "$CLONE_URL" "$INSTALL_DIR"
fi

cd "$INSTALL_DIR"
$SUDO chmod +x scripts/*.sh

# 4. 交互式初始化 .env（兼容 curl | bash 管道读取 /dev/tty）
if [[ ! -f .env ]]; then
  $SUDO cp .env.example .env

  DETECTED_IP="$(curl -4 -fsSL --max-time 5 https://api.ipify.org 2>/dev/null || curl -4 -fsSL --max-time 5 https://ifconfig.me 2>/dev/null || echo '')"

  echo ""
  echo "============================================================"
  echo "  BilldDesk 全栈服务端一键安装向导"
  echo "============================================================"

  if [[ -r /dev/tty ]]; then
    read -rp "1) 请输入服务器公网 IP [默认: ${DETECTED_IP:-127.0.0.1}]: " IN_IP </dev/tty
    read -rp "2) 请输入主域名（如 desk.example.com，将自动衍生 admin-/api-）: " IN_DOMAIN </dev/tty
    read -rp "3) 请输入 HTTPS 证书邮箱 [默认: admin@${IN_DOMAIN:-example.com}]: " IN_EMAIL </dev/tty
  else
    IN_IP="${PUBLIC_IP:-$DETECTED_IP}"
    IN_DOMAIN="${DOMAIN:-desk.example.com}"
    IN_EMAIL="${ACME_EMAIL:-admin@${IN_DOMAIN}}"
  fi

  IN_IP="${IN_IP:-${DETECTED_IP:-127.0.0.1}}"
  IN_DOMAIN="${IN_DOMAIN:-desk.example.com}"
  IN_EMAIL="${IN_EMAIL:-admin@${IN_DOMAIN}}"

  rand_hex() { openssl rand -hex "$1"; }

  $SUDO sed -i \
    -e "s|^PUBLIC_IP=.*|PUBLIC_IP=${IN_IP}|" \
    -e "s|^DOMAIN=.*|DOMAIN=${IN_DOMAIN}|" \
    -e "s|^WEB_DOMAIN=.*|WEB_DOMAIN=${IN_DOMAIN}|" \
    -e "s|^ADMIN_DOMAIN=.*|ADMIN_DOMAIN=admin-${IN_DOMAIN}|" \
    -e "s|^API_DOMAIN=.*|API_DOMAIN=api-${IN_DOMAIN}|" \
    -e "s|^TURN_REALM=.*|TURN_REALM=${IN_DOMAIN}|" \
    -e "s|^ACME_EMAIL=.*|ACME_EMAIL=${IN_EMAIL}|" \
    -e "s|^MYSQL_ROOT_PASSWORD=.*|MYSQL_ROOT_PASSWORD=$(rand_hex 12)|" \
    -e "s|^MYSQL_PASSWORD=.*|MYSQL_PASSWORD=$(rand_hex 12)|" \
    -e "s|^REDIS_PASSWORD=.*|REDIS_PASSWORD=$(rand_hex 12)|" \
    -e "s|^JWT_SECRET=.*|JWT_SECRET=$(rand_hex 32)|" \
    -e "s|^TURN_PASSWORD=.*|TURN_PASSWORD=$(rand_hex 10)|" \
    .env
  ok "已自动生成强密码并写入 ${INSTALL_DIR}/.env"
fi

# 5. 自动尝试放行常见系统防火墙（ufw / firewalld）
if command -v ufw >/dev/null 2>&1 && $SUDO ufw status 2>/dev/null | grep -qi 'active'; then
  info "检测到 UFW 防火墙开启，自动放行 BilldDesk & Coturn 端口..."
  $SUDO ufw allow 80/tcp || true
  $SUDO ufw allow 443/tcp || true
  $SUDO ufw allow 443/udp || true
  $SUDO ufw allow 3478/tcp || true
  $SUDO ufw allow 3478/udp || true
  $SUDO ufw allow 5349/tcp || true
  $SUDO ufw allow 49152:49352/udp || true
elif command -v firewall-cmd >/dev/null 2>&1 && $SUDO firewall-cmd --state >/dev/null 2>&1; then
  info "检测到 firewalld 开启，自动放行 BilldDesk & Coturn 端口..."
  for p in 80/tcp 443/tcp 443/udp 3478/tcp 3478/udp 5349/tcp 49152-49352/udp; do
    $SUDO firewall-cmd --permanent --add-port="$p" || true
  done
  $SUDO firewall-cmd --reload || true
fi

# 6. 调用主部署脚本拉仓、构建并启动全栈
export MIRROR_PREFIX
$SUDO MIRROR_PREFIX="$MIRROR_PREFIX" ./scripts/deploy.sh "$DEPLOY_MODE"

# 7. 运行健康自检
info "正在等待容器就绪并执行健康检查..."
sleep 5
$SUDO ./scripts/healthcheck.sh || warn "部分容器仍在首次初始化中，可稍后运行: cd ${INSTALL_DIR} && ./scripts/healthcheck.sh"

# 8. 打印 GitHub Actions 客户端云打包所需 Secrets 清单
set -a
# shellcheck disable=SC1091
source "${INSTALL_DIR}/.env"
set +a

echo ""
echo "============================================================"
ok "服务端安装完成！如需用 GitHub Actions 自动打包专属客户端："
echo "  请进入你的 GitHub 仓库 -> Settings -> Secrets and variables -> Actions"
echo "  配置以下 Variables / Secrets 后手动触发 Build Desktop Client："
echo "    API_BASE_URL  = https://${API_DOMAIN}"
echo "    WS_URL        = wss://${API_DOMAIN}"
echo "    TURN_HOST     = ${PUBLIC_IP}"
echo "    TURN_PORT     = ${TURN_PORT:-3478}"
echo "    TURN_USER     = ${TURN_USER:-billd}"
echo "    TURN_PASSWORD = ${TURN_PASSWORD}"
echo "============================================================"
