#!/usr/bin/env bats
# parallel-impl スキルの panes.zsh（子ペインの起動と状態の一覧）。Herdr.app（herdr-app と hc）と wt をスタブする。

load ../test_helper

SCRIPT="home/dot_claude/skills/parallel-impl/scripts/executable_panes.zsh"

setup() {
    command -v zsh >/dev/null 2>&1 || skip "zsh not installed"
    command -v jq >/dev/null 2>&1 || skip "jq not installed"
    PANES="${REPO_ROOT}/${SCRIPT}"
    STUB="${BATS_TEST_TMPDIR}/bin"
    CALLS="${BATS_TEST_TMPDIR}/calls"
    SDIR="${BATS_TEST_TMPDIR}/session"
    STATE="${SDIR}/.parallel-impl/state.json"
    mkdir -p "${STUB}" "${SDIR}/.parallel-impl/prompts"
    : >"${CALLS}"
    echo "指示" >"${SDIR}/.parallel-impl/prompts/p1.md"
    make_repo be
    make_repo fe
    stub_app
    stub_wt
}

# origin（bare）を持つリポジトリを ${SDIR}/<name> に作る。既定ブランチは main
make_repo() {
    local name=$1
    git init -q --bare -b main "${BATS_TEST_TMPDIR}/${name}.git"
    git clone -q "${BATS_TEST_TMPDIR}/${name}.git" "${SDIR}/${name}" 2>/dev/null
    git -C "${SDIR}/${name}" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
    git -C "${SDIR}/${name}" push -q origin main
    git -C "${SDIR}/${name}" remote set-head origin main
}

# main のペイン p1（ターミナル t1）と、割ると出てくる p9（t9）を持つ app を装う。
# hc get が返す状態と一言は ${BATS_TEST_TMPDIR}/state / msg、hc read の画面は screen で変えられる。
stub_app() {
    echo idle >"${BATS_TEST_TMPDIR}/state"
    : >"${BATS_TEST_TMPDIR}/msg"
    : >"${BATS_TEST_TMPDIR}/screen"
    cat >"${STUB}/herdr-app" <<EOF
#!/usr/bin/env bash
echo "herdr-app \$*" >>"${CALLS}"
case "\$1" in
  ls) echo '{"spaces":[{"id":"s1","active":true,"tabs":[{"id":"tb1","name":"issue-1","terminals":[
         {"terminal":"t1","pane":"p1"},{"terminal":"t9","pane":"p9"}]}]}]}' ;;
  do)
    case "\$2" in
      pane.split) echo '{"pane":"p9","terminal":"t9"}' ;;
      *) echo '{"ok":true}' ;;
    esac ;;
esac
EOF
    cat >"${STUB}/hc" <<EOF
#!/usr/bin/env bash
echo "hc \$*" >>"${CALLS}"
case "\$1" in
  get) jq -n --arg s "\$(cat "${BATS_TEST_TMPDIR}/state")" --arg m "\$(cat "${BATS_TEST_TMPDIR}/msg")" \
         '{status: {app: "claude-code", state: \$s, msg: \$m}, foreground: {name: "claude"}}' ;;
  read) cat "${BATS_TEST_TMPDIR}/screen" ;;
esac
EOF
    chmod +x "${STUB}/herdr-app" "${STUB}/hc"
}

# worktree-path の設定値の場所にディレクトリを作るだけの wt
stub_wt() {
    cat >"${STUB}/wt" <<EOF
#!/usr/bin/env bash
echo "wt \$*" >>"${CALLS}"
for a in "\$@"; do
  case "\$a" in worktree-path=*) d=\${a#worktree-path=}; d=\${d//\\"/}; mkdir -p "\$d" ;; esac
done
EOF
    chmod +x "${STUB}/wt"
}

write_state() {
    cat >"${STATE}" <<EOF
{"issue": "https://github.com/o/r/issues/1", "session_dir": "${SDIR}", "prs": [$1]}
EOF
}

pr() { # id repo slug branch depends_on(JSON)
    echo "{\"id\":\"$1\",\"title\":\"t-$1\",\"repo\":\"${SDIR}/$2\",\"slug\":\"$3\",\"branch\":\"$4\",\"depends_on\":${5:-[]},\"status\":\"planned\"}"
}

panes() {
    run env PATH="${STUB}:${PATH}" HC_TERMINAL_ID=t1 PARALLEL_IMPL_ZSH_DIR="${REPO_ROOT}/home/dot_config/zsh" \
        PARALLEL_IMPL_READY_TIMEOUT=1000 zsh "${PANES}" "$@"
}

field() { jq -r --arg id "$1" ".prs[] | select(.id == \$id) | $2" "${STATE}"; }

@test "panes.zsh: valid zsh syntax" {
    run zsh -n "${PANES}"
    [ "$status" -eq 0 ]
}

@test "spawn: cuts the worktree from origin's default branch and starts claude beside main" {
    write_state "$(pr p1 be score feat/score)"
    panes spawn "${STATE}" p1 "${SDIR}/.parallel-impl/prompts/p1.md"
    [ "$status" -eq 0 ]
    [ "$output" = "started p9" ]
    # worktree は <セッション>/<repo>-<slug>
    grep -q -- "worktree-path=\"${SDIR}/be-score\"" "${CALLS}"
    grep -q -- 'switch --no-cd --create feat/score --base origin/main' "${CALLS}"
    # 最初の子は main の右
    grep -q -- 'do pane.split --direction right --pane p1' "${CALLS}"
    grep -q -- 'do pane.rename --pane p9 --name p1' "${CALLS}"
    grep -qx -- 'hc send t9 claude' "${CALLS}"
    # 指示は本文ではなくファイルの場所を送る
    grep -q -- "hc send t9 .*${SDIR}/.parallel-impl/prompts/p1.md" "${CALLS}"
    [ "$(field p1 .pane)" = "p9" ]
    [ "$(field p1 .status)" = "running" ]
    [ "$(field p1 .worktree)" = "${SDIR}/be-score" ]
    [ "$(jq -r .main_pane "${STATE}")" = "p1" ]
    [ "$(jq -r .layout_tail "${STATE}")" = "p9" ]
}

@test "spawn: stacks on a same-repo dependency's pushed branch and splits below the last child" {
    git -C "${SDIR}/be" push -q origin main:feat/api
    write_state "$(pr p0 be api feat/api), $(pr p1 be score feat/score '["p0"]')"
    jq '.main_pane = "p1" | .layout_tail = "p5"' "${STATE}" >"${STATE}.n" && mv "${STATE}.n" "${STATE}"
    panes spawn "${STATE}" p1 "${SDIR}/.parallel-impl/prompts/p1.md"
    [ "$status" -eq 0 ]
    grep -q -- '--create feat/score --base origin/feat/api' "${CALLS}"
    grep -q -- 'do pane.split --direction down --pane p5' "${CALLS}"
}

@test "spawn: a dependency in another repo only orders the work and keeps the default base" {
    write_state "$(pr p0 be api feat/api), $(pr p1 fe screen feat/screen '["p0"]')"
    panes spawn "${STATE}" p1 "${SDIR}/.parallel-impl/prompts/p1.md"
    [ "$status" -eq 0 ]
    grep -q -- '--create feat/screen --base origin/main' "${CALLS}"
}

@test "spawn: refuses when a same-repo dependency has not pushed its branch yet" {
    # 依存先の worktree を切った直後は、ローカルにだけブランチがある
    git -C "${SDIR}/be" branch feat/api
    write_state "$(pr p0 be api feat/api), $(pr p1 be score feat/score '["p0"]')"
    panes spawn "${STATE}" p1 "${SDIR}/.parallel-impl/prompts/p1.md"
    [ "$status" -ne 0 ]
    [ "$(field p1 .status)" = "planned" ]
    run grep -q 'pane.split' "${CALLS}"
    [ "$status" -ne 0 ]
}

@test "spawn: exits 3 and reports the pane when the child is stuck at a dialog" {
    echo blocked >"${BATS_TEST_TMPDIR}/state"
    write_state "$(pr p1 be score feat/score)"
    panes spawn "${STATE}" p1 "${SDIR}/.parallel-impl/prompts/p1.md"
    [ "$status" -eq 3 ]
    [ "$output" = "blocked p9" ]
    # ペインは作られているので、二重に起動しないよう記録は残す
    [ "$(field p1 .pane)" = "p9" ]
}

@test "status: picks the child's last real marker, not the template's example" {
    write_state "$(pr p1 be score feat/score)"
    jq '(.prs[0]) |= (.pane = "p9" | .status = "running")' "${STATE}" >"${STATE}.n" && mv "${STATE}.n" "${STATE}"
    echo done >"${BATS_TEST_TMPDIR}/state"
    # 例文が本物の印より後ろに出ても、例文のほうを拾わないこと
    printf '%s\n' 'PARALLEL-IMPL: DONE https://github.com/o/r/pull/7' \
        'PARALLEL-IMPL: DONE <PR の URL>' 'PARALLEL-IMPL: NEED-HUMAN <何が起きたか>' 'ok' \
        >"${BATS_TEST_TMPDIR}/screen"
    panes status "${STATE}"
    [ "$status" -eq 0 ]
    [ "$(jq -r .marker <<<"$output")" = "PARALLEL-IMPL: DONE https://github.com/o/r/pull/7" ]
    [ "$(jq -r .state <<<"$output")" = "done" ]
}

@test "status: reports a marker once, then again only when a new one appears" {
    write_state "$(pr p1 be score feat/score)"
    jq '(.prs[0]) |= (.pane = "p9" | .status = "running")' "${STATE}" >"${STATE}.n" && mv "${STATE}.n" "${STATE}"
    echo idle >"${BATS_TEST_TMPDIR}/state"
    echo 'PARALLEL-IMPL: NEED-HUMAN スキーマの変更が要る' >"${BATS_TEST_TMPDIR}/screen"
    panes status "${STATE}"
    [ "$(jq -r .marker <<<"$output")" = "PARALLEL-IMPL: NEED-HUMAN スキーマの変更が要る" ]
    # 人が答えた後も、古い印は画面に残っている
    panes status "${STATE}"
    [ "$(jq -r .marker <<<"$output")" = "" ]
    printf '%s\n' 'PARALLEL-IMPL: NEED-HUMAN スキーマの変更が要る' 'PARALLEL-IMPL: DONE https://github.com/o/r/pull/7' \
        >"${BATS_TEST_TMPDIR}/screen"
    panes status "${STATE}"
    [ "$(jq -r .marker <<<"$output")" = "PARALLEL-IMPL: DONE https://github.com/o/r/pull/7" ]
    # 印が画面から消えた後に同じ印がまた出たら、新しい印として返す
    : >"${BATS_TEST_TMPDIR}/screen"
    panes status "${STATE}"
    echo 'PARALLEL-IMPL: DONE https://github.com/o/r/pull/7' >"${BATS_TEST_TMPDIR}/screen"
    panes status "${STATE}"
    [ "$(jq -r .marker <<<"$output")" = "PARALLEL-IMPL: DONE https://github.com/o/r/pull/7" ]
}

@test "status: counts ticks a working child keeps the same message, resets when it changes" {
    write_state "$(pr p1 be score feat/score), $(pr p2 fe screen feat/screen)"
    jq '(.prs[0]) |= (.pane = "p9" | .status = "running")' "${STATE}" >"${STATE}.n" && mv "${STATE}.n" "${STATE}"
    echo working >"${BATS_TEST_TMPDIR}/state"
    echo "テスト実行中" >"${BATS_TEST_TMPDIR}/msg"
    panes status "${STATE}"
    panes status "${STATE}"
    panes status "${STATE}"
    [ "$(field p1 .stale)" = "2" ]
    # 起動前の PR も一覧には出る。ペインが無いので状態も空で、後ろの欄がペインの欄にずれ込まない
    [ "$(echo "$output" | jq -r 'select(.id == "p2") | .status')" = "planned" ]
    [ "$(echo "$output" | jq -r 'select(.id == "p2") | .state')" = "" ]
    [ "$(field p2 .stale)" = "null" ]
    echo "commit 中" >"${BATS_TEST_TMPDIR}/msg"
    panes status "${STATE}"
    [ "$(field p1 .stale)" = "0" ]
}

@test "keys / send: reach the child's terminal by PR id" {
    write_state "$(pr p1 be score feat/score)"
    jq '(.prs[0]) |= (.pane = "p9")' "${STATE}" >"${STATE}.n" && mv "${STATE}.n" "${STATE}"
    panes keys "${STATE}" p1 esc
    [ "$status" -eq 0 ]
    grep -qx -- 'hc keys t9 esc' "${CALLS}"
    panes send "${STATE}" p1 "質問への回答: A"
    [ "$status" -eq 0 ]
    grep -qx -- 'hc send t9 質問への回答: A' "${CALLS}"
    # 起動前の PR にはペインが無い
    write_state "$(pr p1 be score feat/score)"
    panes keys "${STATE}" p1 esc
    [ "$status" -ne 0 ]
}
