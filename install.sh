#!/usr/bin/env bash
# config/<name> を ~/.config/<name> へシンボリックリンクする。
#
#   ./install.sh             リンクを作成・更新する
#   ./install.sh uninstall   このリポジトリを指すリンクだけを削除する
#
# macOS 標準の bash は 3.2 で止まっているため、連想配列や mapfile は使わない。
set -euo pipefail

REPO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
CONFIG_HOME="$HOME/.config"

# rex はディレクトリにマシン固有の terminfo-hosts を置くため、
# ディレクトリごとではなく init.lua だけをファイル単位でリンクする。
COMMON_TARGETS=(git fish nvim lazygit gh-dash rex/init.lua)
MACOS_TARGETS=(karabiner paneru)
# エージェント指示は1つの実体を複数のツールに読ませる。宛先が ~/.config の外にも
# 出るため、`config 配下の相対パス:$HOME 起点の宛先` で書く。
AGENT_TARGETS=(
  "agents/AGENTS.md:.config/opencode/AGENTS.md"
  "agents/AGENTS.md:.claude/CLAUDE.md"
)
# config/alacritty と config/tmux は chezmoi から移行した際の名残。
# config/zellij と config/herdr はマルチプレクサを移行した際の名残。
# config/ghostty は端末を rex のクライアントへ移行した際の名残。
# config/yabai と config/skhd はウィンドウマネージャを paneru へ移行した際の名残。
# いずれも使っていないため対象に含めない。

targets() { # -> <config 配下の相対パス>:<$HOME 起点の宛先>
  printf '%s\n' "${COMMON_TARGETS[@]}" | while read -r name; do
    printf '%s:.config/%s\n' "$name" "$name"
  done
  if [ "$(uname -s)" = Darwin ]; then
    printf '%s\n' "${MACOS_TARGETS[@]}" | while read -r name; do
      printf '%s:.config/%s\n' "$name" "$name"
    done
  fi
  printf '%s\n' "${AGENT_TARGETS[@]}"
}

link_destination() { # <パス> -> リンクの参照先。リンクでなければ空
  if [ -L "$1" ]; then readlink "$1"; fi
}

backup_path() { # <パス> -> まだ使われていない退避先
  # local と代入を分けないと date の失敗を set -e が拾えない。
  local timestamp
  timestamp=$(date +%Y%m%d-%H%M%S)
  local base="$1.bak.$timestamp"
  local candidate=$base
  local suffix=1
  while [ -e "$candidate" ]; do
    candidate="$base.$suffix"
    suffix=$((suffix + 1))
  done
  printf '%s' "$candidate"
}

link_target() { # <config 配下の相対パス> <$HOME 起点の宛先> -> ok | link | backup
  local source="$REPO_DIR/config/$1"
  local destination="$HOME/$2"
  local action=link

  if [ "$(link_destination "$destination")" = "$source" ]; then
    printf 'ok'
    return
  fi

  # 実体だけを退避する。リンクは中身を持たないので張り替えるだけでよい。
  if [ -e "$destination" ] && [ ! -L "$destination" ]; then
    mv "$destination" "$(backup_path "$destination")"
    action=backup
  fi

  mkdir -p "$(dirname "$destination")"
  ln -sfn "$source" "$destination"
  printf '%s' "$action"
}

unlink_target() { # <config 配下の相対パス> <$HOME 起点の宛先> -> unlink | skip
  local destination="$HOME/$2"

  if [ "$(link_destination "$destination")" != "$REPO_DIR/config/$1" ]; then
    printf 'skip'
    return
  fi

  rm "$destination"
  printf 'unlink'
}

report() { printf '  %-6s %s\n' "$1" "$2"; }

install_all() {
  local name destination action
  local linked=0 restored=0 unchanged=0

  mkdir -p "$CONFIG_HOME"
  while IFS=: read -r name destination; do
    action=$(link_target "$name" "$destination")
    report "$action" "$HOME/$destination"
    case "$action" in
      link) linked=$((linked + 1)) ;;
      backup) linked=$((linked + 1)); restored=$((restored + 1)) ;;
      ok) unchanged=$((unchanged + 1)) ;;
    esac
  done < <(targets)

  printf '\n%d linked, %d backed up, %d unchanged\n' "$linked" "$restored" "$unchanged"
}

uninstall_all() {
  local name destination action
  local removed=0 kept=0

  while IFS=: read -r name destination; do
    action=$(unlink_target "$name" "$destination")
    report "$action" "$HOME/$destination"
    case "$action" in
      unlink) removed=$((removed + 1)) ;;
      skip) kept=$((kept + 1)) ;;
    esac
  done < <(targets)

  printf '\n%d unlinked, %d skipped\n' "$removed" "$kept"
}

case "${1:-install}" in
  install) install_all ;;
  uninstall) uninstall_all ;;
  *)
    printf 'usage: %s [install|uninstall]\n' "$0" >&2
    exit 2
    ;;
esac
