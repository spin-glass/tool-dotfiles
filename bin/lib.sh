# bin/ の各スクリプトが読み込む共通の関数。単体では実行しない。
# macOS 標準の bash 3.2 で動く書き方にしている。
# shellcheck shell=bash

DOTFILES_REPO="${DOTFILES_REPO:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}"
# 公開できない設定を置く、任意の非公開リポジトリ。無ければ何もしない。
DOTFILES_OVERLAY="${DOTFILES_OVERLAY:-$HOME/dotfiles-private}"
DOTFILES_HOST_FILE="${DOTFILES_HOST_FILE:-$HOME/.config/dotfiles/host}"

# この機の名札（hosts/ のフォルダ名）を HOST に読む。
# ホスト名では見分けない。macOS のホスト名は、同じ名前の機がネットワークにいるだけで変わる。
load_host() {
  local names
  names="$(cd "$DOTFILES_REPO/hosts" 2>/dev/null && ls -d -- */ 2>/dev/null | tr -d / | paste -sd'|' -)"
  if [ ! -s "$DOTFILES_HOST_FILE" ]; then
    echo "名札がありません。作り方: mkdir -p $(dirname "$DOTFILES_HOST_FILE") && echo <$names> > $DOTFILES_HOST_FILE" >&2
    return 2
  fi
  HOST="$(tr -d '[:space:]' < "$DOTFILES_HOST_FILE")"
  if [ ! -d "$DOTFILES_REPO/hosts/$HOST" ]; then
    echo "名札 '$HOST' に合う hosts/$HOST がありません。$DOTFILES_HOST_FILE に <$names> のどれかを書く" >&2
    return 2
  fi
}

# 設定を重ねる順のルート（このリポジトリ → 非公開の重ね）。
roots() {
  echo "$DOTFILES_REPO"
  if [ -d "$DOTFILES_OVERLAY" ]; then echo "$DOTFILES_OVERLAY"; fi
}

# リンクの一覧を「元<TAB>先」で出す。各ルートの links.txt（共通）→ hosts/<名札>/links.txt（機別）の順。
# links.txt の書式: 「元（ルートからの相対）  先（~ はホーム）」。先は空白を含んでよい。# で始まる行は注釈。
manifest() {
  local root f src dst
  roots | while read -r root; do
    for f in "$root/links.txt" "$root/hosts/$HOST/links.txt"; do
      [ -f "$f" ] || continue
      while read -r src dst; do
        case "$src" in '' | '#'*) continue ;; esac
        case "$dst" in '~/'*) dst="$HOME/${dst#\~/}" ;; esac
        printf '%s\t%s\n' "$root/$src" "$dst"
      done < "$f"
    done
  done
}
