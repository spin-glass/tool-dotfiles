# dotfiles

Personal dotfiles: Ghostty, herdr, zsh, tmux, git, Zed, Orca, Kiro CLI, Spec Kit, and mise-managed dev tools.

## New machine setup

```sh
# 0. Command Line Tools (provides git)
xcode-select --install

# 1. Homebrew — run the official installer from https://brew.sh then, for the current shell:
eval "$(/opt/homebrew/bin/brew shellenv)"

# 2. Clone, and name this machine (a folder name under hosts/: mbp or mini)
git clone https://github.com/spin-glass/tool-dotfiles.git ~/dotfiles
mkdir -p ~/.config/dotfiles && echo mbp > ~/.config/dotfiles/host

# 3. Install what the Brewfiles declare (common, then this machine's)
brew bundle --file ~/dotfiles/Brewfile
brew bundle --file ~/dotfiles/hosts/$(cat ~/.config/dotfiles/host)/Brewfile

# 4. Bootstrap mise config, then let mise do the rest
mkdir -p ~/.config/mise && ln -sf ~/dotfiles/mise/config.toml ~/.config/mise/config.toml
mise trust ~/dotfiles/mise/config.toml
mise run setup                           # symlink all configs (backs up existing), TPM
mise install                             # dev tools incl. herdr from mise/config.toml
exec zsh
```

`mise run setup` creates symlinks idempotently, using mise's
[dotfiles](https://mise.jdx.dev/dotfiles.html) feature. Existing real files are
moved to `~/.local/state/mise/dotfiles-backups/<timestamp>/` before linking. It also installs herdr plugins
(reviewr, pluck) when `herdr` is on PATH — rerun it once after `mise install`
on a fresh machine.

Orca ships from the non-official `stablyai/orca` tap, so the Brewfile grants
Homebrew tap trust for that one cask (not the whole tap). `brew bundle` applies
it — no separate `brew trust` step.

## 複数の Mac で使う

役割の違う Mac（開発用の MacBook Pro と、常時起動の Mac mini）で同じリポジトリを使う。
共通の設定はリポジトリの直下に、その機だけの設定は `hosts/<名札>/` に置く。

- **名札**: 各機に `~/.config/dotfiles/host` を1回だけ置く（中身は `mbp` か `mini`）。
  ホスト名では見分けない。名札が無いと `mise run setup` と `mise run doctor` は止まり、作り方を1行出す。
- **リンク**: `mise.toml`（共通）と `mise.<名札>.toml`（機別）の `[dotfiles]` に
  `"先" = { source = "元", mode = "symlink" }` を1行書く。`mise run setup` がそのとおりに張る。
  mise に任せるのはリンクだけ。Homebrew は下の Brewfile、常駐と毎日の取り込みは tool-mac-update が受け持ち、
  `mise bootstrap` は使わない（版の固定ができず、今ある常駐を引き取れないため）。
- **Homebrew**: `Brewfile`（共通）と `hosts/<名札>/Brewfile`（機別）には「何が入っているか」だけを書く。
  版上げと固定（pin）は tool-mac-update の設定が正本なので、`pin: true` は書かない。
  既に使っている機で入れるときは `brew bundle install --no-upgrade --file <Brewfile>`（付けないと版上げもする）。
- **この機だけの設定**: `~/.zshrc.local` と `~/.gitconfig.local` があれば読む（リポジトリには入れない）。
  `gh auth setup-git` が足す credential の設定は `~/.gitconfig.local` に置く。
- **公開できない設定**: `~/dotfiles-private`（非公開リポジトリ）があれば、同じ形の
  `mise.toml`・`mise.<名札>.toml`・`Brewfile`・`hosts/<名札>/services.txt` を重ねて読み、
  `setup.sh` があれば `mise run setup` の中で呼ぶ。無ければ何もしない。

### ずれの点検

```sh
mise run doctor     # または ~/dotfiles/bin/doctor
```

読み取りだけで、次を調べる。問題が無ければ何も出さず終了コード 0、あれば「項目: 内容」を出して 1。

| 項目 | 見るもの |
|---|---|
| 未コミット・ブランチ・origin | 未コミットの変更、main 以外のブランチ、push していないコミット、取り込んでいないコミット、7日以上の取り込み忘れ |
| リンク | 欠け、向きの違い、リンクのはずの場所にある実ファイル、mise が宣言を読めていないこと |
| brew不足・brew宣言外 | Brewfile にあるのに入っていないもの、入っているのにどの Brewfile にも無いもの（版は見ない）。Homebrew から定義が消えた formula も、自分で入れたものなら宣言外に数える |
| mise不足 | 設定にあるのに入っていない道具 |
| 常駐 | ほかの機の `services.txt` にだけある launchd のラベルが、この機で動いていないか |

直し方: リンクは `mise run setup`。「brew宣言外」は Brewfile に書き足すか、要らなければ手で外す。
Brewfile に書けないまま残すもの（Homebrew から定義が消えた formula など）は、理由を添えて `hosts/<名札>/brew-keep.txt` に書くと指摘から外れる。
`bin/link --missing-only` は、何も無い場所にだけリンクを張る（毎日の自動実行用。既にあるものには触らない）。

## インストーラが書き換える行

`.zshrc` と `.zprofile` には、Kiro CLI・Hermes Agent・grok のインストーラが足した行がそのまま入っている
（どれも `~/.local/bin` などを PATH に足すだけで、道具が入っていない機でもシェルの起動は壊れない）。
本体は brew でも mise でも管理していない。Kiro CLI は https://kiro.dev から入れる（コマンド名は `kiro-cli`）。

インストーラは、リンクの先にあるこのリポジトリのファイルを直接書き換える。書き換えられたら
`mise run doctor` が「未コミット」として出すので、内容を見てコミットする。

## Spec Kit

`specify` (GitHub Spec Kit) は mise 管理なので `mise install` で入る。利用は
プロジェクト単位で初期化が要る:

```sh
cd <project>
specify init --here --integration claude   # .specify/ と .claude/skills/speckit-* を配置
```

`--ai` は旧版のフラグ。0.16 系では `--integration` に変わっている。

この dotfiles 自身は初期化していない（設定リポジトリで spec 駆動する必要がないため）。

## Layout

Which file is linked where is listed in `mise.toml` (all machines) and
`mise.<name>.toml` (one machine). Those files are the source of truth.

| Path | What |
|---|---|
| `mise.toml`, `Brewfile` | Links and Homebrew packages for every machine |
| `mise.mbp.toml`, `mise.mini.toml` | Links for one machine |
| `hosts/mbp/`, `hosts/mini/` | Homebrew packages and mise pins for one machine |
| `bin/setup`, `bin/link`, `bin/doctor` | What `mise run setup` / `mise run doctor` run |
| `mise/config.toml` | mise tools and the tasks above |

`~/.claude/settings.json` is not symlinked (Claude Code rewrites it); `mise run setup`
merges the `statusLine` key into it only when absent.

## Policy

- No secrets, tokens, private hostnames, or work-specific information in this repo.
- Secrets are managed separately (sops + age via mise `[env]`) and are never committed here.
