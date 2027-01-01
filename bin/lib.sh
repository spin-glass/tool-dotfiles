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

# リンクの宣言は各ルートの mise.toml（共通）と mise.<名札>.toml（機別）の [dotfiles]。
# 張るのも調べるのも mise に任せる。launchd から呼ばれても見つかるよう、PATH に無ければ Homebrew の場所を見る。
MISE="$(command -v mise || echo /opt/homebrew/bin/mise)"

# mise_dot <ルート> <mise dotfiles の引数...>
# 信頼していない設定は読まれずエラーになるので、このルートの設定だけを、この呼び出しの間だけ信頼する。
mise_dot() {
  local root="$1"
  shift
  MISE_TRUSTED_CONFIG_PATHS="$root" "$MISE" -C "$root" -E "$HOST" dotfiles "$@"
}

# 1つのルートのリンクの状態を「状態<TAB>元<TAB>先」で出す（読み取りだけ）。
# 状態は applied・missing（何も無い）・differs（向きの違うリンクか実ファイル）・source_missing（元が無い）。
# 調べられなかったときは「error<TAB>理由」を出す。mise の仕様が変わって宣言が読まれなくなると
# 「ずれ無し」に見えてしまうので、読まれた数が宣言より少ないときも error にする。
link_states() {
  local root="$1" json want
  if ! json="$(mise_dot "$root" status --json 2>/dev/null)"; then
    printf 'error\t%s\n' "mise で調べられない（$(mise_dot "$root" status --json 2>&1 >/dev/null | head -1)）"
    return
  fi
  want="$(cat "$root/mise.toml" "$root/mise.$HOST.toml" 2>/dev/null | grep -oE '^"[^"]+"' | sort -u | wc -l | tr -d ' ')"
  printf '%s' "$json" | /usr/bin/python3 -c '
import json, os, sys
want = int(sys.argv[1])
try:
    rows = [(f["state"], os.path.expanduser(f["source"]), os.path.expanduser(f["target"])) for f in json.load(sys.stdin)["files"]]
except (ValueError, KeyError, TypeError) as e:
    sys.exit(print(f"error\tmise の出力を読めない（{type(e).__name__}: {e}）"))
for r in rows:
    print(*r, sep="\t")
if len(rows) < want:
    print(f"error\t宣言 {want} 件のうち {len(rows)} 件しか mise が読んでいない")
' "$want"
}
