#!/usr/bin/env bash
#
# 在本機建 linux/amd64 的 image 並推上 Docker Hub。
# GitHub Actions（.github/workflows/docker.yml）已停用（省額度），推 image 一律用這支。
# HEAD 上有 vX.Y.Z tag（剛跑完 scripts/release.sh）時，另外推 :X.Y.Z。
#
#     docker login -u overmindyuan   # 第一次
#     ./push-hub.sh                  # macOS 上會先要你輸入登入密碼解鎖鑰匙圈
#
# 在 Apple Silicon 上建 amd64 要靠模擬，會比較慢。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

HUB_USER="${HUB_USER:-overmindyuan}"
AGENT_REPO="${AGENT_REPO:-$HUB_USER/cdy_agent}"
EGRESS_REPO="${EGRESS_REPO:-$HUB_USER/cdy_agent_egress}"
PLATFORM="${PLATFORM:-linux/amd64}"
VERSION="$(cat "$ROOT/VERSION")"   # 寫進 image 的 version label

say() { printf '\033[36m[hub]\033[0m %s\n' "$*"; }
die() { printf '\033[31m[hub]\033[0m %s\n' "$*" >&2; exit 1; }

# macOS 的 Docker Hub 登入存在鑰匙圈（osxkeychain）；鑰匙圈鎖著（例如從 SSH 連進來）push 會失敗。
# 先解鎖：這裡會問登入密碼。
if [ "$(uname -s)" = Darwin ]; then
  say '解鎖鑰匙圈（輸入這台 Mac 的登入密碼）……'
  security -v unlock-keychain "$HOME/Library/Keychains/login.keychain-db" || die '鑰匙圈解鎖失敗'
fi

grep -q 'index.docker.io' "${DOCKER_CONFIG:-$HOME/.docker}/config.json" 2>/dev/null \
  || die "還沒登入 Docker Hub，先跑 docker login -u ${HUB_USER}"

[ -z "$(git status --porcelain)" ] || die '工作目錄有沒 commit 的改動，先 commit 再推（tag 要對得上 commit）。'
sha="sha-$(git rev-parse --short=7 HEAD)"

# HEAD 剛好是某個版本 tag（vX.Y.Z）就多推 :X.Y.Z。
ver_tag="$(git tag --points-at HEAD | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)"
egress_extra=()
agent_extra=()
if [ -n "$ver_tag" ]; then
  egress_extra=(--tag "${EGRESS_REPO}:${ver_tag#v}")
  agent_extra=(--tag "${AGENT_REPO}:${ver_tag#v}")
  say "HEAD 是 ${ver_tag}，另外推 :${ver_tag#v}"
fi

say "推送 ${EGRESS_REPO}:latest、:${sha}（${PLATFORM}）……"
docker buildx build --platform "$PLATFORM" --push --build-arg VERSION="$VERSION" \
  --tag "${EGRESS_REPO}:latest" --tag "${EGRESS_REPO}:${sha}" ${egress_extra[@]+"${egress_extra[@]}"} "$ROOT/egress"

say "推送 ${AGENT_REPO}:latest、:${sha}（${PLATFORM}）……"
docker buildx build --platform "$PLATFORM" --push --build-arg VERSION="$VERSION" \
  --tag "${AGENT_REPO}:latest" --tag "${AGENT_REPO}:${sha}" ${agent_extra[@]+"${agent_extra[@]}"} "$ROOT"

say '完成。在 Dockhand 用 compose.hub.yaml 重新部署，就會拉到新的 latest。'
