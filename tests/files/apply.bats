#!/usr/bin/env bats

load ../test_helper

# 使い捨ての HOME に chezmoi apply し、期待どおりのファイルが展開されるか検証する。
# install スクリプト（brew 等）は副作用が大きいので --exclude scripts で除外する。

setup() {
    command -v chezmoi >/dev/null 2>&1 || skip "chezmoi not installed"
    TESTHOME="${BATS_TEST_TMPDIR}/home"
    mkdir -p "${TESTHOME}/.config/chezmoi"
    CFG="${TESTHOME}/.config/chezmoi/chezmoi.yaml"
    CM=(chezmoi
        --source "${REPO_ROOT}"
        --destination "${TESTHOME}"
        --config "${CFG}"
        --persistent-state "${TESTHOME}/state.boltdb"
        --cache "${TESTHOME}/.cache")
    "${CM[@]}" init --promptDefaults --no-tty
    "${CM[@]}" apply --exclude scripts --force
}

@test "apply: ~/.zshrc is deployed and identical to source" {
    [ -f "${TESTHOME}/.zshrc" ]
    diff "${REPO_ROOT}/home/dot_zshrc" "${TESTHOME}/.zshrc"
}

@test "apply: ~/.gitconfig is deployed with name/email filled in" {
    [ -f "${TESTHOME}/.gitconfig" ]
    grep -q "name = KokiKono" "${TESTHOME}/.gitconfig"
    grep -q "email = kono.koki.pg@gmail.com" "${TESTHOME}/.gitconfig"
    # 署名鍵はマシン固有なので include に逃がしてあること（この repo は PUBLIC）
    grep -q "config/git/signing.conf" "${TESTHOME}/.gitconfig"
    run grep -qE "^[[:space:]]*signingKey" "${TESTHOME}/.gitconfig"
    [ "$status" -ne 0 ]
    run grep -q "C84E50F83C8B8E39" "${TESTHOME}/.gitconfig"
    [ "$status" -ne 0 ]
    # no unrendered template syntax left
    run grep -F '{{' "${TESTHOME}/.gitconfig"
    [ "$status" -ne 0 ]
}

@test "apply: gitconfig wires up delta as the pager" {
    # delta (brew git-delta) をページャに使う。tty のときだけ効くので非対話実行には影響しない
    grep -qE "^[[:space:]]*pager = delta$" "${TESTHOME}/.gitconfig"
    grep -qE "^[[:space:]]*diffFilter = delta --color-only$" "${TESTHOME}/.gitconfig"
    grep -qE "^[[:space:]]*conflictStyle = zdiff3$" "${TESTHOME}/.gitconfig"
    # git が設定として読めること（セクション名の綴り間違いを拾う）
    run git config --file "${TESTHOME}/.gitconfig" --get core.pager
    [ "$status" -eq 0 ]
    [ "$output" = "delta" ]
    run git config --file "${TESTHOME}/.gitconfig" --get interactive.diffFilter
    [ "$status" -eq 0 ]
    [ "$output" = "delta --color-only" ]
    # Brewfile に git-delta があること（無いと新マシンでページャが起動しない）
    grep -qE '^brew "git-delta"' "${REPO_ROOT}/Brewfile"
}

@test "apply: ~/.gitignore_global is deployed" {
    [ -f "${TESTHOME}/.gitignore_global" ]
    grep -q ".DS_Store" "${TESTHOME}/.gitignore_global"
}

@test "apply: VS Code settings.json / keybindings.json are deployed" {
    [ -f "${TESTHOME}/Library/Application Support/Code/User/settings.json" ]
    [ -f "${TESTHOME}/Library/Application Support/Code/User/keybindings.json" ]
}

@test "apply: mise config.toml is deployed with pinned tools" {
    [ -f "${TESTHOME}/.config/mise/config.toml" ]
    grep -q 'node = "24.22.2"' "${TESTHOME}/.config/mise/config.toml"
    grep -q 'python = "3.11.6"' "${TESTHOME}/.config/mise/config.toml"
    grep -q 'java = "temurin-11"' "${TESTHOME}/.config/mise/config.toml"
}

@test "apply: zsh modules are deployed" {
    [ -f "${TESTHOME}/.config/zsh/options.zsh" ]
    [ -f "${TESTHOME}/.config/zsh/aliases.zsh" ]
    [ -f "${TESTHOME}/.config/zsh/tools.zsh" ]
    [ -f "${TESTHOME}/.config/zsh/git-worktree.zsh" ]
    [ -f "${TESTHOME}/.config/zsh/hello-run.zsh" ]
    [ -f "${TESTHOME}/.config/zsh/dev-server.zsh" ]
    # herdr のタブ探索は hello-run と dev-server の共通部分。両方がこれを source する
    [ -f "${TESTHOME}/.config/zsh/herdr-lib.zsh" ]
}

@test "apply: zshrc is a thin loader sourcing the modules" {
    grep -q 'source $ZSH/oh-my-zsh.sh' "${TESTHOME}/.zshrc"
    grep -q 'ZSH_CONF_DIR' "${TESTHOME}/.zshrc"
    grep -q 'git-worktree.zsh' "${TESTHOME}/.zshrc"
    grep -q 'hello-run.zsh' "${TESTHOME}/.zshrc"
    grep -q 'dev-server.zsh' "${TESTHOME}/.zshrc"
}

@test "apply: hello-run has no hardcoded org or repo names" {
    # public リポジトリなので勤務先の org/repo 名は既定値に持たず ~/.pzshrc から読むこと。
    # 名前そのものをここに書くと本末転倒なので「既定値が空であること」を検査する。
    HR="${TESTHOME}/.config/zsh/hello-run.zsh"
    grep -q 'HELLO_RUN_ROOT="${HELLO_RUN_ROOT:-}"' "${HR}"
    grep -q 'HELLO_RUN_ISSUE_REPO="${HELLO_RUN_ISSUE_REPO:-}"' "${HR}"
    # HELLO_RUN_REPOS は typeset のみで、既定のリポジトリ名を代入していないこと
    run grep -E '^HELLO_RUN_REPOS=\(' "${HR}"
    [ "$status" -ne 0 ]
    grep -q 'pzshrc' "${HR}"
}

@test "apply: hello-run prompt template is deployed with placeholders only" {
    TPL="${TESTHOME}/.config/hello-run/prompt.md"
    [ -f "${TPL}" ]
    # 差し込みが効くこと（本文を直接書くと ~/.pzshrc の設定が反映されない）
    grep -qF '{{issue_url}}' "${TPL}"
    grep -qF '{{repos}}' "${TPL}"
    grep -qF '{{branch}}' "${TPL}"
    # public リポジトリなので勤務先の org/repo 名をテンプレートに置かないこと
    run grep -nE 'HELLO_RUN_REPOS=\(|github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/issues' "${TPL}"
    [ "$status" -ne 0 ]
    # hello-run 側がこのファイルを既定の置き場として見ていること
    grep -q 'HELLO_RUN_PROMPT_FILE' "${TESTHOME}/.config/zsh/hello-run.zsh"
    grep -q 'config/hello-run/prompt.md' "${TESTHOME}/.config/zsh/hello-run.zsh"
}

@test "apply: hello-run scratch prompt template is deployed with placeholders only" {
    # issue を起票していない作業用。issue 版と共用すると、どちらでも意味が通る
    # 曖昧な文面に寄るので置き場ごと分けてある
    TPL="${TESTHOME}/.config/hello-run/prompt-scratch.md"
    [ -f "${TPL}" ]
    grep -qF '{{repos}}' "${TPL}"
    grep -qF '{{branch}}' "${TPL}"
    # public リポジトリなので勤務先の org/repo 名をテンプレートに置かないこと
    run grep -nE 'HELLO_RUN_REPOS=\(|github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+' "${TPL}"
    [ "$status" -ne 0 ]
    # hello-run 側がこのファイルを既定の置き場として見ていること
    grep -q 'HELLO_RUN_SCRATCH_PROMPT_FILE' "${TESTHOME}/.config/zsh/hello-run.zsh"
    grep -q 'config/hello-run/prompt-scratch.md' "${TESTHOME}/.config/zsh/hello-run.zsh"
}

@test "apply: hello-run creates worktrees from the fetched default branch" {
    # wt は fetch せず base もローカルのデフォルトブランチなので、古い base から
    # 枝が生えないよう fetch と --base origin/<default> が入っていること
    grep -q 'fetch --prune origin' "${TESTHOME}/.config/zsh/hello-run.zsh"
    grep -q 'base=origin/\$base' "${TESTHOME}/.config/zsh/hello-run.zsh"
    grep -q -- '--base "\$base"' "${TESTHOME}/.config/zsh/hello-run.zsh"
}

@test "apply: hello-run herdr plugin is deployed and runnable" {
    PLUGIN="${TESTHOME}/.config/herdr/plugins/hello-run"
    [ -f "${PLUGIN}/herdr-plugin.toml" ]
    [ -x "${PLUGIN}/pick.zsh" ]
    # pick.zsh は fzf の reload バインドから issues.zsh を叩くので、両方揃って動く
    [ -x "${PLUGIN}/issues.zsh" ]
    run zsh -n "${PLUGIN}/pick.zsh"
    [ "$status" -eq 0 ]
    run zsh -n "${PLUGIN}/issues.zsh"
    [ "$status" -eq 0 ]
    # マニフェストが起動するスクリプトが実在すること（argv の末尾がパス）
    run python3 -c "
import sys, tomllib
m = tomllib.load(open(sys.argv[1], 'rb'))
pane = m['panes'][0]
print(m['id'], pane['command'][-1])
" "${PLUGIN}/herdr-plugin.toml"
    [ "$status" -eq 0 ]
    [ -f "${PLUGIN}/$(echo "$output" | cut -d' ' -f2)" ]
}

@test "apply: herdr keybinding points at the hello-run plugin that ships here" {
    # config.toml のキーバインドとマニフェストの id / entrypoint がずれていないこと
    run python3 -c "
import sys, tomllib
m = tomllib.load(open(sys.argv[1], 'rb'))
cfg = tomllib.load(open(sys.argv[2], 'rb'))
want_ids = {m['id']}
pane_ids = {p['id'] for p in m['panes']}
cmds = [k.get('command', '') for k in cfg.get('keys', {}).get('command', [])]
hit = [c for c in cmds if m['id'] in c]
assert hit, f'no keybinding invokes {m[\"id\"]}: {cmds}'
for c in hit:
    ep = c.split('--entrypoint', 1)[1].split()[0]
    assert ep in pane_ids, f'unknown entrypoint {ep} (have {pane_ids})'
" "${TESTHOME}/.config/herdr/plugins/hello-run/herdr-plugin.toml" \
  "${TESTHOME}/.config/herdr/config.toml"
    [ "$status" -eq 0 ]
}

@test "apply: git-diff herdr plugin is deployed and runnable" {
    PLUGIN="${TESTHOME}/.config/herdr/plugins/git-diff"
    [ -f "${PLUGIN}/herdr-plugin.toml" ]
    [ -x "${PLUGIN}/pick.zsh" ]
    # pick.zsh は一覧を files.zsh、preview を show.zsh に任せるので 3 つ揃って動く
    [ -x "${PLUGIN}/files.zsh" ]
    [ -x "${PLUGIN}/show.zsh" ]
    [ -f "${PLUGIN}/lib.zsh" ]
    for f in pick files show lib; do
        run zsh -n "${PLUGIN}/${f}.zsh"
        [ "$status" -eq 0 ]
    done
    # マニフェストが起動するスクリプトが実在すること（argv の末尾がパス）
    run python3 -c "
import sys, tomllib
m = tomllib.load(open(sys.argv[1], 'rb'))
print(m['panes'][0]['command'][-1])
" "${PLUGIN}/herdr-plugin.toml"
    [ "$status" -eq 0 ]
    [ -f "${PLUGIN}/${output}" ]
}

@test "apply: skill-create herdr plugin is deployed and runnable" {
    PLUGIN="${TESTHOME}/.config/herdr/plugins/skill-create"
    [ -f "${PLUGIN}/herdr-plugin.toml" ]
    [ -x "${PLUGIN}/pick.zsh" ]
    [ -f "${PLUGIN}/lib.zsh" ]
    # 送るプロンプトはプラグインと同じ場所から読む
    [ -f "${PLUGIN}/prompt.md" ]
    for f in pick lib; do
        run zsh -n "${PLUGIN}/${f}.zsh"
        [ "$status" -eq 0 ]
    done
    # slug 推定とテンプレート処理は hello-run.zsh のものを使うので、配備先が一致していること
    grep -q '\.config/zsh/hello-run\.zsh' "${PLUGIN}/lib.zsh"
    [ -f "${TESTHOME}/.config/zsh/hello-run.zsh" ]
    run python3 -c "
import sys, tomllib
m = tomllib.load(open(sys.argv[1], 'rb'))
print(m['panes'][0]['command'][-1])
" "${PLUGIN}/herdr-plugin.toml"
    [ "$status" -eq 0 ]
    [ -f "${PLUGIN}/${output}" ]
}

@test "apply: herdr keybindings match the plugins that ship here" {
    # config.toml のキーバインドが、配られたマニフェストの id / entrypoint と
    # ずれていないこと（プラグインを足すたびに両方直す必要がある）
    run python3 -c "
import glob, os, sys, tomllib
cfg = tomllib.load(open(sys.argv[1], 'rb'))
cmds = [k.get('command', '') for k in cfg.get('keys', {}).get('command', [])]
for manifest in glob.glob(os.path.join(sys.argv[2], '*', 'herdr-plugin.toml')):
    m = tomllib.load(open(manifest, 'rb'))
    pane_ids = {p['id'] for p in m['panes']}
    hit = [c for c in cmds if m['id'] in c]
    assert hit, f'no keybinding invokes {m[\"id\"]}: {cmds}'
    for c in hit:
        ep = c.split('--entrypoint', 1)[1].split()[0]
        assert ep in pane_ids, f'unknown entrypoint {ep} (have {pane_ids})'
" "${TESTHOME}/.config/herdr/config.toml" "${TESTHOME}/.config/herdr/plugins"
    [ "$status" -eq 0 ]
}

@test "apply: install/macos/herdr.sh links every plugin that ships here" {
    # link 漏れがあるとキーを押しても何も開かない
    for d in "${REPO_ROOT}"/home/dot_config/herdr/plugins/*/; do
        name="$(basename "${d}")"
        grep -q "\"${name}\"" "${REPO_ROOT}/install/macos/herdr.sh"
    done
}

@test "apply: hello-run plugin has no hardcoded org or repo names" {
    # hello-run 本体と同じ理由（public リポジトリ）。対象は ~/.pzshrc から読むこと
    PLUGIN="${TESTHOME}/.config/herdr/plugins/hello-run"
    grep -q 'pzshrc' "${PLUGIN}/pick.zsh"
    run grep -E 'HELLO_RUN_(ROOT|ISSUE_REPO|ISSUE_ORG|REPOS)=[^"$]' "${PLUGIN}/pick.zsh" "${PLUGIN}/issues.zsh"
    [ "$status" -ne 0 ]
}

@test "apply: mise activate lives in tools module (not inline in zshrc)" {
    grep -q 'mise activate zsh' "${TESTHOME}/.config/zsh/tools.zsh"
}

@test "apply: no legacy version-manager init anywhere in zshrc + modules" {
    # anyenv/goenv/pyenv/jenv の init や nodenv init が混入していないこと
    run grep -rE 'anyenv init|goenv init|pyenv init|jenv init|nodenv init' \
        "${TESTHOME}/.zshrc" "${TESTHOME}/.config/zsh"
    [ "$status" -ne 0 ]
}

@test "apply: my-voice skill is deployed with its references" {
    SKILL="${TESTHOME}/.claude/skills/my-voice"
    [ -f "${SKILL}/SKILL.md" ]
    [ -f "${SKILL}/references/slack-voice.md" ]
    [ -f "${SKILL}/references/formal-voice.md" ]
    [ -f "${SKILL}/references/pr-voice.md" ]
    # frontmatter があり、スキル一覧に載る description が入っていること
    grep -q '^name: my-voice$' "${SKILL}/SKILL.md"
    grep -q '^description: ' "${SKILL}/SKILL.md"
}

@test "apply: my-voice references contain no internal identifiers" {
    # public リポジトリなので実データの固有名詞・社内 URL が混入していないこと
    run grep -rniE 'gritinc|progrit|slack\.com/archives|app\.notion\.com|notion\.so|docs\.google\.com|drive\.google\.com' \
        "${TESTHOME}/.claude/skills/my-voice"
    [ "$status" -ne 0 ]
}

@test "apply: claude global settings are deployed as valid json" {
    [ -f "${TESTHOME}/.claude/settings.json" ]
    python3 -c "import json,sys; json.load(open(sys.argv[1]))" "${TESTHOME}/.claude/settings.json"
    [ -f "${TESTHOME}/.claude/.mcp.json" ]
    python3 -c "import json,sys; json.load(open(sys.argv[1]))" "${TESTHOME}/.claude/.mcp.json"
    [ -x "${TESTHOME}/.claude/statusline-command.sh" ]
}

@test "apply: claude global instructions are deployed" {
    # CLAUDE.md は AGENTS.md を読み込むだけの薄いファイル（実体は AGENTS.md 側）
    [ -f "${TESTHOME}/.claude/CLAUDE.md" ]
    grep -qF '@AGENTS.md' "${TESTHOME}/.claude/CLAUDE.md"
    [ -f "${TESTHOME}/.claude/AGENTS.md" ]
    [ -s "${TESTHOME}/.claude/AGENTS.md" ]
    # PUBLIC リポジトリなので社名・private な URL が漏れていないこと
    run grep -rniE 'gritinc|progrit|slack\.com/archives|app\.notion\.com|notion\.so|docs\.google\.com|drive\.google\.com' \
        "${TESTHOME}/.claude/CLAUDE.md" "${TESTHOME}/.claude/AGENTS.md"
    [ "$status" -ne 0 ]
}

@test "apply: claude hooks and scripts are deployed executable" {
    for h in review-before-pr.sh pr-followup.sh herdr-agent-state.sh cbm-code-discovery-gate \
             cbm-session-reminder cbm-subagent-reminder; do
        [ -x "${TESTHOME}/.claude/hooks/${h}" ]
    done
    # 2 つの PR hook が source する判定（無いと両方とも set -e で落ちる）
    [ -f "${TESTHOME}/.claude/hooks/lib/gh-pr-create.sh" ]
    # permissions マージ用スクリプトは python3 で構文が通ること
    for s in merge-local-permissions.py merge-worktree-permissions.py; do
        [ -f "${TESTHOME}/.claude/scripts/${s}" ]
        python3 -m py_compile "${TESTHOME}/.claude/scripts/${s}"
    done
}

@test "apply: settings.json hooks point at deployed files" {
    # settings.json が参照するフック/スクリプトが実際に配置されていること
    for f in .claude/hooks/review-before-pr.sh .claude/hooks/pr-followup.sh .claude/hooks/herdr-agent-state.sh \
             .claude/hooks/japanese-reply.py .claude/hooks/cbm-code-discovery-gate .claude/hooks/cbm-session-reminder \
             .claude/hooks/cbm-subagent-reminder .claude/scripts/merge-local-permissions.py \
             .claude/scripts/merge-worktree-permissions.py .claude/statusline-command.sh; do
        grep -qF "$(basename "$f")" "${TESTHOME}/.claude/settings.json"
        [ -f "${TESTHOME}/${f}" ]
    done
}

@test "apply: local claude skills are deployed with frontmatter" {
    for s in my-voice optimize-prompt pr-screenshot github-attach codebase-memory \
             learning-code ubiquitous-language dev-server explain-before-shorten takt-order \
             hello-search hello-manual-test hello-issue writing-retro pr-followup report-my-channel \
             mutation-check comment-check multi-review; do
        [ -f "${TESTHOME}/.claude/skills/${s}/SKILL.md" ]
        grep -q "^name: ${s}$" "${TESTHOME}/.claude/skills/${s}/SKILL.md"
        grep -q '^description: ' "${TESTHOME}/.claude/skills/${s}/SKILL.md"
    done
    [ -x "${TESTHOME}/.claude/skills/pr-screenshot/scripts/capture-3widths.sh" ]
}

@test "apply: dev-server ships no repo-specific app table" {
    SKILL="${TESTHOME}/.claude/skills/dev-server"
    # リポジトリ固有の表（アプリ名・内部 URL・ポート）は public なここに置かない。
    # 表の中身そのものを書くと本末転倒なので、配られないことを検査する
    [ ! -d "${SKILL}/references" ]
    # 表の置き場（非追跡）と、置くべきキーは SKILL.md 側に残っていること
    grep -q 'config/dev-server' "${SKILL}/SKILL.md"
    grep -q '{{port}}' "${SKILL}/SKILL.md"
    # herdr 前提のスキルなので、外で動かせないことを明示していること
    grep -q 'HERDR_ENV' "${SKILL}/SKILL.md"
    # 手順書ではなく CLI 呼び出しに委ねていること
    grep -q 'dev-server --json' "${SKILL}/SKILL.md"
}

@test "apply: dev-server config example ships placeholders only" {
    EXAMPLE="${TESTHOME}/.config/dev-server/apps.example.json"
    [ -f "${EXAMPLE}" ]
    jq -e . "${EXAMPLE}" >/dev/null
    # 雛形なので {{port}} の使い方が分かること
    grep -qF '{{port}}' "${EXAMPLE}"
    # 実データ（アプリ名・実ポート）は非追跡の <repo>.json 側。雛形に漏らさない
    run jq -r '.apps[].name' "${EXAMPLE}"
    [ "$status" -eq 0 ]
    for n in ${lines[@]}; do
        [[ "$n" == "○○" || "$n" == "△△" ]] || false
    done
    run grep -nE '"base_port": (4000|8000|9000|3003|3004|3005|3040|6006|6007)' "${EXAMPLE}"
    [ "$status" -ne 0 ]
}

@test "apply: learning-code skill is deployed with references and script" {
    SKILL="${TESTHOME}/.claude/skills/learning-code"
    for f in references/levels.md references/quiz.md references/schema.md \
             references/cob.md references/skills.template.json; do
        [ -f "${SKILL}/${f}" ]
    done
    [ -x "${SKILL}/scripts/skills-db.sh" ]
    # 雛形は空の状態で配られること（個人の学習データは ~/.learning 側にしか置かない）
    python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['domains'] == {}" \
        "${SKILL}/references/skills.template.json"
}

@test "apply: takt-order skill is deployed with references, scripts and templates" {
    SKILL="${TESTHOME}/.claude/skills/takt-order"
    for f in references/design.md references/authoring.md references/kb.md \
             assets/README.md assets/playbook.md; do
        [ -f "${SKILL}/${f}" ]
    done
    # source にある scripts/ はすべて実行可能な形で配られること（~/.claude にだけ足して取り込み忘れたことがある）
    for src in "${REPO_ROOT}/home/dot_claude/skills/takt-order/scripts/"executable_*; do
        [ -x "${SKILL}/scripts/$(basename "${src#*/executable_}")" ]
    done
    # WF・facet・発注の記録は kb（非追跡）に置く。public なここには雛形しか配らない
    [ ! -d "${SKILL}/orders" ]
    [ ! -d "${SKILL}/workflows" ]
    # 実際の org・repo 名を混ぜない
    run grep -rniE 'hello-ai|auto_reserve' "${SKILL}"
    [ "$status" -ne 0 ]
}

@test "apply: pr-followup skill is deployed with its status script" {
    SKILL="${TESTHOME}/.claude/skills/pr-followup"
    [ -x "${SKILL}/scripts/pr-review-status.py" ]
    python3 -m py_compile "${SKILL}/scripts/pr-review-status.py"
    # 旧置き場から移したので、takt-order 側に取り残していないこと
    [ ! -e "${TESTHOME}/.claude/skills/takt-order/scripts/pr-review-status.py" ]
    grep -qF 'pr-followup' "${TESTHOME}/.claude/skills/takt-order/SKILL.md"
    # AI レビューの前に mutation-check を呼び、流し済みかをそのスクリプトで見ること
    grep -qF 'skills/mutation-check/scripts/kb.sh' "${SKILL}/SKILL.md"
    # i18n の bot 名は非追跡の設定に置く。実際の org・repo 名を混ぜない
    [ ! -e "${TESTHOME}/.claude/pr-followup.local.json" ]
    run grep -rniE 'hello-ai|auto_reserve' "${SKILL}" "${TESTHOME}/.claude/hooks/pr-followup.sh"
    [ "$status" -ne 0 ]
}

@test "apply: mutation-check skill is deployed with its scripts and no definitions" {
    SKILL="${TESTHOME}/.claude/skills/mutation-check"
    [ -f "${SKILL}/references/definition.md" ]
    [ -f "${SKILL}/assets/README.md" ]
    for src in "${REPO_ROOT}/home/dot_claude/skills/mutation-check/scripts/"executable_*; do
        [ -x "${SKILL}/scripts/$(basename "${src#*/executable_}")" ]
    done
    # 変異の定義と結果は kb（非追跡）に置く。業務のコードの断片なので public なここには配らない
    run find "${SKILL}" -name '*.json'
    [ -z "$output" ]
    grep -qF 'kb.sh' "${SKILL}/SKILL.md"
    # キャッシュは定義に tests があるときだけ効くので、定義を作る手順がそれを書かせること
    grep -qF '`tests`' "${SKILL}/SKILL.md"
    grep -qF -- '--no-cache' "${SKILL}/SKILL.md"
    # 実際の org・repo 名を混ぜない
    run grep -rniE 'hello-ai|auto_reserve' "${SKILL}"
    [ "$status" -ne 0 ]
}

@test "apply: comment-check skill is deployed with its script and no work repo names" {
    SKILL="${TESTHOME}/.claude/skills/comment-check"
    [ -x "${SKILL}/scripts/added_comments.py" ]
    # コメントを読ませる subagent の種類。会話を引き継ぐ fork にすると、issue や仕様を知った状態で読んでしまう
    grep -qF 'general-purpose' "${SKILL}/SKILL.md"
    # commit の前に止めるコメントの言い回しの表（patterns.tsv）は、業務リポジトリで測って育てるので
    # kb（非追跡）が持つ。スキルは場所を指すだけで、表そのものは配らない
    grep -qF 'checks/comments/patterns.tsv' "${SKILL}/SKILL.md"
    run find "${SKILL}" -name '*.tsv'
    [ -z "$output" ]
    # hook が呼び出しを探す名前と、スキルの名前がずれていないこと（ずれると PR を作れなくなる）
    grep -qF '"comment-check"' "${TESTHOME}/.claude/hooks/review-before-pr.sh"
    run grep -rniE 'hello-ai|auto_reserve' "${SKILL}"
    [ "$status" -ne 0 ]
}

@test "apply: multi-review skill is deployed with its script and the shell alias" {
    [ -x "${TESTHOME}/.claude/skills/multi-review/scripts/multi-review.sh" ]
    # ターミナルから呼ぶ alias が配備先のスクリプトを指していること
    grep -qF '~/.claude/skills/multi-review/scripts/multi-review.sh' "${TESTHOME}/.config/zsh/aliases.zsh"
}

@test "apply: parallel-impl skill is deployed with its script and no work repo names" {
    SKILL="${TESTHOME}/.claude/skills/parallel-impl"
    [ -x "${SKILL}/scripts/panes.zsh" ]
    # スクリプトは配備先の herdr-lib / hello-run を source する
    [ -f "${TESTHOME}/.config/zsh/herdr-lib.zsh" ]
    [ -f "${TESTHOME}/.config/zsh/hello-run.zsh" ]
    # 第三者検証の subagent は会話を引き継がない種類にする（main の判断に引きずられないため）
    grep -qF 'general-purpose' "${SKILL}/references/verify.md"
    # 子への指示の「してはいけないこと」に、マージと Ready for review への変更が載っている（人が最後に確かめる）
    grep -qF 'gh pr merge' "${SKILL}/references/child-prompt.md"
    grep -qF 'gh pr ready' "${SKILL}/references/child-prompt.md"
    run grep -rniE 'hello-ai|auto_reserve' "${SKILL}"
    [ "$status" -ne 0 ]
}

@test "apply: md-diff-preview mod is deployed as a plugin under skills" {
    MOD="${TESTHOME}/.claude/skills/md-diff-preview"
    # skills フォルダのプラグインとして読み込ませるので、manifest は .claude-plugin/ に要る
    # （chezmoi のソースで dot_ を付け忘れると claude-plugin/ になり、読み込まれない）
    grep -q '"name": "md-diff-preview"' "${MOD}/.claude-plugin/plugin.json"
    grep -qF './register.tsx' "${MOD}/hooks/hooks.json"
    [ -f "${MOD}/hooks/register.tsx" ]
    [ ! -e "${MOD}/claude-plugin" ]
    # README の表示例が指す画像が揃っていること
    for f in 1-create 2-add 3-change 4-delete; do
        [ -f "${MOD}/docs/${f}.png" ]
    done
}

@test "apply: writing-retro skill is deployed without the rules it writes" {
    SKILL="${TESTHOME}/.claude/skills/writing-retro"
    [ -x "${SKILL}/scripts/retro.sh" ]
    [ -f "${SKILL}/references/lexicon.txt" ]
    [ -f "${SKILL}/references/rules.template.md" ]
    # ルールは業務の指摘から作るので追跡しない。chezmoi が配ると、書き足したルールを
    # 次の apply で雛形に戻してしまう
    [ ! -e "${TESTHOME}/.claude/rules/writing.md" ]
    grep -qF '.claude/rules/writing.md' "${SKILL}/SKILL.md"
    grep -qF 'retro.sh init' "${SKILL}/SKILL.md"
    # 作業データ（ユーザーの発言の抜き出し）も非追跡
    [ ! -e "${TESTHOME}/.claude/writing-retro" ]
}

@test "apply: writing-retro runs daily from launchd" {
    [ -x "${TESTHOME}/.claude/skills/writing-retro/scripts/auto.sh" ]
    PLIST="${TESTHOME}/Library/LaunchAgents/com.kokikono.writing-retro.plist"
    [ -f "${PLIST}" ]
    plutil -lint "${PLIST}" >/dev/null
    # 配備先の auto.sh を指していて、テンプレートが展開済みであること
    # （homeDir はテスト用の HOME ではなく実行ユーザーのホームに展開される）
    grep -qE '<string>/.+/\.claude/skills/writing-retro/scripts/auto\.sh</string>' "${PLIST}"
    run grep -F '{{' "${PLIST}"
    [ "$status" -ne 0 ]
    # claude は Homebrew にあるので、launchd の素の PATH では見つからない
    grep -qF '/opt/homebrew/bin' "${PLIST}"
}

@test "apply: writing-retro skill leaks no workspace identifiers" {
    run grep -rniE 'hello-ai|helloincai|auto_reserve|gritinc|progrit|https?://|[0-9a-f]{32}' \
        "${TESTHOME}/.claude/skills/writing-retro"
    [ "$status" -ne 0 ]
}

@test "apply: ubiquitous-language skill is deployed with its references" {
    SKILL="${TESTHOME}/.claude/skills/ubiquitous-language"
    [ -f "${SKILL}/SKILL.md" ]
    [ -f "${SKILL}/references/schema.md" ]
    [ -f "${SKILL}/references/judgment.md" ]
    grep -q '^name: ubiquitous-language$' "${SKILL}/SKILL.md"
    grep -q '^description: ' "${SKILL}/SKILL.md"
    # 追記先の設定は追跡外。chezmoi が配ってしまっていないこと
    [ ! -e "${TESTHOME}/.claude/ubiquitous-language.local.json" ]
}

@test "apply: ubiquitous-language skill leaks no workspace identifiers" {
    # public リポジトリなので、社内の固有名詞・Notion の ID/URL が混入していないこと
    run grep -rniE 'gritinc|progrit|slack\.com/archives|app\.notion\.com|notion\.so|[0-9a-f]{32}' \
        "${TESTHOME}/.claude/skills/ubiquitous-language"
    [ "$status" -ne 0 ]
}

@test "apply: hello-search skill is deployed with its references" {
    SKILL="${TESTHOME}/.claude/skills/hello-search"
    [ -f "${SKILL}/references/sources.md" ]
    [ -f "${SKILL}/references/notion-memo.md" ]
    # 登録先の DB と org は追跡外の設定に置く。chezmoi が配ってしまっていないこと
    [ ! -e "${TESTHOME}/.claude/hello-search.local.json" ]
    grep -q 'hello-search.local.json' "${SKILL}/SKILL.md"
}

@test "apply: hello-search skill leaks no workspace identifiers" {
    # public リポジトリなので、社名・org/repo 名・Notion の ID/URL が混入していないこと
    run grep -rniE 'hello-ai|auto_reserve|slack\.com/archives|app\.notion\.com|notion\.so|[0-9a-f]{32}|[0-9a-f]{8}-[0-9a-f]{4}-' \
        "${TESTHOME}/.claude/skills/hello-search"
    [ "$status" -ne 0 ]
}

@test "apply: report-my-channel skill is deployed with its references" {
    SKILL="${TESTHOME}/.claude/skills/report-my-channel"
    for f in notion slack routine; do [ -f "${SKILL}/references/${f}.md" ]; done
    [ -x "${SKILL}/scripts/local-routine.sh" ]
    # 投稿先のチャンネル・ユーザー・DB は追跡外の設定に置く。chezmoi が配ってしまっていないこと
    [ ! -e "${TESTHOME}/.claude/report-my-channel.local.json" ]
    grep -q 'report-my-channel.local.json' "${SKILL}/SKILL.md"
    # 起動したセッションが消えても動くよう、セッション内の定期実行に頼らないこと
    grep -q 'CronCreate' "${SKILL}/references/routine.md"
}

@test "apply: report-my-channel skill leaks no workspace identifiers" {
    # public リポジトリなので、社名・Slack のチャンネル/ユーザー ID・Notion の ID/URL が混入していないこと
    SKILL="${TESTHOME}/.claude/skills/report-my-channel"
    run grep -rniE 'hello-ai|helloincai|auto_reserve|gritinc|progrit|slack\.com/archives|app\.notion\.com|notion\.so|[0-9a-f]{32}|[0-9a-f]{8}-[0-9a-f]{4}-' "${SKILL}"
    [ "$status" -ne 0 ]
    # Slack の ID は大文字なので、大小を区別して探す（区別しないと 16 進の語まで拾う）
    run grep -rnE '\b[CDGUW][0-9A-Z]{8,}\b' "${SKILL}"
    [ "$status" -ne 0 ]
}

@test "apply: hello-manual-test skill is deployed with its references" {
    SKILL="${TESTHOME}/.claude/skills/hello-manual-test"
    [ -f "${SKILL}/references/notion-page.md" ]
    # 起票先・触ってよい店舗・環境の URL は追跡外の設定に置く。chezmoi が配ってしまっていないこと
    [ ! -e "${TESTHOME}/.claude/hello-manual-test.local.json" ]
    grep -q 'hello-manual-test.local.json' "${SKILL}/SKILL.md"
    # 店舗名はスキルに書かず設定から引くこと
    grep -q 'test_stores' "${SKILL}/SKILL.md"
    # 起票先は他のスキルと共用の DB なので、再開判定を種別で絞っていること
    grep -qF "種別 = '動作確認'" "${SKILL}/SKILL.md"
}

@test "apply: hello-manual-test skill leaks no workspace identifiers" {
    # public リポジトリなので、社名・org/repo 名・Notion の ID/URL が混入していないこと
    run grep -rniE 'hello-ai|auto_reserve|slack\.com/archives|app\.notion\.com|notion\.so|[0-9a-f]{32}|[0-9a-f]{8}-[0-9a-f]{4}-' \
        "${TESTHOME}/.claude/skills/hello-manual-test"
    [ "$status" -ne 0 ]
}

@test "apply: hello-issue skill is deployed without its local config" {
    SKILL="${TESTHOME}/.claude/skills/hello-issue"
    # 起票先のリポジトリと Project は追跡外の設定に置く。chezmoi が配ってしまっていないこと
    [ ! -e "${TESTHOME}/.claude/hello-issue.local.json" ]
    grep -q 'hello-issue.local.json' "${SKILL}/SKILL.md"
    # アサインと Project の紐づけを手順に持っていること
    grep -q -- '--assignee @me' "${SKILL}/SKILL.md"
    grep -q 'gh project item-add' "${SKILL}/SKILL.md"
}

@test "apply: hello-issue skill leaks no workspace identifiers" {
    # public リポジトリなので、社名・org/repo 名・Project 名・Slack の URL が混入していないこと
    run grep -rniE 'hello-ai|auto_reserve|autoreserve|slack\.com/archives|app\.notion\.com|notion\.so|[0-9a-f]{32}|[0-9a-f]{8}-[0-9a-f]{4}-' \
        "${TESTHOME}/.claude/skills/hello-issue"
    [ "$status" -ne 0 ]
}

@test "apply: external skills are left to skills-lock.json, not deployed" {
    # 外部スキルは install/macos/skills.sh が `npx skills add` で入れるので
    # chezmoi は本体も symlink も配置しないこと
    [ ! -e "${TESTHOME}/.agents/skills" ]
    for s in agent-browser design-doc-mermaid grill-me humanizer-ja show-me herdr; do
        [ ! -e "${TESTHOME}/.claude/skills/${s}" ]
    done
}

@test "apply: ghostty config is deployed and pins the window" {
    CFG="${TESTHOME}/.config/ghostty/config"
    [ -f "${CFG}" ]
    # WM を入れない方針なので、位置とサイズは端末自身が持つ。どれか欠けると毎回置き直しになる。
    grep -q '^window-position-x = 0$' "${CFG}"
    grep -q '^window-position-y = 0$' "${CFG}"
    grep -qE '^window-width = [0-9]+$' "${CFG}"
    grep -qE '^window-height = [0-9]+$' "${CFG}"
    # 保存状態を復元されると上の指定が無視される
    grep -q '^window-save-state = never$' "${CFG}"
    # herdr の prefix/alt 系が死ぬので option は alt として通すこと
    grep -q '^macos-option-as-alt = true$' "${CFG}"
}

@test "apply: ghostty config declares a font that the Brewfile installs" {
    FAMILY="$(grep '^font-family = ' "${TESTHOME}/.config/ghostty/config" | cut -d'"' -f2)"
    [ -n "${FAMILY}" ]
    # JetBrainsMono Nerd Font -> font-jetbrains-mono-nerd-font
    SLUG="font-$(echo "${FAMILY}" | tr 'A-Z' 'a-z' | tr -d ' ' \
        | command sed -E 's/mono/-mono-/; s/nerdfont/nerd-font/')"
    grep -q "cask \"${SLUG}\"" "${REPO_ROOT}/Brewfile"
}

@test "apply: helix config is deployed as valid toml" {
    CFG="${TESTHOME}/.config/helix/config.toml"
    [ -f "${CFG}" ]
    python3 -c "import tomllib,sys; tomllib.load(open(sys.argv[1],'rb'))" "${CFG}"
    # 隠しディレクトリ（.github/ .claude/）がピッカーに出ないと、このリポジトリでは使い物にならない
    python3 -c "
import tomllib, sys
cfg = tomllib.load(open(sys.argv[1], 'rb'))
assert cfg['editor']['file-picker']['hidden'] is False, cfg['editor']['file-picker']
" "${CFG}"
}

@test "apply: EDITOR points at helix everywhere it is defaulted" {
    grep -q '^export EDITOR=hx$' "${TESTHOME}/.config/zsh/options.zsh"
    # プラグインは zsh -l で起動し ~/.zshrc を読まないので、自前の既定を持っている。
    # ここが vim のままだと、ピッカーの p だけ別のエディタが開く。
    grep -q 'EDITOR:-hx' "${TESTHOME}/.config/herdr/plugins/hello-run/pick.zsh"
}

@test "apply: herdr binds an editor and a lazygit command" {
    run python3 -c "
import sys, tomllib
cfg = tomllib.load(open(sys.argv[1], 'rb'))
cmds = {k['key']: k for k in cfg['keys']['command']}

ed = cmds['prefix+shift+e']
# type = 'pane' は終了で閉じる一時ズームペイン。shell にすると detach して何も出ない。
assert ed['type'] == 'pane', ed
assert ed['command'].startswith('hx'), ed

lg = cmds['prefix+shift+g']
assert lg['type'] == 'popup', lg
assert lg['command'] == 'lazygit', lg
" "${TESTHOME}/.config/herdr/config.toml"
    [ "$status" -eq 0 ]
}

@test "apply: hello-run prompt asks claude to pull the spec from Notion" {
    # GitHub <-> Notion の往復を減らすのが目的。ここが消えると手で開きに行く運用に戻る。
    grep -q 'Notion' "${TESTHOME}/.config/hello-run/prompt.md"
}

@test "apply: kb autosave script and its launchd agent are deployed" {
    [ -x "${TESTHOME}/.config/kb/autosave.sh" ]
    PLIST="${TESTHOME}/Library/LaunchAgents/com.kokikono.kb-autosave.plist"
    [ -f "${PLIST}" ]
    if command -v plutil >/dev/null 2>&1; then plutil -lint "${PLIST}" >/dev/null; fi
    grep -q '<integer>600</integer>' "${PLIST}"
    grep -q '/.config/kb/autosave.sh</string>' "${PLIST}"
}

@test "apply: review-insights skill and its daily launchd agent are deployed" {
    SKILL="${TESTHOME}/.claude/skills/review-insights"
    [ -f "${SKILL}/SKILL.md" ]
    [ -f "${SKILL}/references/classify.md" ]
    for s in daily fetch-comments state stack check; do
        [ -x "${SKILL}/scripts/${s}.sh" ]
    done
    [ -x "${SKILL}/scripts/paths.py" ]
    for f in review-classify.yaml review-promote.yaml review-check.yaml runtime.yaml; do
        [ -f "${SKILL}/takt/${f}" ]
    done
    PLIST="${TESTHOME}/Library/LaunchAgents/com.kokikono.review-insights.plist"
    [ -f "${PLIST}" ]
    if command -v plutil >/dev/null 2>&1; then plutil -lint "${PLIST}" >/dev/null; fi
    grep -q '/.claude/skills/review-insights/scripts/daily.sh</string>' "${PLIST}"
    # 対象リポジトリの一覧と backlog は勤務先の情報なので配らない
    [ ! -e "${TESTHOME}/.claude/review-insights" ]
    run grep -rniE 'hello-ai|auto_reserve|ai\.hello|otochang' "${SKILL}" "${PLIST}"
    [ "$status" -ne 0 ]
}

@test "apply: hello-run kb templates are deployed" {
    grep -q '{{issue_url}}' "${TESTHOME}/.config/hello-run/kb-readme.md"
    grep -q '{{kb_readme}}' "${TESTHOME}/.config/hello-run/prompt-kb.md"
    grep -q 'config/hello-run/kb-readme.md' "${TESTHOME}/.config/zsh/hello-run.zsh"
    grep -q 'config/hello-run/prompt-kb.md' "${TESTHOME}/.config/zsh/hello-run.zsh"
}

@test "apply: gh extensions have a restore path" {
    [ -f "${REPO_ROOT}/install/macos/gh-extensions.txt" ]
    # チェーンに繋がっていないと chezmoi apply で走らない
    grep -q 'macos/gh.sh' "${REPO_ROOT}/home/.chezmoiscripts/run_onchange_install.sh.tmpl"
}

@test "apply: attachment skills upload via gh's built-in --attach" {
    # 放っておくと GitHub Releases に画像を上げて本文からリンクする。標準の --attach に揃える
    for s in github-attach pr-screenshot; do
        grep -q -- '--attach' "${TESTHOME}/.claude/skills/${s}/SKILL.md"
        run grep -qE '^ *gh attach |--url-only|playwright-cli' "${TESTHOME}/.claude/skills/${s}/SKILL.md"
        [ "$status" -ne 0 ]
    done
    # <img src> は --attach が置換しないので、表の画像は Markdown 記法で書く
    run grep -qE '\| <img ' "${TESTHOME}/.claude/skills/pr-screenshot/SKILL.md"
    [ "$status" -ne 0 ]
    [ ! -e "${TESTHOME}/.claude/skills/pr-screenshot/scripts/ensure-gh-attach-patch.sh" ]
}

@test "apply: app configs are deployed" {
    [ -f "${TESTHOME}/.config/karabiner/karabiner.json" ]
    python3 -c "import json,sys; json.load(open(sys.argv[1]))" "${TESTHOME}/.config/karabiner/karabiner.json"
    [ -f "${TESTHOME}/.config/wezterm/wezterm.lua" ]
    [ -f "${TESTHOME}/.config/zed/settings.json" ]
    [ -f "${TESTHOME}/.config/zed/AGENTS.md" ]
    [ -f "${TESTHOME}/.config/herdr/config.toml" ]
    [ -f "${TESTHOME}/.config/gh/config.yml" ]
    [ -f "${TESTHOME}/.config/git/ignore" ]
    [ -f "${TESTHOME}/.codex/config.toml" ]
    [ -f "${TESTHOME}/.codex/AGENTS.md" ]
    [ -f "${TESTHOME}/.gemini/settings.json" ]
    [ -f "${TESTHOME}/.cursor/skills-cursor/create-skill/SKILL.md" ]
}

@test "apply: codex config carries no machine-local trust state" {
    # [projects.*] / [hooks.state] は新マシンで無意味なので持ち込まないこと
    run grep -E '^\[(projects\.|hooks\.state)' "${TESTHOME}/.codex/config.toml"
    [ "$status" -ne 0 ]
}

@test "apply: zprofile and zshenv are deployed" {
    [ -f "${TESTHOME}/.zprofile" ]
    grep -q "brew shellenv" "${TESTHOME}/.zprofile"
    [ -f "${TESTHOME}/.zshenv" ]
}

@test "source tree contains no credentials" {
    # public リポジトリなのでトークン・秘密鍵が混入していないこと
    run grep -rIniE '(gho_|ghp_|ghu_|ghs_|github_pat_|npm_[A-Za-z0-9]{30}|sk-[A-Za-z0-9]{20}|AKIA[0-9A-Z]{16}|xox[baprs]-|-----BEGIN [A-Z ]*PRIVATE KEY|AIza[0-9A-Za-z_-]{30})' \
        "${REPO_ROOT}/home"
    [ "$status" -ne 0 ]
}
