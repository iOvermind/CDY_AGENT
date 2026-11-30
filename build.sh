#!/usr/bin/env bash
#
# 在本機建出 compose.yaml 要用的兩個 image（本機的 CPU 架構）。
#
#     ./build.sh
#
# 它不啟動任何東西；起停交給 docker compose 或 Dockhand。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

AGENT_IMAGE="${AGENT_IMAGE:-cdy_agent:latest}"
EGRESS_IMAGE="${EGRESS_IMAGE:-cdy_agent_egress:latest}"
VERSION="$(cat "$ROOT/VERSION")"   # 寫進 image 的 version label，也另標成 <名稱>:<版本號>（RELEASE_RULES §3.4）

say() { printf '\033[36m[build]\033[0m %s\n' "$*"; }
die() { printf '\033[31m[build]\033[0m %s\n' "$*" >&2; exit 1; }

command -v docker >/dev/null 2>&1 || die '找不到 docker。'
docker info >/dev/null 2>&1 || die 'Docker 裝了但連不上 daemon。'

# 資料目錄先建好再交給 Docker，免得被建成 root 擁有的空目錄。
mkdir -p "$ROOT/data/workspace" "$ROOT/data/home" "$ROOT/data/repos" "$ROOT/data/tmux" "$ROOT/data/filebrowser"

say "建置 ${EGRESS_IMAGE}……"
docker build --build-arg VERSION="$VERSION" --tag "$EGRESS_IMAGE" --tag "cdy_agent_egress:${VERSION}" "$ROOT/egress"

say "建置 ${AGENT_IMAGE}……"
docker build --build-arg VERSION="$VERSION" --tag "$AGENT_IMAGE" --tag "cdy_agent:${VERSION}" "$ROOT"

say '完成。docker compose up -d 之後打開 http://127.0.0.1:7681'
