#!/usr/bin/env bash
# Flutter Web 版をビルドして、GitHub Pages（gh-pages ブランチ）に公開する。
#
# 使い方（リポジトリのどこからでも）:
#   scripts/deploy_github_pages.sh
#
# 公開先: https://<ユーザー名>.github.io/<リポジトリ名>/
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REMOTE_URL="$(git -C "$REPO_ROOT" remote get-url origin)"
# https://github.com/<ユーザー名>/<リポジトリ名>.git から取り出す
REPO_NAME="$(basename "$REMOTE_URL" .git)"
OWNER="$(basename "$(dirname "$REMOTE_URL")")"
BASE_HREF="/${REPO_NAME}/"
SITE_URL="https://$(echo "$OWNER" | tr '[:upper:]' '[:lower:]').github.io${BASE_HREF}"

cd "$REPO_ROOT/app"
# Git Bash が "/リポジトリ名/" を Windows のパスに書き換えないようにする
MSYS_NO_PATHCONV=1 flutter build web --release --base-href "$BASE_HREF"

OUT="$REPO_ROOT/app/build/web"
# GitHub Pages は「どの URL でも index.html を返す」設定ができないので、
# /invite/コード などを直接開いてもアプリが起動するよう 404.html にも同じものを置く
cp "$OUT/index.html" "$OUT/404.html"
# Jekyll（GitHub Pages の自動変換）を使わない
touch "$OUT/.nojekyll"

DEPLOY_DIR="$(mktemp -d)"
trap 'rm -rf "$DEPLOY_DIR"' EXIT
cp -r "$OUT/." "$DEPLOY_DIR/"
cd "$DEPLOY_DIR"
git init -q -b gh-pages
git add -A
MESSAGE="公開: $(git -C "$REPO_ROOT" rev-parse --short HEAD)"
if [ -n "${COMMIT_TRAILER:-}" ]; then
  git -c user.name="$(git -C "$REPO_ROOT" config user.name)" \
    -c user.email="$(git -C "$REPO_ROOT" config user.email)" \
    commit -q -m "$MESSAGE" -m "$COMMIT_TRAILER"
else
  git -c user.name="$(git -C "$REPO_ROOT" config user.name)" \
    -c user.email="$(git -C "$REPO_ROOT" config user.email)" \
    commit -q -m "$MESSAGE"
fi
# gh-pages はビルド結果だけを置くブランチなので、毎回まるごと置き換える
git push -q -f "$REMOTE_URL" gh-pages

echo "gh-pages に公開しました（反映まで1〜2分かかります）: $SITE_URL"
