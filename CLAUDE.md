# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A personal **macOS** dotfiles repository managed with [chezmoi](https://chezmoi.io). Config files
(zsh, git, VS Code) live under `home/` as a chezmoi source and are rendered into `$HOME` by
`chezmoi apply`. Machine setup (Homebrew, mise, oh-my-zsh, nodenv, VS Code extensions) is done by plain,
individually testable shell scripts under `install/`, exercised by [Bats](https://github.com/bats-core/bats-core)
and GitHub Actions CI. Modeled on https://zenn.dev/shunk031/articles/testable-dotfiles-management-with-chezmoi.

## Layout

```
.chezmoiroot                       # contains "home" — the chezmoi source dir
.claude/                           # このリポジトリ用の Claude 設定（配らない）: skills/apply-merged と hooks/after-merge.sh
scripts/apply-merged.sh            # マージ済み PR の home/ の変更だけを、ライブを潰さずに $HOME へ apply する
home/                              # chezmoi source (rendered into $HOME)
├── .chezmoi.yaml.tmpl             # prompts for name/email on init → chezmoi config data
├── dot_zshrc                      # → ~/.zshrc (thin loader: oh-my-zsh + sources dot_config/zsh/*.zsh)
├── dot_gitconfig.tmpl             # → ~/.gitconfig ({{ .name }}/{{ .email }} templated)
├── dot_gitignore_global           # → ~/.gitignore_global
├── dot_config/mise/config.toml    # → ~/.config/mise/config.toml (pinned node/python/java)
├── dot_config/zsh/{options,aliases,tools}.zsh # → ~/.config/zsh/... (split zshrc: shell opts / aliases / env+mise+wtp+gcloud)
├── dot_config/zsh/git-worktree.zsh # → ~/.config/zsh/... (wrm/brm/bd cleanup fns, sourced by dot_zshrc)
├── dot_config/zsh/herdr-lib.zsh   # → ~/.config/zsh/... (herdr の TUI と app の差を吸収する層。hello-run・dev-server・プラグインが source)
├── dot_config/herdr-app/keys.json # → ~/.config/herdr-app/keys.json (Herdr.app のキー。プラグインのピッカーをタブで開く)
├── dot_config/herdr-app/mods/nvim-open/ # → ~/.config/herdr-app/mods/nvim-open/ (端末のパスを Cmd+クリックで herdr-nvim の nvim に開く link handler)
├── dot_config/hello-run/prompt{,-scratch}.md # → ~/.config/hello-run/ (hello-run が claude に送る初期プロンプトのテンプレート。issue 用と --scratch 用)
├── dot_config/hello-run/{prompt-kb,kb-readme}.md # → ~/.config/hello-run/ (kb を繋いだときに足す文と、kb の issue README の雛形)
├── dot_config/kb/executable_autosave.sh # → ~/.config/kb/autosave.sh (kb を全部コミットして push。launchd が 10 分ごとに呼ぶ)
├── Library/LaunchAgents/com.kokikono.kb-autosave.plist.tmpl # → ~/Library/LaunchAgents/ (autosave の launchd 定義)
├── Library/LaunchAgents/com.kokikono.writing-retro.plist.tmpl # → ~/Library/LaunchAgents/ (writing-retro を毎日 19 時に回す)
├── Library/LaunchAgents/com.kokikono.review-insights.plist.tmpl # → ~/Library/LaunchAgents/ (review-insights の毎朝の自動実行)
├── dot_config/zsh/dev-server.zsh  # → ~/.config/zsh/... (worktree ごとの dev サーバー CLI)
├── dot_config/dev-server/apps.example.json # → ~/.config/dev-server/ (アプリ表の雛形。実表は <repo>.json で非追跡)
├── dot_claude/                    # → ~/.claude/ (CLAUDE.md→AGENTS.md, settings.json, .mcp.json, statusline, hooks/, scripts/, skills/)
├── dot_codex/, dot_gemini/, private_dot_cursor/  # → 他エージェント CLI の設定
├── dot_config/{karabiner,ghostty,wezterm,zed,herdr,private_gh,git}/  # → 各アプリ設定（herdr は config.toml + 自作 plugin）
├── dot_config/helix/config.toml   # → ~/.config/helix/config.toml (TUI エディタ。herdr の prefix+Shift+E から開く)
├── dot_config/nvim/{init.lua,nvim-pack-lock.json} # → ~/.config/nvim/ (Herdr.app の herdr-nvim が起動する nvim。LSP・Tree-sitter・配色・Markdown の自動プレビュー)
├── dot_default-gems               # → ~/.default-gems (mise が Ruby を入れるときに一緒に入れる gem。ruby-lsp)
├── dot_zprofile, dot_zshenv       # → ~/.zprofile (brew shellenv + OrbStack), ~/.zshenv (rustup の PATH)
├── Library/Application Support/Code/User/{settings,keybindings}.json  # → VS Code user config
└── .chezmoiscripts/
    └── run_onchange_install.sh.tmpl   # on `apply`, runs install/macos/*.sh (re-runs when they change)
install/
├── common/lib.sh                  # shared helpers (REPO_ROOT, log, has)
└── macos/{brew,gpg,mise,ohmyzsh,nodenv,vscode,gh,skills,herdr,kb,writing-retro,review-insights}.sh
install/macos/kb-seed/              # kb を初めて作るときに置く CLAUDE.md と .gitignore
install/macos/vscode-extensions.txt # one extension ID per line (used by vscode.sh)
install/macos/gh-extensions.txt     # one `<owner>/<repo>` per line (used by gh.sh)
install/macos/skills-lock.json      # `npx skills` の lock のコピー（skills.sh が復元に使う）
tests/
├── test_helper.bash               # finds REPO_ROOT via .chezmoiroot
├── install/macos/*.bats           # unit tests for each install script
├── claude/skills-db.bats          # unit tests for the learning-code skill's skills-db.sh
├── claude/takt-order.bats         # unit tests for the takt-order skill's kb.sh / takt.sh
├── claude/review-before-pr.bats   # unit tests for the PR-before-review hook
├── claude/pr-followup.bats        # unit tests for the after-PR hook and pr-followup's status script
├── claude/mutation-check.bats     # unit tests for the mutation-check skill's run_mutations.py / gen_mutations{.py,_ruby.rb} / kb.sh
├── claude/kb-checks.bats          # unit tests for the hook that runs kb's checks after edits and before commits / PRs
├── claude/comment-check.bats      # unit tests for the comment-check skill's added_comments.py
├── claude/multi-review.bats       # unit tests for the multi-review skill's multi-review.sh (CLI をスタブ)
├── claude/parallel-impl.bats      # unit tests for the parallel-impl skill's panes.zsh (herdr-app・hc・wt をスタブ)
├── claude/japanese-reply.bats     # unit tests for the Stop hook that makes Claude rewrite English replies
├── claude/writing-retro{,-auto}.bats # unit tests for the writing-retro skill's retro.sh / auto.sh
├── claude/review-insights.bats    # unit tests for the review-insights skill's stack.sh / daily.sh
├── claude/report-my-channel.bats  # unit tests for the report-my-channel skill's local-routine.sh (launchd)
├── kb/autosave.bats               # unit tests for the kb autosave script
├── zsh/{hello-run,herdr-lib,dev-server}.bats # unit tests for the zsh modules (herdr を stub する)
├── scripts/{apply-merged,after-merge}.bats # マージ後の apply のスクリプトと、それを呼ばせる hook
├── lint/conventions.bats          # CLAUDE.md の落とし穴（bats の [[ ]]、zsh の path 変数）を grep で検査
└── files/apply.bats               # E2E: chezmoi apply into a throwaway HOME, assert output
.github/workflows/ci.yml           # macOS CI: bats + apply E2E (weekly full setup)
```

## chezmoi model

- `chezmoi apply` renders `home/` into `$HOME`. `dot_` → `.`, `*.tmpl` files are Go templates,
  `run_onchange_*` scripts execute when their rendered content changes.
- Editing a file here does **not** take effect until `chezmoi apply` (unlike the old symlink model).
- **マージした PR の反映は `scripts/apply-merged.sh <PR番号>`（スキル `apply-merged`）で行い、素の `chezmoi apply` は叩かない。**
  理由は 2 つ。① chezmoi のソースはこのチェックアウトそのもので、作業中のブランチにいるとマージしていない変更まで配る
  ② 下の「アプリが書き換えるファイル」は、丸ごと apply するとライブ側の変更が消える。スクリプトは origin/master を
  一時的な worktree に出し、PR が `home/` で変えたファイルのうち、ライブが PR の前の内容のままのものだけを apply する。
  それ以外は `conflict` として PR の前後の内容を残し、スキルが変更分だけをライブに足す。消したファイルと install
  スクリプトは扱わない（報告するだけ）。Claude が `gh pr merge` を実行すると、プロジェクトの hook
  （`.claude/hooks/after-merge.sh`）がこのスキルを呼ばせる。ブラウザでマージしたときは `/apply-merged <番号>`
- `home/.chezmoi.yaml.tmpl` uses `promptStringOnce` for `name`/`email`; those flow into `dot_gitconfig.tmpl`.
- `run_onchange_install.sh.tmpl` embeds a sha256 of each `install/**/*.sh` (via `glob`+`include`+`sha256sum`)
  so the install scripts re-run only when they change. It invokes them by
  `{{ .chezmoi.sourceDir }}/../install/macos/*.sh`.

## install/ script conventions

Every script is testable: `set -Eeuo pipefail`, logic in named functions + a `main`, and a source guard
so sourcing defines functions without running anything:

```bash
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then main "$@"; fi
```

Scripts are idempotent and skip gracefully when a prerequisite (brew/nodenv/code) is missing.

## Testing

- Run all tests: `bats -r tests/` (needs `brew install bats-core chezmoi`).
- `tests/files/apply.bats` applies into `$BATS_TEST_TMPDIR` with `--exclude scripts` (no brew side effects).
- Add a script → add `tests/install/macos/<name>.bats` alongside it.
- **Assertions must not be a bare `[[ ... ]]` in the middle of a test.** macOS の bash では
  errexit が `[[ ]]` の失敗で止まらないので、行末以外の `[[ ]]` は失敗しても ok になる
  （`[ ... ]` は止まる）。`|| false` を付けること。これを知らずに書いた assertion が
  90 箇所近くあり、付けて初めて 1 件が本当に落ちた。`tests/lint/conventions.bats` が、行全体が
  `[[ ]]` で `|| false` の無い行を見張っている（行末の 1 行でも付ける）。複数行にまたがる `[[ ]]` は
  検査できないので、1 行に収めること。
- **`@test` titles must be ASCII** — bats mangles multibyte (Japanese) test names. Keep Japanese in comments only.

## Bootstrapping a new machine

```
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply KokiKono
```

`chezmoi apply` runs `run_onchange_install.sh` which chains `install/macos/{brew,gpg,mise,ohmyzsh,nodenv,vscode,gh,skills,herdr,kb,writing-retro,review-insights}.sh`
(Homebrew + `brew bundle` from `Brewfile`, `mise install`, oh-my-zsh, nodenv-yarn-install plugin, VS Code extensions).

## Key details when editing

- **`Brewfile`** is the source of truth for installed packages: 14 `tap`, 150 `brew`, 34 `cask`,
  3 `go`, 56 `vscode` (`mas` entries were dropped in c8bb43a; `npm "corepack"` was dropped because
  corepack shims `/opt/homebrew/bin/pnpm` and collides with the `pnpm` formula — see below).
  `chezmoi` and `bats-core` are included. Regenerate with:

  ```
  grep -E '^vscode ' Brewfile > /tmp/vscode-block.txt      # ← 先に退避
  brew bundle dump --force --no-vscode
  grep -v '^#' Brewfile | cat -s > /tmp/bf && mv /tmp/bf Brewfile   # describe コメントを落とす
  printf '\n' >> Brewfile && cat /tmp/vscode-block.txt >> Brewfile
  ```

  **`--no-vscode` を必ず付けること。** `brew bundle dump` は `code --list-extensions` の結果で
  `vscode` 行を上書きするので、拡張が入っていない環境（プロファイルが空、`code` CLI が無い等）で
  素朴に dump すると 54 行の拡張リストが消える。同じ理由で `install/macos/vscode-extensions.txt`
  も `code --list-extensions` が空でないことを確認してから更新する
  (`code --list-extensions > install/macos/vscode-extensions.txt`)。
- **`brew.sh` は `brew bundle` の失敗で止まらない。** chezmoi の `run_onchange` は
  `set -Eeuo pipefail` の下で install スクリプトを順に呼ぶので、`brew.sh` が非 0 を返すと
  **そこでチェーンが止まり、gpg/mise/.../gh/skills/herdr も設定ファイルの配備も走らない**
  （実際 `npm "corepack"` の失敗 1 件で全部止まった）。他のスクリプトと同じ graceful skip に
  揃えてあり、失敗した依存は警告としてログに残すだけで続行する。
  **`brew bundle dump` で Brewfile を作り直したら `brew "pnpm"` と `npm "corepack"` が
  同居していないか確認すること** — corepack はインストール時に `/opt/homebrew/bin/pnpm` へ
  シムを張ろうとし、formula の pnpm が持つ symlink と `EEXIST` で衝突して bundle ごと落ちる。
  `tests/install/macos/brew.bats` が両方を見張っている。
- **GPG 署名は `install/macos/gpg.sh` がマシン側を用意する。** `dot_gitconfig.tmpl` は
  `commit.gpgsign = true` と `[gpg] program = gpg` を持つが、**鍵 ID は持たない** — マシン固有なので
  `[include] path = ~/.config/git/signing.conf` に逃がしてあり、そのファイルは `gpg.sh` が書き出す
  （非追跡。git は存在しない include を黙って無視する）。`gpg.sh` は brew の直後に走り、
  ① `~/.gnupg` を 700 で作り ② `gpg-agent.conf` に `pinentry-program $(command -v pinentry-mac)` と
  キャッシュ TTL を書き ③ `git config user.email` に一致する秘密鍵の fingerprint を `signing.conf` に
  書く。④ 鍵が無ければ `gpg --quick-generate-key ... ed25519 sign never` で作り公開鍵を表示するが、
  **パスフレーズ入力が要るので `[[ -t 0 ]]` かつ `$CI` が空のときだけ** — CI の `e2e-full` や
  `chezmoi apply` 経由では生成せずスキップするので、新マシンでは一度ターミナルから
  `bash install/macos/gpg.sh` を叩くこと。`gnupg` / `pinentry-mac` は Brewfile 済み。
  テストは `gpg`/`pinentry-mac`/`gpgconf`/`git` を PATH にスタブし、`GNUPGHOME` と
  `GIT_SIGNING_CONF` を tmpdir に向けて検証する。
- **ターミナルは Ghostty（`home/dot_config/ghostty/config`）。** WezTerm から移った理由は 2 つで、
  ① 当時使っていた `terminal-browser` が kitty graphics protocol と **kitty unicode placeholders**
  を要求し、WezTerm は後者を持たない（terminal-browser は重いので後に外した）② herdr は画像をインラインの base64 ではなく一時ファイルで渡す
  高速経路を持つが、効くのは「ローカルの Unix **Ghostty** クライアント」だけで、他の端末は
  インラインにフォールバックする。ペイン内で画像やブラウザを動かすならここが効く。
  **ウィンドウマネージャは入れない方針**なので、位置とサイズは端末自身が持つ:
  `window-position-x/y = 0` + 画面より大きい `window-width/height`（セル数。画面サイズに
  丸められるので実質「起動時に最大化」）+ `window-save-state = never`。
  **`window-position-x/y` は「プライマリモニタ左上からのピクセル」で macOS 限定**なので、
  34" を中央に置いていてもシステム設定でメニューバーをそちらへ移してプライマリにしないと
  `(0,0)` が左のモニタを指す。Slack / Notion は Dock 右クリック →「割り当て先: ディスプレイ」で
  固定する（Stage Manager は切ること。割り当てと競合する）。
  `wezterm.lua` は戻せるよう残してあるが、`.zshrc` からは何も参照していない。
- **エディタは Helix（`home/dot_config/helix/config.toml`）。** `EDITOR=hx`（`options.zsh`）。
  herdr から `prefix+Shift+E` で開くが、これは**常設ペインではなく `type = "pane"`**
  （終了したら閉じる一時ズームペイン）。常設にしなかったのは、herdr に **pane を id 指定で
  focus する API が無く**（`pane focus` は方向指定のみ）、`zoom` と `focus` が別管理だから。
  ズームしても入力は元のペインに行ってしまう。一時ペインなら「worktree をまたいでエディタを
  見失う」も起きない。cwd は押したペインのもの（main ならセッションディレクトリ、repo ペイン
  ならその worktree）。`file-picker.hidden = false` は必須 — 既定の `true` だと `.github/` や
  `.claude/` がピッカーに出ない。キーバインドは既定のまま（`space w` は Helix ではウィンドウ
  操作なので、vim の勘で `:write` に潰すと分割が触れなくなる）。`prefix+Shift+G` は lazygit の popup。
- **Helix の言語サーバーは Brewfile で持つ。** Helix は言語ごとに決め打ちのバイナリ名で
  サーバーを起動するので（`hx --health <lang>` で確認できる）、**formula 名がその名前と
  一致していれば `languages.toml` は要らない**。業務リポジトリ（Rails と TypeScript の
  monorepo）で使う分として `typescript-language-server`（ts/tsx）、
  `vscode-langservers-extracted`（json/css/html の 3 つを 1 formula で賄う）、
  `yaml-language-server`、`bash-language-server`、`marksman`（markdown）を入れてある。
  **Ruby だけは Brewfile に無い** — `ruby-lsp` は mise の shim 経由（プロジェクトの Ruby
  ツールチェーン側）で入っており、brew にも formula はあるが別の Ruby を抱えるので
  プロジェクトの gem を見られない。新マシンでは Ruby 環境を整えるまで Ruby の LSP が
  効かない点に注意。`tests/install/macos/brew.bats` が helix とサーバー群の対を見張っている。
- **gh 拡張は `install/macos/gh.sh` が `gh-extensions.txt` から復元する。** 拡張本体は upstream が
  持つので一覧だけを管理する（`skills.sh` と同じ方針）。**未認証だと `gh extension install` が
  対話を求めて固まる**ので `gh auth status` で先に弾く。`gh dash`（`prs` エイリアス）は
  PR / issue の巡回用。以前は pr-screenshot 用に `atani/gh-attach` を入れていたが、gh v2.99.0 で
  標準の `--attach` が入ったので外した（下の github-attach の項）。
- **画像・動画の添付は gh 標準の `--attach`（`home/dot_claude/skills/github-attach/`）。** スキルが
  無いと Claude は GitHub Releases を作って画像を置き、本文からリンクしがちなので、それを止める
  ためのスキル。`pr-screenshot` もアップロード部分はこの方式。実投稿で確かめた挙動として、本文の
  `![alt](path)` は相対・絶対・`./` 有無を問わず置換されるが、**`<img src>` は置換されず**、壊れた
  パスが残ったうえ末尾に同じ画像が足される。`apply.bats` が旧経路（拡張・playwright・`<img>`）の
  非混入を見張っている。
- **Worktree/branch cleanup** lives in `home/dot_config/zsh/git-worktree.zsh` (sourced by `dot_zshrc`):
  `wrm` (remove worktrees whose PR is MERGED / has no PR, via `gh`; candidates are shown in an
  aligned STATE/BRANCH/PATH table in `fzf --multi`, **all pre-selected** (`start:select-all`), so
  Enter deletes the selection and Esc aborts; `-f`/`--force` passes `--force` to
  `git worktree remove`, `-a`/`--all` skips fzf and falls back to the y/N prompt over all
  candidates; PR states come from a single batched `gh pr list` per repo via the shared
  `__gwt_pr_states` helper — same one `wgs` uses — so `wrm` is one `gh` round-trip regardless of
  worktree count, and it aborts rather than treating everything as "no PR" if `gh` fails; during
  deletion it prints a `[n/N] ✔/✘ branch (path)` line per worktree — failures show the git error
  inline and do not stop the rest — followed by a `削除 x 件 / 失敗 y 件` summary; if anything
  failed and `-f` wasn't given, the failed worktrees are re-offered in a second fzf/prompt pass
  that retries them with `--force`. Returns non-zero if removals were still left failing/declined.
  The delete loop itself is `__gwt_remove_worktrees <force> <path\tbranch>...` (leaves failures in
  `__gwt_failed`) and the retry pass is `__gwt_retry_force`), `brm`
  (prune local branches merged
  to the default branch or whose upstream is `[gone]`), `bd` (fzf-pick branch delete with MERGED/UNMERGED
  preview), `wgs` (**read-only** cross-repo search: scans all git repos under a root — default `~/git_clone`,
  args override — and lists worktrees matching `wrm`'s condition; fast via early-skip of repos without extra
  worktrees + one batched `gh pr list` per repo + parallel scan; tune with `WGS_MAX`/`WGS_LIMIT`; cleanup is
  still per-repo `wrm`). All need `fzf` (except `wgs`); `wrm`/`wgs` need `gh`. Worktree **create/switch**
  stays with `wtp`. The default branch is auto-detected (`origin/HEAD` → main/master), so these work across repos.
- **`hello-run`** (`home/dot_config/zsh/hello-run.zsh`, sourced by `dot_zshrc` after `git-worktree.zsh`)
  builds a whole work environment from a GitHub issue: it resolves the issue, has haiku guess a slug,
  creates one worktree per repo under `<root>/.sessions/issue-<N>/`, lays out a herdr tab with a pane
  per repo, and launches `claude` in the main pane. Needs `herdr` (`HERDR_ENV=1`), `wt`, `gh`, `jq`.
  Two things to know when editing:
  - **issue を起票していない作業は `--scratch`。** issue の代わりに「やりたいこと」を
    `$EDITOR` で書かせ（引数で渡せばエディタは開かない）、それをセッションディレクトリ直下の
    `README.md` に置く。置き場は `<root>/.sessions/scratch-<slug>/`、ブランチは `scratch/<slug>`
    で、slug の推定（haiku）・worktree・タブ・claude 起動は issue 版と同じ経路を通る。
    `gh` は要らない。知っておくこと:
    - **issue 番号に当たる一意な鍵が無いので、slug がそのまま置き場の名前になる。** 同じ slug が
      二度出たら `__hr_unique_slug` が `-2`, `-3` と連番を振る。既存のセッションに合流させると
      別の作業の `README.md` を上書きしてしまう。同じ理由で、issue 版にある「既存タブがあれば
      切り替えるだけ」の早期 return は `--scratch` では通らない（毎回新しい作業として作る）。
    - claude が無い / slug 推定に失敗したときは時刻（`YYYYMMDD-HHMMSS`）で代用する。
      issue 版と違って `issue-<N>` のような代わりの名前が無く、名前が決まらないと置き場も
      決まらないため。
    - **やりたいことの聞き取りは進捗表示を描き始める前に済ませる。** エディタと、カーソルを
      相対移動させるチェックリスト表示は同時に走らせられない。
    - `README.md` はセッションディレクトリ直下、つまり worktree の外に置くので git を汚さない。
    - 初期プロンプトのテンプレートは issue 版とは別で `~/.config/hello-run/prompt-scratch.md`
      （`HELLO_RUN_SCRATCH_PROMPT_FILE`）。差し込みは `{{task}}` / `{{readme}}` / `{{branch}}` /
      `{{repos}}` / `{{session_dir}}`。共用すると、どちらでも意味が通る曖昧な文面に寄る。
  - **The target org/repos are NOT in this repo** — it is PUBLIC. `HELLO_RUN_ROOT` /
    `HELLO_RUN_ISSUE_REPO` / `HELLO_RUN_REPOS` default to empty and the real values live in
    `~/.pzshrc` (untracked; `dot_zshrc` sources it *before* `hello-run.zsh`, so the `${VAR:-}`
    defaults pick them up). `hello-run` errors out with a pointer to `~/.pzshrc` if they are unset,
    and `apply.bats` asserts no org/repo name leaks into the deployed file.
  - **タブを閉じた issue は worktree から再開する。** タブが無くても worktree が 1 つでも
    残っていれば、ブランチ名をそこから読み、gh のタイトル取得と haiku の slug 推定を飛ばす
    （開き直しが遅かった原因はこの 2 つ）。`.issue-url` が別リポジトリの同じ番号の issue を
    指しているとき（置き場は番号だけで決まる）と `--slug` を渡したときは再開しない。`~/.claude/projects/<session dir を英数字以外 - にした名前>/`
    に会話の記録があれば claude を `--continue` で起動し、初期プロンプトは訊かない（`--prompt` なら送る）。
  - **既存タブの探索は全 workspace。** タブはそれを作ったときに居た workspace に残るので、
    別の workspace から `hello-run` を叩くと現在の workspace には無い。`__hr_find_tab` が
    `herdr workspace list` を回して `<ws>\t<tab>` を返し、別 workspace なら
    `herdr workspace focus` を挟んでから `tab focus` する（`tab focus` だけでは移れない）。
    これを現在の workspace 固定に戻すと、既にあるのに同じラベルのタブをもう 1 つ作る。
  - **ラベルが一致するだけでタブを「その issue のもの」と決めない。** `__hr_find_tab` は
    `issue-<N>` ラベルで探したあと、`__hz_tab_has_cwd_under`（herdr-lib）でそのタブのペインが
    `<root>/.sessions/issue-<N>` の下に居ることまで確かめる。issue 番号はリポジトリ間で
    一意ではなく（ピッカーは org 横断で探す）、ラベルは後から付け替えられるので、
    ラベルだけを信じると enter で別の issue のタブへ黙って飛ばされる。ピッカーの `●` も
    `issues.zsh` が同じ条件で付ける（印と挙動がずれると、どちらが嘘か分からなくなる）。
    `HELLO_RUN_ROOT` が無いときは検証しようがないのでラベルだけで判断する。
  - **プラグインの pane には `HERDR_WORKSPACE_ID` が渡ってこない。** herdr が渡すのは
    `HERDR_PLUGIN_CONTEXT_JSON`（`workspace_id` / `tab_id` / `focused_pane_id` /
    `focused_pane_cwd` などが入っている）だけなので、環境変数をそのまま
    `herdr tab create --workspace` に渡すと popup 経由のときだけ
    `workspace_not_found` で落ちる。`__hr_workspace_id` が
    環境変数 → context JSON → `workspace list` の `focused` の順に引き直す。
  - **初期プロンプトの文面はコードに持たない。** `~/.config/hello-run/prompt.md`
    （追跡あり。ソースは `home/dot_config/hello-run/prompt.md`）から読み、
    `{{issue_url}}` / `{{issue_repo}}` / `{{issue_number}}` / `{{issue_title}}` /
    `{{branch}}` / `{{repos}}` / `{{session_dir}}` を差し込む。置き場は
    `HELLO_RUN_PROMPT_FILE` で差し替えられ、ファイルが無ければ組み込みの既定文に落ちる
    （新しいマシンで `chezmoi apply` より先に叩いても動くようにするため）。
    HTML コメントの行は送らないので、テンプレートに人間向けの注意書きを置ける。
    **改行は送信前に空白へ畳む** — claude の入力欄で改行が途中送信として扱われうるため、
    現状の 1 行送信と同じ経路に保っている。複数段落を送りたくなったらここを見直すこと。
    リポジトリ名は `{{repos}}`（実体は `~/.pzshrc` の `HELLO_RUN_REPOS`）で差し込むので、
    **テンプレートに org/repo 名を直接書かない**。`apply.bats` が非混入を検査する。
    ピッカー（プラグイン）からは `p` で `$EDITOR` が開く。`EDITOR` は `options.zsh`
    （`~/.zshrc` 経由）でしか設定されず、プラグインは `zsh -l` で起動されるので届かない —
    `\${EDITOR:-vim}` のまま fzf 側の sh に展開させている。
  - **`wt` never fetches, and its `--base` default is the *local* default branch**, so a naive
    `wt switch --create` branches off whenever the parent repo was last pulled. `__hr_make_worktree`
    therefore runs `git fetch --prune origin` and passes `--base origin/<default>` (detected by
    `__hr_default_branch` via `origin/HEAD` → main/master). Base and branch names differ, so the new
    branch gets no upstream — same as before; push with `-u` or `push.autoSetupRemote`.
- **kb（issue をまたぐナレッジ置き場）** は `install/macos/kb.sh` が作る。remote は GitHub ではなく
  ローカルの bare リポジトリ（`~/git_remote/kb.git`）で、作業用の clone は `~/git_clone/local/kb`
  に 1 つだけ置く。勤務先の org にこの用途のリポジトリを作った前例が無いため。中身は業務知識なので
  このリポジトリには入れず、初回に置く雛形（`install/macos/kb-seed/`）だけを持つ。知っておくこと:
  - **hello-run はセッションディレクトリに `kb` という symlink を張り、`kb/issues/<repo>-<N>/README.md`
    を `kb-readme.md` から作る**（`--scratch` は `scratch-<slug>/`。既にあれば上書きしない）。
    issue ごとに clone や worktree を持たないのは、並行するセッション同士で知見がすぐ見えるように
    するため。kb の worktree を切ると、ローカルの remote には PR ができないので `wrm` が必ず
    削除候補に出す。kb が無ければ hello-run は繋がずに進み、初期プロンプトにも `prompt-kb.md` を足さない。
  - **既存の作業ディレクトリには `init-kb` で後から繋ぐ**（hello-run.zsh が定義する）。hello-run の
    セッション内なら worktree の奥から叩いてもセッションディレクトリに張り、名前は引数の issue →
    `.issue-url` → `scratch-<slug>` の順に決める。セッション外ではカレントに張り、git の作業ツリー
    なら `info/exclude` に足して未追跡に出さない。名前が決まらなければ issue の URL か `--name` を求める。
  - **git を操作するのは autosave（launchd、10 分ごと）だけ。** 複数の claude が同じ clone に
    書くので、各セッションに commit させると index を取り合い、他のセッションの変更が自分の
    コミットに入る。目的はロスト防止なのでコミットは `git add -A` の一括でよい。kb の
    CLAUDE.md でも claude に git を触らせない。autosave は `commit.gpgsign=false` で
    コミットする — launchd からは pinentry を出せず、署名で止まるため。lock や merge・rebase の
    途中なら何もしない。
  - **push 先が同じディスクなのでバックアップにはならない。** 戻せるのは claude が壊した・消した
    ファイルだけ。Time Machine の対象に入れるか、bundle を別の場所に書き出すこと。
  - plist は chezmoi が配り、`kb.sh` が `launchctl bootstrap` する。`kb.sh` が plist より先に
    走ると登録をスキップするので、そのときはもう一度 `bash install/macos/kb.sh` を叩く。
- **herdr は TUI（`herdr`）からデスクトップの app（Herdr.app）へ移行中で、当面は両方で使う。** 自作プラグイン
  （hello-run / git-diff / skill-create）は両方から動く。知っておくこと:
  - **TUI と app の差は `home/dot_config/zsh/herdr-lib.zsh` の `__hz_*` だけが持つ。** タブ作成・分割・
    タブの探索・切り替え・閉じる・claude の起動・プロンプト送信を、TUI では `herdr`、app では
    `herdr-app do`（ウィンドウの操作）と `hc`（herdr-core。ターミナルの操作）に振り分ける。呼び出し側に
    `herdr` を直接書かないこと。どちらで動いているかは `__hz_backend` が環境変数で決める
    （app のターミナルには `HC_TERMINAL_ID`、TUI のペインには `HERDR_ENV`。app の中で TUI を動かすと
    両方入るので TUI を優先。`HERDR_BACKEND` で明示もできる）。dev-server はまだ TUI 専用
  - 用語の対応は workspace = space、タブのラベル = タブの名前。app の `pane.split` には cwd の引数が
    無く割ったペインの cwd を引き継ぐので、argv で `cd` してからシェルに置き換えている。app には
    `agent start` も無いので、ペインのシェルに `hc send` で `claude` を打ち込み、`hc get` の
    `status.state` が `idle` になるのを待ってからプロンプトを送る（信頼確認ダイアログの間は状態を
    報告しないので、起動の判定は前面のプロセス名でも見る）
  - **app からは `~/.config/herdr-app/keys.json` の `terminal.open` でピッカーをタブとして開く**
    （`cmd-alt-i` hello-run / `cmd-alt-d` git-diff / `cmd-alt-s` skill-create）。app には TUI の popup に
    当たるものが無い。`terminal.open` はコマンドが終わってもタブを対話シェルとして残すので、
    最後に `hc kill "$HC_TERMINAL_ID"` で自分を終わらせてタブを閉じる。cwd は押したペインのもの
  - app のプラグインの仕組み（`~/.config/herdr-app/mods/` の JavaScript）には載せ替えていない。
    中身が fzf と `$EDITOR` を使う端末アプリなので、ターミナルで開くほうが TUI と同じ実装を使い回せる
  - テストは app のターミナルから流すと `HC_TERMINAL_ID` を引き継いで実物の app を叩くので、
    `tests/test_helper.bash` が外している。app 向けのテストは `herdr-app` と `hc` をスタブして付け直す
  - **app には外部 mod の [herdr-nvim](https://github.com/ChmaraX/herdr-nvim) を入れている**（`cmd-e` でファイルツリーとタブごとの
    nvim、`cmd-o` でエージェントが触ったファイルのピッカー、`cmd-shift-e` でツリー上の現在ファイル）。mod と
    レイアウト `my-main` の書き換えは作者の installer（`install.sh --app`）が行うので、このリポジトリは追跡しない。
    追跡するのは keys.json の 3 キーと Brewfile の `neovim` だけ。app の Helix は `cmd-shift-e` を譲って `cmd-alt-e` に移した。
    更新は installer を流し直す（`--uninstall` で外せる）
- **nvim の設定（`home/dot_config/nvim/init.lua`）は Herdr.app の herdr-nvim のためだけにある。** エディタの本命は Helix なので
  最小限にとどめている。知っておくこと:
  - **LSP は nvim-lspconfig を Neovim 0.12 組み込みの `vim.pack` で入れる。** 言語サーバーは Helix と同じ Brewfile のもの。
    初回起動時に GitHub から取ってくる。版は `nvim-pack-lock.json` で固定し、上げたら `chezmoi re-add` する
  - **`init.lua` は mise の shims を PATH の先頭に足す。** ruby-lsp は shims にしか無く、shims を PATH に足すのは
    `tools.zsh` の `mise activate zsh`（対話シェル）だけ。Herdr.app はログインシェルの PATH を引き継ぐので、そこから
    起動した nvim は ruby-lsp を見つけられなかった。shims はプロジェクトの `.ruby-version` で版を選ぶので、Ruby の版が
    決まっていないディレクトリ（このリポジトリなど）では ruby-lsp は `No version is set` で落ちる
  - **ruby-lsp は Ruby の版ごとの gem。** worktree の `.ruby-version` が上がると、その版に ruby-lsp が無く
    `is not provided by the active ruby` で落ちる。`~/.default-gems` に書いてあるので、mise で入れる新しい版には自動で入る。
    それより前に入れた版には `mise exec ruby@<版> -- gem install ruby-lsp` で入れる。初回はプロジェクトの gem を
    入れるので、つながるまで数分かかる
  - **`clipboard = unnamedplus`。** 既定ではヤンクが nvim の中のレジスタに留まり、エージェントのペインへ `cmd-v` で貼れない
  - **定義へのジャンプは `gd` と Option+クリック。** Cmd+クリックは端末のマウス報告で Cmd を送れず、Herdr.app がリンクを開く
    操作にも使っている。Ctrl+クリックは macOS が右クリックにする
  - **`termguicolors` は明示的に有効にする。** herdr-nvim は nvim を headless で起動して後から画面をつなぐので、
    端末のフルカラー対応を自動では判定できず、16 色で描いていた。配色は Ghostty と同じ Catppuccin
    （`background` に合わせて Mocha / Latte）。nvim の既定の配色はわざと色数を絞っていて、キーワードなどが地の色になる
  - **Tree-sitter の色付けは、nvim が同梱するパーサー（c・lua・markdown・vim など）に無い言語だけを nvim-treesitter（`main`）で入れる。**
    いまは Ruby だけ。パーサーは初回起動時にビルドするので Brewfile の `tree-sitter-cli` が要る。言語は `ts_langs` にパーサーの名前で足す（`FileType` の pattern は filetype に変換して作る）
  - **Markdown は開いた時点でプレビューにする。** herdr-nvim が最初からプレビューにするのは画像だけで、その判定はバイナリにあり
    設定も無い。mod やバイナリを直しても installer の更新で消えるので、nvim の `BufWinEnter` からペインヘッダの Preview
    ボタンと同じ `herdr-app do herdr-nvim.swap:<tab>:<パス>` を送っている。tab は nvim が受け取る `HERDR_TAB_ID`
    （`<space>:<tab>`）から取る。`HERDR_NVIM_CURRENT_FILE` のファイル名にも tab が入っているが、切り詰められていて swap が受け付けない
  - 設定は nvim の起動時に読まれる。既に動いているタブの nvim には、Files で閉じて開き直しても効かない（画面をしまうだけで
    nvim は止まらない）。タブを閉じるか herdr-nvim を入れ直す
- **`home/dot_config/herdr-app/mods/nvim-open/` は、端末に出たファイルのパスを Cmd+クリックしたとき、そのタブの herdr-nvim の nvim で
  開く自作の mod（Herdr.app の link handler）。** 知っておくこと:
  - 開くのは herdr-nvim が他の mod 向けに用意している `<appHome>/mods/herdr-nvim/bin/herdr-nvim open --tab <tab> <file>:<line>:<col>`。
    herdr-nvim の mod 本体は installer が管理するので、そこには書かずに別の mod にした
  - 画像・PDF・動画など nvim で読めないもの、ディレクトリ、解決できないパス（リモートなど）、herdr-nvim の失敗は `"pass"` を返し、
    今までどおり OS のアプリ（画像は herdr-nvim のプレビュー）に任せる
  - app はこの mod を初めて見たとき、表示中のレイアウトの `link_handlers` に自動で足す。`my-main` は追跡していないが、新しいマシンでも足される
- **`home/dot_config/herdr/plugins/hello-run/`** は自作の herdr プラグイン
  (`kokikono.hello-run`)。`prefix+Shift+H` でどのペインからでも popup が開き、`gh` で取った
  issue を `fzf` で選ぶと `hello-run <url>` が走る。中身は `herdr-plugin.toml`（起動方法の宣言）、
  `pick.zsh`（実装）、`issues.zsh`（issue 一覧を TSV で吐く）、`close-done.zsh`（クローズ済みの
  タブを閉じる）、`lib.zsh`（タブ探索と issue の特定。前 2 つが共有）。知っておくこと:
  - **一覧は org 横断で、自分にアサインされた open issue だけ。** リポジトリ単位の
    `gh issue list` ではなく `gh search issues --owner <org> --assignee @me` を使う。org 名は
    持たず、`~/.pzshrc` の `HELLO_RUN_ISSUE_REPO`（`<org>/<repo>`）の所有者部分から取る
    （`HELLO_RUN_ISSUE_ORG` で上書き可）。issue 番号はリポジトリ間で一意でないので、
    `hello-run` には番号ではなく **URL** を渡す。TSV の 1 列目が URL で、fzf には
    `--with-nth=2,3,4` で見せていない。
  - **ただしタブが残っている issue は、一覧から外れていても末尾に足す**（クローズ済みなら
    タイトルに `[closed]`）。足さないと、issue を閉じた途端にそのタブへ戻る道が消える。
    1 件ずつ `gh` を叩くので結果を `tab-issues-<org>.tsv` にキャッシュし、`r` で取り直す。
  - **`gh` の結果だけをキャッシュする。** 実測で `gh search issues` が 1.1〜1.5 秒、
    タブの走査は 0.03 秒なので、遅いのは `gh` だけ。キャッシュ命中で 1.55 秒 → 0.04 秒。
    置き場は `HERDR_PLUGIN_STATE_DIR`（herdr の外では `~/.cache/hello-run`）、TTL は
    `HELLO_RUN_CACHE_TTL` で既定 600 秒。`issues.zsh --refresh` が fzf の `r`、
    `--warm` はプラグインの `[[startup]]` から呼ばれて初回を温める。`gh` が落ちても
    キャッシュがあればそれを見せる。**印はキャッシュに焼かない** — worktree やタブの
    有無は刻々変わるので、毎回その場で付け直す。
  - **一覧の先頭に作業環境の有無を出す**（`●` タブまである / `○` worktree だけ / `・` なし）。
    判定は hello-run が見るのと同じ `<root>/.sessions/issue-<N>` と `issue-<N>` ラベルのタブ。
    **タブは全 workspace を走査する** — hello-run 側と揃えないと印と挙動がずれる。桁揃えは
    fzf がやってくれないので `issues.zsh` が 1 列に組み立て、fzf には `--with-nth=2` で渡す。
  - **fzf は `--disabled` で絞り込みを切ってある。** 候補が十数件で検索が要らないのと、
    切ると ctrl 無しの素のキー（`r` = 再取得、`p` = 初期プロンプトの編集）をバインド
    できるため（`ctrl-r` は端末側の履歴検索と当たる）。打った文字が入力欄に残るのを
    `change:clear-query` で消している。
  - **`gh` のクエリを `pick.zsh` に inline せず `issues.zsh` に分けてあるのは、fzf の `--bind` が
    コンマでバインドを区切るから。** jq のフィルタを `reload(...)` に直接埋めると中のコンマが
    区切りとして食われ、fzf が起動時に `bind action not specified` で rc=2 即死する。popup が
    一瞬開いて閉じる症状になり、`pick.zsh` 側は「選択なし」として 0 で終わるので気づきにくい。
    `tests/herdr/hello-run-plugin.bats` が `reload()` の中のコンマを見張っている。
  - **placement は `popup`**。overlay / split は普通のペインなので閉じるときに元のペインへ
    フォーカスを戻し、`hello-run` が最後に行う `herdr tab focus` と競合する。popup はペインでは
    なくセッション単位のモーダルなのでこれが起きない。
  - **起動は `["zsh", "-l", "pick.zsh"]`**。herdr はシェルを介さず argv を exec するので、
    `~/.zprofile`（brew shellenv）を読ませて `gh`/`fzf`/`wt` を PATH に乗せるために `-l` が要る。
    `-l` は `~/.zshrc` を読まないので、`pick.zsh` は `~/.pzshrc`（`HELLO_RUN_*`）と
    `~/.config/zsh/hello-run.zsh`（関数本体）を自分で source する。
  - **キーバインドは `type = "shell"`**。`keys.command` には `plugin_action` 型しか無く
    plugin pane を直に開く型が無いので `herdr plugin pane open --plugin ... --entrypoint pick`
    を叩く。`[keys.command]` 自体にも `type = "popup"` があるのでプラグインを介さずキーだけで
    同じことはできるが、ログ (`herdr plugin log`) と config ディレクトリが付くプラグイン側を採った。
  - 登録は `install/macos/herdr.sh` が `herdr plugin link ~/.config/herdr/plugins/<name>` で行う
    （`install` ではなく `link` — 本体はこのリポジトリが持つので herdr 側にチェックアウトを
    作らせない）。プラグインを足したらこのスクリプトの `HERDR_PLUGINS` にも足すこと。
    外部プラグイン（いまは `persiyanov/herdr-reviewr`。`prefix+Shift+R` で差分レビューペインを
    開閉）は本体を vendoring せず、同じスクリプトの `HERDR_GITHUB_PLUGINS` から
    `herdr plugin install -y` で入れる（`chezmoi apply` 経由では応答できないので確認は `-y` で飛ばす）。
    `config.toml` の `plugin_action` が外部プラグインを呼んでいるのに一覧に無いと、新マシンで
    キーが空振りするので `tests/install/macos/herdr.bats` が対応を見張っている。
    `config.toml` を変えたら `herdr server reload-config`。
  - **`x` でクローズ済み issue のタブを閉じる**（`close-done.zsh`）。対象はタブ側から探す
    （`●` と同じ条件: `issue-<N>` ラベル + ペインがセッションディレクトリ配下、全 workspace。
    `lib.zsh` の `__hrp_session_tabs`）。閉じるのはタブだけで worktree は `wrm` に任せる。
    どのリポジトリの issue かは、`hello-run` がセッションディレクトリに残す `.issue-url` で知る。
    それが無い古いセッションは、自分にアサインされた issue を org 横断で番号検索し、
    ちょうど 1 件当たったときだけそれとみなす（`__hrp_issue_of`。一覧の `[closed]` 行も同じ）。
    `HELLO_RUN_ISSUE_REPO` で代用しないのは、ピッカーが org 横断なので issue が別リポジトリに
    あることが多いため。CLOSED と確かめられないものは閉じない。
  - 対象 org/repo は `hello-run` 同様 `~/.pzshrc` 任せで、`apply.bats` が非混入を検査する。
- **`home/dot_config/herdr/plugins/git-diff/`** は自作の herdr プラグイン
  (`kokikono.git-diff`)。`prefix+Shift+D` でどのペインからでも popup が開き、PR を作る直前の
  差分を GitHub の Files changed のように見る（左が変更ファイルの fzf 一覧、右が `delta` の
  side-by-side）。中身は `herdr-plugin.toml`、`pick.zsh`（fzf）、`files.zsh`（一覧を TSV で
  吐く）、`show.zsh`（1 ファイル分を delta で描く）、`lib.zsh`（共有部分）。知っておくこと:
  - **見せるのは merge-base(origin/<default>, HEAD) からワーキングツリーまで** —
    「PR に載る差分 + 未コミット + 未追跡」。PR を作る直前の確認が用途なのでコミット済みに
    絞らず、未コミットを含むものに `●`、コミット済みのみに `○` を付けて区別する。
  - **popup は元のペインの cwd を引き継がない。** 対象リポジトリは
    `HERDR_PLUGIN_CONTEXT_JSON` の `focused_pane_cwd`（herdr がプラグインの pane に渡す）から
    取り、無ければ `herdr pane list` の `focused` なペインの cwd、それも駄目なら `$PWD`
    （popup 自体は pane list に出ず、popup が開いている間も `focused` は元のペインを指す）。
    git リポジトリでない候補は読み飛ばす。解決した結果は
    `pick.zsh` が `GIT_DIFF_REPO` に入れて子プロセスへ渡す。一覧と preview は別プロセスなので、
    ここで固定しないと preview が別のリポジトリを見にいく。
  - **`-z` の出力をそのまま awk に渡さない。** macOS の awk は `RS="\0"` を扱えず最初の
    レコードしか読まないので、一覧が 1 件に化ける。`files.zsh` は間に `tr '\0' '\n'` を挟む。
  - **`path` という変数名を使わない。** zsh の `$path` は `PATH` と連動する特殊変数で、
    ローカル変数に使うと以降の `tr` / `wc` が command not found になる。`fpath` / `cdpath` /
    `manpath` などの連動する配列も同じで、`tests/lint/conventions.bats` が `home/` の zsh を見張っている。
  - **rename は旧パスも `show.zsh` に渡す**（一覧の 3 列目）。片方だけだと git が rename と
    判定せず、中身が変わっていないファイルが「全行追加」に見える。
  - `fzf` の絞り込みは切らない（hello-run と違い候補が数十件になる）。`ctrl-r` で取り直し、
    `enter` で全画面（delta のページャ）。登録と `config.toml` の扱いは hello-run と同じ。
- **`home/dot_config/herdr/plugins/skill-create/`** は自作の herdr プラグイン
  (`kokikono.skill-create`)。`prefix+Shift+S` の popup で作りたいスキルを `$EDITOR` に書くと、
  dotfiles に `skills/<slug>` の worktree を切り、新しいタブで claude を起動して `prompt.md` を送る。
  claude は skill-creator でスキルを作り、PR → CI 待ち → マージ → chezmoi のソースを pull →
  `chezmoi apply ~/.claude/skills/<name>` まで進める。知っておくこと:
  - **プラグインがやるのは claude を起動するところまで。** スキル名も PR 本文も中身が決まるまで
    決まらないので、PR 以降はプロンプトで指示する。文面は `prompt.md`（プラグインと同じ場所。
    `SKILL_CREATE_PROMPT_FILE` で差し替え可）にあり、書式は hello-run のテンプレートと同じ。
  - **apply はスキルのディレクトリに絞る。** 素の `chezmoi apply` はアプリが書き換えた
    `settings.json` などを追跡側の内容で潰す。pull もソースのチェックアウトが既定ブランチで
    クリーンなときだけ（`chezmoi source-path` から辿るので、`~/.local/share/chezmoi` の symlink 先）。
  - slug 推定・テンプレート処理・claude 起動は `hello-run.zsh` の `__hr_*` を source して使う。
    worktree の置き場は wt の既定（兄弟の `dotfiles.skills-<slug>`）に任せ、パスは
    `git worktree list` から引く。既存のブランチ名とぶつかったら `-2`, `-3` を振る。
- **`dot_zshrc` is a thin loader.** It bootstraps oh-my-zsh, then sources `~/.config/zsh/{options,aliases,tools}.zsh`
  (in that order — `options.zsh` runs `compinit` before `tools.zsh`'s `compdef`), then `~/.pzshrc`, then
  `git-worktree.zsh`, then `hello-run.zsh`. `options.zsh`=shell opts/history/keybinds, `aliases.zsh`=aliases,
  `tools.zsh`=env/PATH + mise + wtp + gcloud. **The Rancher Desktop managed block and the `~/.pzshrc`
  source stay inline in `dot_zshrc`** (Rancher rewrites its block in `~/.zshrc` directly — keep it there
  to avoid re-injection/drift). Add new shell config to the matching module, not to `dot_zshrc`.
- The zshrc assumes `robbyrussell` oh-my-zsh theme, **`mise`** (single `eval "$(mise activate zsh)"`),
  bun, Rancher Desktop, and gcloud. It sources `~/.pzshrc` for machine-private secrets.
- **gcloud** is the Homebrew cask `gcloud-cli` (in `Brewfile`). `tools.zsh` sources
  `/opt/homebrew/share/google-cloud-sdk/{path,completion}.zsh.inc`. Update it with `gcloud components
  update` (the cask supports the native component manager). Auth/config lives in `~/.config/gcloud`
  independent of the SDK. (Old manual install under `~/googlecloud/google-cloud-sdk` is superseded.)
- **Version managers are consolidated to `mise`.** Pinned tools live in `home/dot_config/mise/config.toml`
  → `~/.config/mise/config.toml` (`node`/`python`/`java`); go uses Homebrew, ruby uses macOS system.
  `ES_JAVA_HOME` is derived from mise's `$JAVA_HOME`. The old `anyenv`/`nodenv`/`goenv`/`pyenv`/`rbenv`/`jenv`
  init lines and dead Intel-Homebrew (`/usr/local/opt/...`) / Volta paths were removed; those managers
  remain installed on disk (Brewfile) but are no longer initialized, so the switch is reversible.
- **`home/dot_claude/skills/my-voice/`** teaches Claude to write in the
  author's voice, with one reference per medium: `slack-voice.md` (です/ます + 「！」+ 文末絵文字),
  `formal-voice.md` (Notion 社内文書、常体・数字と表・「今回は着手しないもの」),
  `pr-voice.md` (PR 本文、レビュワー確認ポイントを重い順に). The references are **distilled from real
  Slack / Notion / GitHub content, and this repo is PUBLIC** — every proper noun, URL and concrete
  number must be anonymized to `○○` / `△△` / `（リンク）` before it lands here. Edits don't reach
  `~/.claude/skills/my-voice/` until `chezmoi apply`. `tests/files/apply.bats` guards both the
  deployment and the anonymization.
- **`home/dot_claude/skills/learning-code/`** は AI が書いた PR を「自分で説明できる」状態にするための
  出題・記録スキル (`/learning-code`)。理解度を プロフェッショナル / シニア / ジュニア / ビギナー の
  4 段階で測り、`~/.learning/skills.json` に蓄積する。モードは引数で切り替わる（引数なし=ダッシュボード、
  PR 番号=差分から出題、`review`=復習、`COB`=その日の振り返りと手を動かす演習、領域名=4択5問の初期判定）。
  出題後の解説は `~/.learning/input_logs/YYYY_MM_DD_<summary>.md` に 1 セッション 1 ファイルで残し、
  `COB` がそれと `skills-db.sh tested` の出力を材料に振り返る。**データ本体はリポジトリに入れない** —
  追跡するのは空の雛形 `references/skills.template.json` だけで、`scripts/skills-db.sh init` が
  そこから `~/.learning/skills.json` を作る。JSON の読み書きは必ずこのスクリプト経由にすること
  （昇格は同一 topic で 2 回連続の上位判定が要る、降格は 1 回で 1 段階、という規則がここにしかない）。
  `jq` 必須（Brewfile 済み）。データ置き場は `LEARNING_HOME` で差し替えられ、テストはそれを使う
  (`tests/claude/skills-db.bats`)。出題内容は著者の前提（基本情報技術者 / Web 10 年 /
  react・typescript・laravel・mysql は既知）を踏まえて未知の領域だけに絞る設計で、その前提は
  `references/levels.md` に書いてある。
- **`home/dot_claude/skills/ubiquitous-language/`** は会話に出てきた社内用語を自分用の
  「ユビキタス言語帳」として Notion に蓄積するスキル。**ユーザーの確認を取らずに書き込む**方針
  なので、記録する / しないの線引き (`references/judgment.md`) がこのスキルの本体で、DB の
  プロパティと本文テンプレは `references/schema.md` にある。書き込みは Notion MCP 経由のみで
  `scripts/` は持たない。**追記先の Notion DB ID は追跡しない** — `~/.claude/ubiquitous-language.local.json`
  （非追跡）に `database_url` / `data_source_url` / `template_url` / `glossary_search_hints` / `dry_run` を置き、
  スキルは起動時にそれを読む。追記先はイシュー検討メモと同居する個人メモ DB で、用語の行は
  `種別 = ユビキタス言語` で見分ける（用語の中身は列ではなく本文の「概要」節に書く）。
  設定が無ければ `setup` モードで追記先の DB とテンプレートを設定するところから始まる。`dry_run: true` のあいだは Notion に
  書かず内容を表示するだけなので、発火の調整中はこれを使う。このリポジトリは PUBLIC なので、
  **スキル本文にも references にも社名・プロダクト名・実際の用語を書かない**（例は `○○` / `△△`）。
  `apply.bats` が配備と、32 桁 hex の Notion ID / Notion URL / 社名の非混入を検証する。
- **`home/dot_claude/skills/hello-search/`** は、指示されたテーマを Slack・Notion・GitHub
  （`gh search` を org 横断で）・kb にまとめて投げ、読んだ中身を出典リンクと日付付きで 1 つに
  まとめるスキル。必要なら ubiquitous-language と同じ個人メモ DB に `種別 = イシュー検討メモ` の
  行として登録する。登録するのは、頼まれたとき（`--save`）と、issue を起点にした調査で結論が
  出たとき。それ以外は登録を 1 行で提案するだけにする。同じ issue の行があれば新しく作らず
  `## 追記（日付）` を足す。検索のコツは `references/sources.md`、登録するページの形は
  `references/notion-memo.md`。**登録先の DB と org 名は追跡しない** —
  `~/.claude/hello-search.local.json`（非追跡）に `database_url` / `data_source_url` /
  `template_url` / `github_owner` / `slack_channel_hints` / `kb_path` / `dry_run` を置く。
  無ければ `setup` モードで作る（org は `~/.pzshrc` の `HELLO_RUN_ISSUE_REPO` から取れる）。
  Slack・GitHub への書き込みはしない。`apply.bats` が配備と、Notion ID / URL・社名の非混入を見る。
- **`home/dot_claude/skills/hello-manual-test/`** は、勤務先の issue について手で行う動作確認の
  手順を組むスキル。環境（PR が無ければローカル、open ならローカルか QA、マージ済みなら staging）を
  決め、issue と差分から画面を触らないと分からないケースだけを選び（単体テストで足りるものは外す。
  無ければ根拠を添えて「無い」と返す）、dev-server と Docker で環境を用意し、チェックリストと
  ケースごとの所感欄つきのページを Notion に起票する。引数のうち URL 以外は動作確認への追加要望として
  扱う。知っておくこと:
  - **staging・QA・本番は同じ DB を使っている**ので、ローカル以外では触ってよい店舗だけで
    確認し、データは作らず作る手順と後片付けの手順を対で提示する。本番でデータを作る手順は書かない
  - **ユーザーは作業を並行していて中断する前提。** 同じ issue のページが既にあれば新しく作らず、
    未チェックの項目から再開する。再開に要る worktree・ポート・テストデータはページの「環境」節に残す
  - **起票先は hello-search / ubiquitous-language と同じ個人メモ DB で、行は `種別 = 動作確認`。**
    同じ issue のイシュー検討メモも `Github Issue` を持つので、再開判定を URL だけで引くと
    それを動作確認のページと取り違える。`apply.bats` が `種別` での絞り込みを見張っている
  - **触ってよい店舗名・環境の URL・起票先は追跡しない** — `~/.claude/hello-manual-test.local.json`
    （非追跡）に `notion_parent_url` / `notion_data_source_url` / `test_stores` / `environments` /
    `github_owner` / `dry_run` を置く。無ければ `setup` モードで作る。`apply.bats` が配備と非混入を見る。
- **`home/dot_claude/skills/hello-issue/`** は、Slack のスレッドや Notion などの材料から勤務先の
  GitHub issue を起票するスキル。本文は要求と要件（と背景・スコープ外・未確定事項・参考リンク）だけに絞り、
  実装方法は書かない — 起票時点ではコードを読んでおらず、書いた方針が着手時の判断を縛るため。
  起票は他人に見える操作なので、下書きを見せて承認を得てから作り、自分にアサインして GitHub Project に
  紐づける。**起票先のリポジトリと Project は追跡しない** —
  `~/.claude/hello-issue.local.json`（非追跡）に `repo` / `project_owner` / `project_number` /
  `labels` / `dry_run` を置き、無ければ `setup` モードで作る。`apply.bats` が配備と、
  org・Project 名の非混入を見る。
- **`home/dot_claude/skills/takt-order/`** は issue を読んで [takt](https://github.com/nrslib/takt)
  に流すワークフロー（WF）を選ぶか組み、発注書・タスク文・YAML を kb に残して実行コマンドを渡すスキル
  (`/takt-order`)。**takt は実行しない**（コマンドを渡すだけ）。`retro` で `.takt/runs/` の結果を読み、
  WF の選び方の経験則（`playbook.md`）と再利用できる knowledge を kb に貯める。知っておくこと:
  - **WF・facet・発注の記録は kb の `takt/` にしか置かない**（`./kb` → `$HELLO_RUN_KB` →
    `~/git_clone/local/kb`。`scripts/kb.sh` が決めて雛形から作る）。中身は業務 repo の知見なので
    この PUBLIC なリポジトリには入れない。`~/.takt/` も触らない — hello-run のセッションから
    `takt --pipeline --skip-git -w <kb のパス>` で流すので、名前で解決させる必要が無い。
  - **kb の knowledge を builtin の WF に差し込むときは絶対パス。** builtin の WF はコア
    （`development-core` / `mini-core`）を `workflow_call` で呼んで facet 一覧を引数で渡しているだけで、
    その引数は呼び出し側のセクションマップの名前・相対パス・`~` を解決しない（v0.71 で確認）。
    引数は既定値を置き換えるので、builtin の一覧を写してから足す。手順は `references/authoring.md`。
  - `takt` は mise の shim なので、node が決まらないディレクトリでは落ちる。`scripts/takt.sh` が
    takt の入った node を探して `mise exec` で呼び直す。`--root` で builtins の場所を出す。
  - `tests/claude/takt-order.bats` が kb.sh / takt.sh を、`apply.bats` が scripts/ 全部の配備と org/repo 名の非混入を見る。
- **`home/dot_claude/skills/mutation-check/`** は、差分にわざと小さなバグ（変異）を 1 つずつ入れてテストを流し、
  テストがそのバグに気づけるかを確かめるスキル (`/mutation-check`)。カバレッジが 100% でも、結果を
  確かめていない行のバグは通る。生き残った変異を「テストの穴」と「結果が変わらない書き換え」に分けるのが
  目的で、生き残りを 0 にはしない。知っておくこと:
  - **変異は 2 通りで作る。** `scripts/gen_mutations.py` が、差分で変えた行の演算子・条件式・真偽・数値・
    よく使うメソッド・文を機械的に書き換える（選ぶ人の思い込みを入れないため。mutant gem は非公開の
    コードでは有料で、Gemfile に足す合意も要るので使わない）。機械は仕様を知らないので、仕様に踏み込んだ
    変異は subagent が足す。**定義を subagent に作らせ、テストのコードを
    読ませない**のは、実装とテストを書いたセッションが、自分のテストで拾える変異ばかりを思いつくため
  - **定義と結果は kb の `mutations/<repo>-<PR番号>/` にしか置かない**（`scripts/kb.sh` が場所を決める。
    探す順は takt-order と同じ）。業務のコードの断片なのでこの PUBLIC なリポジトリには入れない
  - **Ruby は構文木から作る**（`scripts/gen_mutations_ruby.rb`。Prism は Ruby 3.3 以上に同梱で、追加の
    インストールが要らない）。変異はノードのバイト位置（`offset`）で場所を持ち、書き換えた結果が構文エラーに
    なるものは出さない。JS / TS はまだ行の文字列に正規表現を当てるだけで、総称型や JSX と区別するため
    `<` `>` は前後に空白のあるものしか拾わない。Prism を読める `ruby` が無い環境では Ruby も正規表現に落ちる
    （テストの構文木版はそのとき skip する）
  - `scripts/run_mutations.py` は、テストが実行されずに落ちた変異（構文が壊れた、読み込みで落ちた）を
    `broken` として検出と分ける。試作ではこれを検出に数えていて、テストが実際より強く見えた。見分けは
    集計の行の有無で行うので、変異を入れる前の出力に集計の行が無ければ止まる（`runner` の指定違いに気づくため）
  - 書き換えたファイルは `finally` で毎回、バイト単位で元に戻す（改行コードも変えない）。SIGTERM・SIGHUP・SIGQUIT も
    例外に変えて同じ経路を通す。上限を超えたテストはプロセスグループごと止めるが、コンテナの中で動くテストまでは
    止められない。上限は定義に無ければ、変異を入れない 1 回にかかった時間の 3 倍（最低 30 秒）
  - **結果は `~/.cache/mutation-check/cache.sqlite3` にキャッシュし、同じ変異は流さない。** 変異 1 件に
    テスト 1 回（Rails で 10 秒強）かかり、169 件の PR で 28 分かかったため。鍵は「変異を入れた後のソース」と
    「その変異に流すテストのファイル」の中身で、label や位置は見ない。同じテストを共有している他の変異対象の
    ファイルの中身も鍵に入れる（同じ PR で直した呼び出し先の変更を拾うため）。直した commit からの差分だけを
    流す案は、テスト側を変えた影響を拾えないので採らなかった。テストに行を足しただけなら `killed` は使い回す
    （落ちていたテストは落ちたままなので）。キャッシュが効くのは定義に `tests`（変異するファイルごとの
    テストのファイル）があるときだけ。`command` に埋めたテストは見分けられず、全変異に同じテストを流すと
    どれか 1 つを直しただけで全件が外れる。定義に出てこないファイル（PR で変えていない呼び出し先、factory）の
    変更には気づかないので `--no-cache` がある。kb に置かないのは、消えても流し直せば戻り、autosave の履歴を太らせるだけだから
  - **同時に流すテストの数は、全 worktree の実行を合わせて `MUTATION_CHECK_SLOTS`（既定 4）まで。** 並行する
    セッションが 10 個ほど同時に流すと、テストのたびに立つ Rails のコンテナと vitest の worker でメモリが尽き、
    マシン全体が遅くなったため。枠は `~/.cache/mutation-check/slots/` のロックファイルを flock で取る（kill -9 でも
    カーネルが外すので漏れない）。枠を探す前に `gate` を取るのは、枠を手放した実行がすぐ取り直して、待っている
    実行に回らないのを防ぐため。置き場はキャッシュ（`MUTATION_CHECK_CACHE`）と分けてある（差し替えた実行も
    同じ枠を数えるように）。枠は流すコマンドの数しか数えないので、Vitest の worker は `VITEST_MAX_WORKERS=2` で
    絞る（定義の command がラッパーでも届くよう環境変数で渡す）。DB 系のコンテナはすでに BE リポジトリの `bin/wt-run` が全 worktree で共有して
    いるので、減らせるのはテストを流すプロセスの数だけだった
  - 初回は PR を Ready にする前に流す。2 回目からはキャッシュがあるので、直すたびに流してよい。pr-followup が
    AI レビューを始める前と、指摘を直した周の push の前に呼ぶ（下の pr-followup の項）
  - **`tests` のある定義では、`run_mutations.py` は `--survivors-of` を無視して全部の変異を対象にする。** キャッシュを
    入れた後の最初の実行で、テストを足した後の流し直しにこれが使われ、キャッシュから返った変異が 0 件だった。
    絞ると、足したテストが既存の行を書き換えたときに検出できていた変異を確かめ直せない。手順書の文言で頼まず
    スクリプトで無視するのは、文言は読み違えられ、読み違えても正常に終わって気づけないため。代わりに、既存の
    テストの行を書き換えた回は、そのテストで確かめている変異が全部流れ直す（手順書は example を足す形を勧める）
  - **報告と `report.md` の言葉と書式は `references/definition.md` の「report.md」だけに書く**（SKILL.md と pr-followup は
    参照するだけ）。「検出に変わった」のようなスクリプトの言葉では、PR も mutation-check も知らない人に何が起きたかが
    伝わらなかったので、5W1H の表を先に置き、見逃したバグを 1 件ずつ対応した・しなかった・できなかったに分ける
  - `tests/claude/mutation-check.bats` が 4 つのスクリプトを、`apply.bats` が配備と、定義の JSON・org/repo 名の非混入を見る。
- **`home/dot_claude/skills/writing-retro/`** は、1 日の終わりに全セッションの記録
  （`~/.claude/projects/*/*.jsonl`）を読み返し、AI が書いた文章への指摘を一般化して
  `~/.claude/rules/writing.md`（**非追跡**）に書き足すスキル。
  `~/.claude/rules/` は Claude Code が全セッションで自動で読むので、AGENTS.md から `@` で
  読み込まなくても翌日から効く。知っておくこと:
  - **機械的に決められることは `scripts/retro.sh`、Claude は候補の判定と一般化だけ。** 毎日の
    トークンを抑えるため、候補は `references/lexicon.txt` の語に当たる 600 字以下の発言に絞る
    （実データで 1 週間 570 件 → 52 件。既知の指摘は全部残った）。「直前に AI が文章を書いた」
    だけで残すと、ほとんどが作業指示なので条件には使わず、媒体（`pr` / `notion` / `slack` / `md` …）の
    ラベルとして添えるだけにしている。直前の発話の末尾も候補に添えるので、Claude が全文を
    引きに行く回数も減る。語に当たらない指摘は漏れるので、ときどき `extract --all` で点検して
    lexicon に語を足す。subagent・hook やスキルの注入・ツール結果・`claude -p`
    （`entrypoint: sdk-cli`）・コンパクションの要約（`isCompactSummary`）は除く。記録は全体で
    1GB を超えるので、更新時刻で先にファイルを絞る。
  - **`rules/writing.md` は全セッションで読み込まれるので、ルールの件数に上限（40）を置く。**
    `retro.sh budget` が数え、超えたら足す前にまとめる。
  - **既にルールがあるのに指摘されたら、ルールが効いていないとみなして書き直す。** 回数は
    `~/.claude/writing-retro/log.jsonl` から `retro.sh stats` で数える。
  - **毎日 19 時に launchd（`com.kokikono.writing-retro`）が `scripts/auto.sh` を呼び、承認なしで
    書き込む。** 候補の抜き出しは `auto.sh` が先に行い、0 件なら claude を起動しない。候補があれば
    `claude -p "/writing-retro auto" --model sonnet` を、`retro.sh`・Read・ルールファイルへの Edit
    だけを許して実行する（記録の JSON を標準入力で渡すのは、ファイルを書く権限を渡さないため）。
    迷うルールは書かずに見送り、既存のルールを消したりまとめたりもしない。何を書いたかは
    ルールファイルの差分で数えて macOS の通知に出し、claude の出力は `last-run.md`、実行ログは
    `~/Library/Logs/writing-retro.log` に残す。登録は `install/macos/writing-retro.sh`（kb.sh と同じく、
    plist より先に走ったら登録をスキップするので、もう一度叩く）。
  - **cursor（`state.json`）は `commit` でしか進めない**。判定が途中で落ちても、次回は同じ範囲を
    読み直すだけになる。
  - **`rules/writing.md` は追跡しない。** 業務のセッションでの指摘から作るので、追跡すると
    例を `○○` に伏せることになり、ルールがぼやけて効きにくくなる。毎回の `chezmoi re-add` と
    コミットも要らなくなる。このリポジトリが持つのは雛形（`references/rules.template.md`）だけで、
    無ければ `retro.sh init` が作る。`apply.bats` が、chezmoi がルールファイルを配らないことと、
    スキル側の非混入を見る。作業データ（`~/.claude/writing-retro/`）も追跡しない。
- **`home/dot_claude/skills/review-insights/`** は PR のレビューコメント（他人の PR も含む）を
  毎朝取り込み、agent ファイルに未記載の指摘を backlog に積み、昇格候補を個人ルール
  `~/.claude/rules/review-insights.md` に**自動で**書き足すスキル。`/code-review` を含む全セッションが
  このファイルを読むので、他人と自分の失敗が次のレビューの観点になる。launchd
  （`com.kokikono.review-insights`、毎朝 9:03）が `scripts/daily.sh` を呼ぶ。知っておくこと:
  - **LLM を呼ぶのは takt の WF だけ。** 毎朝は `review-classify`（triage → classify）と
    `review-promote`、手動の `check.sh` は `review-check`（select → review）。モデルは WF に書けない（takt のスキーマが step の `model:` を拒否する）ので、
    `takt/runtime.yaml` の `provider.targets.steps` で `<WF 名>/<step 名>` ごとに振り分ける。
    既定（triage・select と、takt が rule 判定に使う内部エージェント）は haiku、classify・promote・review だけ sonnet。
    `daily.sh` は `~/.cache/review-insights/` を takt の作業ディレクトリにし、そこの
    `.takt/runtime.yaml` をスキル側の版へ symlink する。WF や step を改名したら runtime.yaml も直すこと
    （直さないと黙って haiku に落ちる。`tests/claude/review-insights.bats` が対応を見張っている）
  - **takt の step は作業ディレクトリの外を読めず、`~/.claude` の下には書けない**（claude-headless で確認。
    `~/.claude` は Claude Code が設定ディレクトリとして保護している）。そのため backlog の本体は
    `~/.claude/review-insights/` に置いたまま、LLM に渡す入力（pending・backlog の要約・agent ファイル・
    今の個人ルール）を `daily.sh` が `~/.cache/review-insights/<repo>/` に写し、出力もそこに書かせて読み戻す。
    業務リポジトリの agent ファイルは `git show origin/<既定ブランチ>:…` で写す。working tree は触らない
  - 取得・検証・backlog の更新・cursor の確定はスクリプト側。分類結果が pending の全件を
    ちょうど 1 回ずつ網羅していなければ backlog に反映せず、cursor も進めずに翌日に回す
    （反映してから取り直すと count が水増しされる）。`pr_author` も LLM に写させず pending から埋める
  - 昇格候補は `count >= promote_min`（既定 3）と、**`self_login` の PR に付いた指摘（1 件でよい）**。
    自分の失敗は 2 回目を待たずに防ぎたいので閾値を分けている
  - **個人ルールは適用範囲ごとのファイルに分ける**（`~/.claude/rules/review-insights/auto-<repo>-*.md`）。
    1 ファイルに足していくと全セッションの常時読み込みが毎日太るため。Claude Code の rules は frontmatter の
    `paths:` があると該当ファイルを Read / Write / Edit したときだけ読み込まれ、ユーザーレベルでも効く
    （glob はセッションの作業ディレクトリ基準）。`paths` は LLM に決めさせず、`paths.py` が分類先の
    ルールファイルの `paths:` を写して先頭に `**/` を付ける（hello-run のセッションは worktree が 1 段深いので）。
    ルート向けの横断ルールだけは `auto-<repo>-common.md` に `always_max` 件まで常時読ませ、残りは
    `check.sh` の select（haiku）が差分を見て選ぶ。`auto-` 以外のファイルには触らない。毎回 backlog から
    作り直すので、外すときは `stack.sh promote <repo> <id> rejected`（個人ルールのファイルも作り直す）。
    日ごとの差分はログの末尾、変更前の写しは `~/.claude/review-insights/history/` に残る
  - **毎朝の結果は Slack に投稿する**（config.json の `slack_report_channel`。無ければ投稿しない）。
    launchd からは Slack の token を持たないので、claude.ai の Slack 連携を `claude -p` 経由で使う。
    件数を LLM に要約させると数字が変わりうるので、各段の結果を `$WORK/report.jsonl` に溜めて `format_report` が
    jq で組み立て、claude には投稿だけをさせる。ログの文面を読み直さないので、ログの言い回しを変えても報告は壊れない
  - PR の作者が自分の PR に付けた、スレッドへの返信でないコメント（レビュー用の解説や対応報告）は、
    `fetch-comments.sh` の `noise` で LLM に渡す前に落とす。triage でも noise になるが、量が多く `batch_limit` の枠を
    4 割ほど食っていた。書式ではなく作者で見るのは、解説や報告の書き方が人やツールごとに変わるため
  - **lint・型・CI・API・テストで防げるルールには、promote が `mechanize`（`kind` / `how`）を付ける。**
    文章のルールは繰り返し破られる（writing-retro の「日本語で」が文章では止まらず Stop hook にした）ので、
    防げるものはチェックに置き換えていく。チェックが入るまでは文章のルールとしても載せ、入ったら
    `stack.sh promote <repo> <id> mechanized` で個人ルールから外す（二重管理をやめる）。候補は backlog.md と Slack の報告に出る
  - `paths:` 付きのルールは、ファイル本体を開かずに `gh pr diff` だけを読むレビューでは読み込まれない。
    そのため `check.sh` は glob の照合を自前（`paths.py match`）で行い、セッションの読み込みに頼らない
  - **対象リポジトリの一覧と backlog は追跡しない**（`~/.claude/review-insights/config.json` など）。
    勤務先の org・リポジトリ名と、レビューの中身そのものだから。`apply.bats` が配備と非混入を見る
- **`home/dot_claude/skills/report-my-channel/`** は、頼まれた報告を作り、詳細を個人メモ DB に
  `種別 = AIレポート` のページとして書き、自分用の Slack チャンネルには概要と
  Notion へのリンクだけを投稿するスキル。Slack は「今読むか後でいいか」を決める場所なので、
  優先度（🔴🟡🟢）を 1 行目に置き、詳細は貼らない。形は `references/{notion,slack}.md`。知っておくこと:
  - **定期実行はスキルを起動したセッションに頼らない。** セッションは閉じられる前提なので `/loop` や
    CronCreate は使わず、依頼・設定値・手順の在りかをすべてルーティンのプロンプトに持たせる
  - **クラウドのルーティン（schedule スキル）を優先する。** プロンプトはこの public リポジトリの SKILL.md を
    読ませ、追跡できない ID 類だけを直接書く。Mac のファイルや claude.ai に無い MCP が要る報告だけ
    `scripts/local-routine.sh` で launchd に登録する（定義は `~/.claude/report-my-channel/routines/<slug>.md`、
    非追跡）。手順は `references/routine.md`。
    GitHub の org 横断検索（`gh search`）が要る報告は、claude.ai に GitHub を繋いでいない今はクラウドで動かせず、こちらになる
  - yomiyasu はこのリポジトリで管理しておらずクラウドに無いので、そこでは `references/notion.md` の
    書き方の項を代わりに当てさせる
  - **投稿先と DB は追跡しない** — `~/.claude/report-my-channel.local.json`（非追跡）に
    `slack_channel_id` / `database_url` / `data_source_url` / `dry_run`。
    `tests/claude/report-my-channel.bats` が local-routine.sh を、`apply.bats` が配備と ID の非混入を見る
- **`dev-server`**（`home/dot_config/zsh/dev-server.zsh`、`dot_zshrc` が `hello-run.zsh` の後に
  source）は worktree ごとに dev サーバーを立てる CLI（`HERDR_ENV=1` 前提。`jq` / `lsof` / `curl`、
  アプリを選ばせるときだけ `fzf`）。`home/dot_claude/skills/dev-server/SKILL.md` は手順書をやめて、
  この CLI を `--json` で叩くだけの薄いスキルになっている。知っておくこと:
  - **タブは worktree ごとに1つ**（label `dev-<session>`。`<root>/.sessions/<session>/<repo>` という
    hello-run の配置からパスだけで決めるので `HELLO_RUN_ROOT` には依存しない。`<session>` は
    `issue-<N>` でも `--scratch` の `scratch-<slug>` でもよく、`.sessions` 直下かどうかだけを見る。
    worktree でないチェックアウトでは `dev-<repo>`）。タブの探索は `herdr-lib.zsh` 経由で**全 workspace**を見て、
    ペインの cwd がその session dir 配下にあることまで確かめる。
  - **ポートは base から空きまで +1 して、起動コマンドの `{{port}}` に注入する。** これで同じ
    アプリを複数の worktree で同時に動かせる。設定に書くのは package.json の script 名ではなく
    **展開済みのコマンド** — script 側に `--port 4000` / `-p 3040` が焼かれていて、
    `bun run <script> -- --port N` では二重指定になるため。
  - **自分の worktree が握っているポートでも、そのアプリ自身のものでなければ奪わない**（別の
    アプリが使っている）。`port_fixed: true`（Metro・Storybook・プロキシ配下のようにポートを
    動かせないもの）だけは別で、**他の worktree が持っていたら起動せず `conflict` を返す。**
    kill も別ポート起動もしない。別ブランチの画面を本物だと思って確認するのがここで一番
    避けたい失敗なので、持ち主の cwd を添えて人間に判断させる。
  - **pane の label は `<app>:<port>`。これが唯一の索引。** 同じ worktree で既に動いていれば
    その pane で Ctrl-C → ポート解放を待ってから同じ pane に流し直す（pane を作り直すと
    レイアウトと label が失われる）。2つ目以降のアプリは `right` / `down` を交互に split。
  - **`wait-output` のマッチは ready の証明にならない**（Expo は Web より先に Metro の行を出す）
    ので、`url` があれば `curl` が応答するまで確かめてから返す。成功語と失敗語は1つの正規表現に
    入れる（成功語だけ待つと、落ちたときタイムアウトまで無言になる）。
  - **アプリ表は `~/.config/dev-server/<repo>.json`（非追跡）。** 業務リポジトリのアプリ名・
    内部 URL・環境変数名が並ぶのでこの PUBLIC なリポジトリには置けない。匿名化すると
    「推測せず表を引く」という表の役目自体が成立しないため `○○` 置換も使えない。追跡するのは
    プレースホルダだけの雛形 `home/dot_config/dev-server/apps.example.json`。
    `apply.bats` が雛形の配備と、実アプリ名・実ポートの非混入、スキル側に `references/` が
    配られないことを検査する。
- **Agent CLI config is tracked too.** `home/dot_claude/` carries the **global instructions**
  (`CLAUDE.md` — a one-line `@AGENTS.md` loader — and `AGENTS.md`, which holds the actual rules;
  Codex / Zed have their own at `home/dot_codex/AGENTS.md` / `home/dot_config/zed/AGENTS.md`),
  `settings.json` (permissions /
  hooks / model / sandbox), `.mcp.json`, `statusline-command.sh`, `hooks/` (`review-before-pr.sh`, `pr-followup.sh`, `kb-checks.sh`,
  `japanese-reply.py`, `herdr-agent-state.sh`, `cbm-*` from codebase-memory-mcp) and `scripts/`
  (`merge-{local,worktree}-permissions.py`, run by the Stop / WorktreeRemove hooks). Only the
  **self-authored** skills are tracked as files (`my-voice`, `optimize-prompt`, `pr-screenshot`,
  `github-attach`, `codebase-memory`, `learning-code`, `ubiquitous-language`, `dev-server`, `explain-before-shorten`, `takt-order`, `hello-search`, `hello-manual-test`, `hello-issue`, `writing-retro`, `review-insights`, `pr-followup`, `report-my-channel`, `mutation-check`, `comment-check`, `multi-review`, `parallel-impl`, `hc`; plus the `md-diff-preview` mod under `skills/`). If you add a hook or script referenced from `settings.json`, add it to
  `home/dot_claude/` too — `apply.bats` asserts every name mentioned in `settings.json` is actually
  deployed. The global instructions are for **any** project, so keep employer/project-specific rules
  out of them — this repo is PUBLIC and `apply.bats` greps them for leaked proper nouns.
- **`hooks/review-before-pr.sh`** は `gh pr create` を、`/simplify` → `/comment-check` → `/code-review` を済ませるまで止める
  （hook からスキルは起動できないので、止めて Claude に実行させる）。判定はトランスクリプトの JSONL の
  Skill ツール呼び出し（`assistant` の `tool_use`、`input.skill`）と、ユーザーが打ったスラッシュコマンド
  （`<command-name>`）で行う。以前は "simplify" の文字列 grep だったので、スキル一覧に名前が出ているだけで
  通っていた。`/code-review` は `/simplify` より後、かつ最後の Edit / Write より後に要る（`/simplify` が
  書き換えた後のコードを見るため）。`/comment-check` はその間に要る（下の comment-check の項）。`docs/` と README だけの差分と、claude を起動した環境の
  `SKIP_PR_REVIEW=1` は通す。`.md` を拡張子で丸ごと外さないのは、このリポジトリでは SKILL.md などが本体だから。
  コマンド文字列に書いた `SKIP_PR_REVIEW=1` は見ない（Claude が自分で付けて飛ばせるため）。`gh pr create` は
  コマンドとして呼ばれたときだけ見る（コミットメッセージに文字列が入っているだけでは止めない）。
  Edit / Write を使わず Bash で編集した場合は検知できない。
  `tests/claude/review-before-pr.bats` が判定を見張っている
- **`hooks/pr-followup.sh`（PostToolUse）は `gh pr create` が PR を作ったら、`pr-followup` スキルを
  その URL で実行するよう `additionalContext` で伝える**。スキル（`home/dot_claude/skills/pr-followup/`）は
  CI を待って落ちたら直し、bot の i18n 警告を消し、mutation-check でテストの穴を確かめ、Draft なら会話に残タスクが無いときだけ `claude-review`
  ラベルを付け、claude-review の指摘を直すか理由を返信して「0 new」になるまで回す。知っておくこと:
  - **Stop hook で止めさせない方針。** 人に聞くべき場面（範囲外の CI 失敗、仕様判断）でも止まれなくなるため、
    hook は指示を差し込むだけにしている。止まったら人が `/pr-followup` で再開する
  - レビュー状態は `scripts/pr-review-status.py`（takt-order から移した）。i18n の警告は「bot が書いた、
    本文が i18n の語に当たるコメント」で拾う。bot 名と語は `~/.claude/pr-followup.local.json`（非追跡）の
    `i18n_bots` / `i18n_pattern` で絞る。PR への普通のコメントは解決済みを持たないので `state` に数えない
    （数えるとループが終わらない）
  - **mutation-check は AI レビューの前と、指摘を直した周の push の前に流す。** 先に流すのは、足したテストも
    AI レビューに読ませるため。直した周にも流すのは、直した行にテストの穴ができていないかを見るためで、
    キャッシュがあるのでテストが流れるのは、直したファイルと、同じテストで確かめているファイルの変異だけになる。スキルを呼び直したときは、
    kb の `mutations/<repo>-<PR番号>/report.md` に残した commit が HEAD と同じなら流さない（`result.json` は流している途中にもできる）。
    テストの穴は聞かずにテストを足すが、実装は変えない。claude-review の workflow が無いリポジトリでは流さない
  - takt-order §7 はこのスキルに委ねている。`SKIP_PR_FOLLOWUP=1` で hook を切れる
  - `gh pr create` を呼んだかの判定は `hooks/lib/gh-pr-create.sh` にあり、`review-before-pr.sh` と共有している。
    片方だけ直すと、レビューを求めた PR とフォローする PR がずれる
- **`home/dot_claude/skills/comment-check/`** は、差分で足したコードコメントを、会話を知らない subagent に
  初見の人として読ませて直すスキル (`/comment-check`)。レビューで「この issue の番号は必要ですか」と
  指摘されたのがきっかけで、外を開かないと分からない参照と、残す価値の無いコメントを PR の前に落とす。知っておくこと:
  - **subagent に読ませるのは、書いたセッションが issue も仕様も知っていて、初見で読めるかを判定できないため。**
    `fork` は会話を引き継ぐので使わない。subagent は分からなかった所を問いで返すだけで、直すのは理由を
    知っている元のセッション
  - **順番は `/simplify` → `/comment-check` → `/code-review`**（`review-before-pr.sh` が求める）。`/simplify` の
    書き換えでコメントが実装とずれうるので後に、直したコメントを AI と人のレビューに読ませるので前に置く。
    `/code-review` の指摘を直したあとのコメントまでは見直させない（回り続けるため）
  - **grep で拾える型は、kb の `checks/comments/patterns.tsv` に足して commit の前に止める**（下の kb-checks）。
    AI に毎回読ませるより確実なので、スキルは見つけた型の登録を提案する。commit を止める検査に誤検知が入ると
    全セッションが止まるので、承認なしには足さない。型の表は業務リポジトリで測って育てるので kb が持ち、
    足し方も kb の `checks/README.md` にある
  - `scripts/added_comments.py` が足したコメントを抜き出し、0 件なら subagent を起動しない。構文解析はせず、
    拾いすぎる側に倒している（subagent が読む行が増えるだけなので）。`tests/claude/comment-check.bats` が見る
- **`home/dot_claude/skills/multi-review/`** は、claude・gemini・grok の CLI に同じ差分を並列でレビューさせ、
  `claude -p` で 1 つのレポートにまとめるスキル（ターミナルからは alias の `multi-review`）。本体は
  `scripts/multi-review.sh` 1 本で、スキルはそれを呼んで結果を伝えるだけ。知っておくこと:
  - **軽さを優先して、レビュアーは 1 周だけ。** 議論させたり互いの指摘を検証させたりはせず、まとめ役も指摘を
    足し削りしない。1 モデルだけの指摘の当否は、スキルを呼んだセッションがコードを読んで確かめる
  - レビュアーにはファイルを読ませるが書かせない。claude と grok は `--tools Read,Grep,Glob` で使えるツールそのものを
    絞る（`--allowedTools` は確認を省くだけで絞らない。grok は `~/.claude/settings.json` の allow も読むので、絞らないと
    `git commit` などが通る）。claude は `--strict-mcp-config` で MCP も外す。gemini は Antigravity CLI（`agy`、
    Brewfile の `antigravity-cli`）で、`--settings` で `read_file` と読むだけのコマンドを許す。headless の agy は
    許していないツールを自動で拒否し、拒否すると何も出力せずに終わる。agy は stdin を読まないので、プロンプトは
    引数で渡す。まとめ役の claude はツールを持たない
  - 未追跡のファイルは `--untracked` のときだけ送る（消し忘れのメモや秘密情報を 3 社に送らないため）
  - 上限（`--timeout`）を超えたレビュアーは perl でプロセスグループごと止める（CLI が抱える子プロセスまで残さないため）。
    まとめ役にも同じ上限をかける。スクリプト自体が止められたとき（`run_in_background` の停止など）も、trap で各レビュアーを止める
  - 1 つが落ちても止めず、状態（ok / failed / skipped）をまとめ役に渡してレポートの表に出す。CLI が無いものは
    skipped。各 CLI のログインは手で済ませる
  - 結果は `~/.cache/multi-review/<repo>-<時刻>/`（`MULTI_REVIEW_HOME` で変えられる）
  - **macOS の bash 3.2 は、`$rc（` のように変数の直後に全角文字があると変数名の一部として読む。** 全角文字の
    前の変数は `${rc}` と波括弧で囲むこと
- **`home/dot_claude/skills/parallel-impl/`** は、1 つの issue を複数の PR に分け、PR ごとに worktree を切って同じタブに
  herdr のペインを割り、子の claude に並列で実装させるスキル。スキルを読んだセッションは main（監視役）になり、
  分割計画の承認を取ったあと、5 分ごとの cron（CronCreate、セッションの中だけ）で子を見て、質問や権限確認に代わりに答える。
  子は Draft PR と pr-followup まで進め、マージと Ready for review は人がする。知っておくこと:
  - **前提が覆る判断（要求・UI/UX・セキュリティ・性能・戻しにくい変更・PdM の確認）は人に聞き、軽微な判断は
    `general-purpose` の subagent に Slack・Notion・過去の PR を探させて第三者検証してから答える。** 線引きは
    `references/judgment.md`、検証の指示は `references/verify.md`。検証で不合格なら人に聞き、より良い案があれば採る。
    AI が決めたことは `decisions.md` に残し、最後の報告に載せる
  - **人に聞くときは main で AskUserQuestion を使わない。** ダイアログの間は main が入力待ちにならず cron が発火しないので、
    他のペインの監視まで止まる。チャットに書いてターンを終え、PushNotification で知らせる。止めるのはその PR と依存先だけ
  - **ペインの操作は `scripts/panes.zsh` だけ**（spawn / status / read / keys / send）。TUI と app の差は herdr-lib の
    `__hz_pane_status` / `__hz_read_pane` / `__hz_send_keys` / `__hz_send_text` / `__hz_current_pane` が持つ。
    子への指示は本文を打ち込まず、`.parallel-impl/prompts/<id>.md` の場所だけを送る（改行で途中送信されるのを避け、
    文脈を失った子が読み直せるようにするため）。子の区切りは画面の最後の `PARALLEL-IMPL: DONE <URL>` /
    `NEED-HUMAN <理由>` の印で拾う
  - 置き場は `<セッション>/.parallel-impl/`（worktree の外）。worktree は `<セッション>/<repo>-<slug>` で、同じリポジトリの
    依存先があればそのブランチから切る（積み上げる PR）。同時に動かす子は 4 まで
  - TUI の `herdr agent get` が状態を返すフィールド名は、TUI のサーバーを止めている間に書いたので実物で確かめていない
    （`state` → `status` の順に読む）。app（`hc get` の `status.state`）は実物で確かめた
- **`home/dot_claude/skills/md-diff-preview/` はスキルではなく Claude Code の mod（hooks モジュールだけのプラグイン）。**
  Write / Edit で Markdown を変えたとき、会話欄の diff の代わりに、整形した本文に削除・追加の帯を付けた差分を描く。
  知っておくこと:
  - **skills フォルダに置くのは、そこにあるプラグインを Claude Code が起動時に読み込むため。** `settings.json` の
    `CLAUDE_CODE_PLUGIN_DIRS` でも読み込めるが、アプリが書き換えるファイルを触らずに済む方を採った。
    manifest は `.claude-plugin/` に要るので、ソースでは `dot_claude-plugin/` と書く
  - **描き直すのは呼び出しの行（`ui.render` の `ToolUse`）。** 端末は Edit の diff をこの行に結果ごと描く。
    Write の結果は別の行（`ToolResult`）にも出るので、プレビューを出したときはそちらを空にする。
    `isExpanded` は端末では常に true で渡り、ctrl+o を見分けられないので見ていない
  - 検証とテストは配備先で `claude plugin validate` / `claude plugin test`（ソースは `dot_` の名前なので通らない）。
    README のスクショは、herdr のペインの色付き出力を升目の HTML にして Chrome で撮った。freeze は全角を
    2 桁ちょうどで送らず、枠線や表がずれた。撮るときはホームのパスを `~` に置き換えている（public なので）
- **`hooks/kb-checks.sh` は、kb の `checks/run`（レビューで繰り返す指摘を lint・差分のチェックにしたもの）を
  Edit / Write の後と、`git commit`・`gh pr create` の前に挟む。** 文章のルール（review-insights）は読み飛ばされるので、
  防げるものは書いた直後に機械で止める。知っておくこと:
  - **検査の中身と対象リポジトリは kb が持つ。** 業務の知見なのでこのリポジトリには入れず、hook は
    `run` を呼ぶだけにしている。`run` は検査の無いリポジトリで 2 を返すので、hook はそのとき何もしない
  - Edit の後は、編集したファイルの変えた行だけを見る（`run --only`）。編集は済んでいて止められないので、
    `decision: block` の reason で違反を Claude に渡して直させる。`git commit` と `gh pr create` の前は
    ブランチの変更全体を見て、違反があれば deny する
  - **commit の前にも見るのは、Edit の後の検査が Bash（sed など）での書き換えを見ないため。** git の pre-commit hook に
    しないのは、業務リポジトリに hook を足せず、人の commit まで止めるため。`git commit` の判定（`GIT_COMMIT_RE`）は
    `hooks/lib/gh-pr-create.sh` にある
  - kb が無いマシンでは何もしない。`SKIP_KB_CHECKS=1`（claude を起動した環境で）で切れる。
    `run` の置き場は `KB_CHECKS_RUN` で差し替えられ、テストはスタブを使う
- **`hooks/japanese-reply.py`（Stop）は、ターンの最後の返答が英語なら止めて日本語で書き直させる。**
  `language: japanese` と `rules/writing.md` で何度指示しても英語の返答が続き、そのたびに「日本語で」と
  送り直していたため、送り直しを hook に任せている。知っておくこと:
  - 判定の条件（除外するもの・冒頭の行・英字の割合）とその理由はスクリプトのコメントにある。
    過去 2 週間のログでは、「日本語で」と送り直した直前の返答 19 件をすべて拾えた
  - ツールを呼ぶ合間の途中報告は見ない。途中の英語の一言で止めると、日本語で書き終えた回答全体を
    出し直させてしまい、表示済みの英語も消えないため（issue のセッションで実際に起きた）
  - 前回の Stop（トランスクリプトの `stop_hook_summary`）より前の返答も見ない。差し戻しは `isMeta` の
    user 行として記録されターンの区切りにならないので、書き直し済みの英語を拾い直さないようにしている
  - `stop_hook_active` のときは止めない（判定を外したときに抜けられなくなるため）。
    `CLAUDE_CODE_ENTRYPOINT` が `sdk*`（`claude -p` や takt）のときと `SKIP_JAPANESE_REPLY=1` も通す。
    直前の入力が英語での出力を頼んでいるとき（「英訳」「英語で書いて」など、拾う言い方はスクリプトの
    `ASKED_ENGLISH`）も通す。前のターンの「以降は英語で」は引き継がないので、そのときは `SKIP_JAPANESE_REPLY=1`
- **外部スキルは lock だけを管理する（本体は vendoring しない）。** `agent-browser` /
  `design-doc-mermaid` / `find-skills` / `grill-me` / `humanizer-ja` / `show-me` は
  [`npx skills`](https://skills.sh/) で入れたもので、台帳は `~/.agents/.skill-lock.json`。その
  コピーを **`install/macos/skills-lock.json`** に置き、`install/macos/skills.sh` が各エントリを
  `npx -y skills@latest add <source> -g -s <name> -a claude-code -y` で復元する（導入済みは
  スキップ、失敗しても他を止めない）。台帳の更新は:

  ```
  cp ~/.agents/.skill-lock.json install/macos/skills-lock.json
  ```

  `skills experimental_install` は **project スコープの `skills-lock.json` 用**でグローバル
  (`~/.agents/.skill-lock.json`) は読まないので、復元はこのスクリプトが担う。なお現行 CLI
  (1.5.24) は `~/.claude/skills/<name>/SKILL.md` に実ファイルを書く。この Mac に残っている
  `~/.claude/skills/x -> ~/.agents/skills/x` の symlink 構成は**旧版の名残**なので、新マシンでは
  再現されない（そのため chezmoi では symlink を追跡していない）。
  **残るリスク:** upstream が消えるとスキルも失われる。`grill-me` / `humanizer-ja` などは個人
  リポジトリなので、内容に依存しているものは自前スキルとして `home/dot_claude/skills/` に
  取り込むほうが安全。
- **These files are rewritten by the apps themselves**, so `chezmoi status` will show drift over
  time: `.claude/settings.json` (Claude Code writes model/plugin/permission changes), `.config/herdr-app/keys.json` (app が即時に読み直すので、ライブ側を直接直しがち),
  `.codex/config.toml`, `.gemini/settings.json`, `.config/zed/settings.json`, `.config/nvim/nvim-pack-lock.json` (`vim.pack.update()` が書き換える). Resolve with
  `chezmoi re-add <path>` (adopt the live version) rather than `chezmoi apply`. `dot_codex/config.toml`
  intentionally drops codex's `[projects.*]` / `[hooks.state]` blocks — machine-local trust state
  that is meaningless on a new machine (and would leak private repo paths into this PUBLIC repo);
  `apply.bats` guards that.
- **Not tracked on purpose** (needs manual backup before a machine reset): `~/.pzshrc`, `~/.npmrc`
  (contains live tokens), `~/.ssh`, `~/.gnupg`, `~/.aws/config`, `~/.config/gh/hosts.yml`,
  `~/.config/gcloud`, `~/.config/op`, `~/.config/git/signing.conf` (generated by `install/macos/gpg.sh`), `~/.learning/`
  (the learning-code skill's mastery data and explanation logs — personal, and this repo is PUBLIC;
  only the empty template ships; see the learning-code entry above),
  `~/.claude/ubiquitous-language.local.json` (the ubiquitous-language skill's Notion DB id and
  search hints — workspace-specific, and this repo is PUBLIC),
  `~/.claude/hello-search.local.json` (the hello-search skill's Notion DB id and GitHub org —
  same reason), `~/.claude/hello-issue.local.json` (the hello-issue skill's target repo and GitHub Project —
  same reason), `~/.claude/pr-followup.local.json` (the i18n bot logins pr-followup watches — same reason), `~/.claude/report-my-channel.local.json` and `~/.claude/report-my-channel/` (the report-my-channel skill's Slack channel/user IDs, Notion DB and local routine definitions — same reason), `~/.claude/hello-manual-test.local.json` (the hello-manual-test skill's Notion
  parent, test store names and environment URLs — same reason),
  `~/.claude/writing-retro/` (the writing-retro skill's cursor and log — quotes from work sessions),
  `~/.claude/rules/` (`writing.md` written by the writing-retro skill and `review-insights.md` —
  rules distilled from work sessions and reviews; only the empty `rules.template.md` ships),
  `~/git_remote/kb.git` / `~/git_clone/local/kb` (the kb — work knowledge; see the kb entry above),
  `~/.claude/review-insights/` (the review-insights skill's repo list, backlog and logs — see its entry above),
  `~/.claude/rules/review-insights{.md,/}` (personal rules grown by review-insights — names work repos),
  `~/.config/dev-server/<repo>.json` (the dev-server CLI's per-repo app table: start commands,
  ports, internal URLs — see the dev-server entry above; only the placeholder
  `apps.example.json` ships), and `~/Library/Preferences/com.googlecode.iterm2.plist`
  (binary, rewritten on every iTerm2 quit).

## Secrets

Machine-private secrets belong in `~/.pzshrc` (sourced at the end of `.zshrc`), never in tracked files.
If any secret is found in a tracked file, flag it rather than committing over it.

Historical note: a `GREN_GITHUB_TOKEN` was previously hardcoded in the zshrc. It has been removed from
the working tree but still exists in git history and must be revoked at https://github.com/settings/tokens.

## Migration status (symlink → chezmoi)

Migration is complete. The old per-tool `install.sh` scripts, `setup.sh`, and the entire `.config/`
directory (the old symlink-model source) have been removed. On the primary machine chezmoi is already
activated: `~/.local/share/chezmoi` is a symlink to this repo, `~/.config/chezmoi/chezmoi.yaml` holds the
`name`/`email` data, and `~/.zshrc` / `~/.gitconfig` / `~/.gitignore_global` are now chezmoi-managed
regular files (no longer symlinks).

Note: the initial activation used `chezmoi apply --exclude scripts`, so `run_onchange_install.sh` has not
run yet. The next plain `chezmoi apply` will run it once (Homebrew + `brew bundle`, oh-my-zsh, etc.). Use
`--exclude scripts` if you only want to sync files.
