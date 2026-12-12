#!/usr/bin/env bash
# Деплой сайтов CyberX: сборка + выкладка на GitHub Pages.
# Использование: ./deploy.sh contests|wheel ["коммит ..."]
set -euo pipefail

SITE="${1:-}"
shift || true
MSG="${*:-Обновление сайта}"

case "$SITE" in
  contests)
    REPO_URL="https://github.com/cyberxwin81/cyberxwin81.github.io.git"
    DIR="cyberxwin81.github.io"
    ;;
  wheel)
    REPO_URL="https://github.com/cyberxwin81/cyberxseason2.git"
    DIR="cyberxseason2"
    ;;
  *)
    echo "Использование: ./deploy.sh contests|wheel [\"сообщение коммита\"]" >&2
    exit 1
    ;;
esac

cd "$(dirname "$0")"

if [ ! -d "$DIR/.git" ]; then
  echo "Клонирую $REPO_URL (ветка source)..."
  GIT_TERMINAL_PROMPT=0 git clone --branch source "$REPO_URL" "$DIR"
fi

cd "$DIR"

# актуальная ветка source
git fetch origin source --depth 1
git checkout source
git pull --ff-only origin source || true

# сборка
[ -d node_modules ] || npm ci --no-audit --no-fund
npm run build

# 1) исходники -> source
git add -A
if ! git diff --cached --quiet; then
  git -c user.name="${GIT_USER:-sorokin1969s-hash}" \
      -c user.email="${GIT_EMAIL:-sorokin1969s-hash@users.noreply.github.com}" \
      commit -m "$MSG"
fi
git push origin source

# 2) сборка -> main (через worktree, статика на main сохраняется)
git fetch origin main:refs/remotes/origin/main --depth 1 -f
WT="../deploy-$SITE"
if [ -d "$WT/.git" ] || git worktree list | grep -q "$WT"; then
  git -C "$WT" fetch origin main:refs/remotes/origin/main --depth 1 -f
  git -C "$WT" reset --hard origin/main
else
  rm -rf "$WT"
  git worktree add "$WT" origin/main --detach
fi
cd "$WT"
rm -f assets/index-*.js assets/index-*.css index.html
cp "../$DIR/dist/index.html" .
cp ../$DIR/dist/assets/index-*.js ../$DIR/dist/assets/index-*.css assets/ 2>/dev/null || true
# новые статические файлы из public (например видео attract-режима)
if [ -d "../$DIR/dist/assets/idle" ]; then
  mkdir -p assets/idle
  cp ../$DIR/dist/assets/idle/* assets/idle/
fi
git add -A
git add -f assets/ 2>/dev/null || true
git -c user.name="${GIT_USER:-sorokin1969s-hash}" \
    -c user.email="${GIT_EMAIL:-sorokin1969s-hash@users.noreply.github.com}" \
    commit -m "Деплой: $MSG" || echo "Нет изменений для деплоя"
git push origin HEAD:main

echo ""
echo "Готово. Через ~30 секунд сайт обновится:"
[ "$SITE" = "contests" ] && echo "  https://cyberxwin81.github.io/" || echo "  https://cyberxwin81.github.io/cyberxseason2/"
