#!/usr/bin/env bash
# ============================================================
# 一键拉取或更新 BilldDesk 全栈开源仓库（MIT 协议）
# 用法：
#   ./scripts/init-repos.sh                  # 拉取 桌面/Web + 服务端 + 管理后台
#   ./scripts/init-repos.sh --mobile         # 额外拉取 Flutter 移动端
#   MIRROR_PREFIX=https://gh-proxy.com/ ./scripts/init-repos.sh
# ============================================================

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPOS_DIR="${ROOT_DIR}/repos"
MIRROR_PREFIX="${MIRROR_PREFIX:-}"
INCLUDE_MOBILE=0

if [[ "${1:-}" == "--mobile" ]]; then
  INCLUDE_MOBILE=1
fi

if ! command -v git >/dev/null 2>&1; then
  echo "[ERROR] 未检测到 git，请先安装。" >&2
  exit 1
fi

mkdir -p "$REPOS_DIR"

REPO_LIST=(
  "billd-desk|https://github.com/galaxy-s10/billd-desk.git|桌面客户端(Electron+Vue3) & Web远控端"
  "billd-desk-server|https://github.com/galaxy-s10/billd-desk-server.git|信令与业务服务端(Node+Koa2+TS)"
  "billd-desk-admin|https://github.com/galaxy-s10/billd-desk-admin.git|Web管理后台(Vue3+NaiveUI)"
)

if [[ $INCLUDE_MOBILE -eq 1 ]]; then
  REPO_LIST+=("billd-desk-flutter|https://github.com/galaxy-s10/billd-desk-flutter.git|移动端App(Flutter3+WebRTC)")
fi

for item in "${REPO_LIST[@]}"; do
  IFS='|' read -r name url desc <<< "$item"
  target="${REPOS_DIR}/${name}"
  if [[ -n "$MIRROR_PREFIX" ]]; then
    clone_url="${MIRROR_PREFIX%/}/${url}"
  else
    clone_url="$url"
  fi

  echo ""
  echo "[*] 处理仓库: ${name} (${desc})"
  if [[ -d "${target}/.git" ]]; then
    git -C "$target" pull --ff-only
  else
    git clone --depth 1 "$clone_url" "$target"
  fi
done

echo ""
echo "[OK] 全部仓库已就绪：${REPOS_DIR}"
