#!/usr/bin/env zsh
# parallel-impl の子ペインを起動し、状態を一覧にする。計画（state.json の prs）は main の claude が書き、
# このスクリプトはペインと worktree の欄（pane / worktree / base / status / last_msg / stale）だけを書く。
#
#   panes.zsh spawn  <state.json> <id> <指示ファイル>   worktree を切り、ペインを割って claude を起動し、指示ファイルを読ませる
#   panes.zsh status <state.json>                        PR ごとの状態を 1 行 1 JSON で出す
#   panes.zsh read   <state.json> <id> [<行数>]          子ペインの画面
#   panes.zsh keys   <state.json> <id> <key>...          子ペインでキーを押す（ダイアログへの応答）
#   panes.zsh send   <state.json> <id> <text>            入力待ちの子に文を送る
#
# herdr の TUI と app の差は herdr-lib.zsh、worktree の既定ブランチの判定は hello-run.zsh のものを使う。

emulate -L zsh
setopt pipefail

zdir=${PARALLEL_IMPL_ZSH_DIR:-$HOME/.config/zsh}
source "$zdir/herdr-lib.zsh" || exit 1
source "$zdir/hello-run.zsh" || exit 1

pi_die() { print -ru2 -- "parallel-impl: $*"; exit 1 }

# st_update <state.json> <jq の式> [jq の引数...] : state.json を書き換える。
# 途中で落ちても壊れたファイルを残さないよう、隣に書いてから置き換える。
st_update() {
  local file=$1 filter=$2; shift 2
  local tmp="$file.tmp.$$"
  jq "$@" "$filter" "$file" >"$tmp" && mv -f "$tmp" "$file" || { rm -f "$tmp"; return 1 }
}

st_get() { jq -r --arg id "$2" ".prs[] | select(.id == \$id) | $3 // empty" "$1" }

pane_of() {
  local pane
  pane=$(st_get "$1" "$2" .pane)
  [[ -n $pane ]] || pi_die "$2 のペインがありません（spawn の前か、id の誤り）"
  print -r -- "$pane"
}

# base_of <state.json> <id> <repo> → worktree を切る元。
# 明示の base が無ければ、同じリポジトリの依存先の push 済みのブランチ（積み上げる PR）、それも無ければ origin/<既定>。
# 依存先のローカルのブランチは worktree を切った直後から在り、まだ何も積んでいないことがあるので見ない。
# 別のリポジトリへの依存（BE の後に FE など）は順番の制約でしかないので、既定ブランチから切る。
base_of() {
  local file=$1 id=$2 repo=$3 base dep
  base=$(st_get "$file" "$id" .base)
  [[ -n $base ]] && { print -r -- "$base"; return }
  dep=$(jq -r --arg id "$id" --arg repo "$repo" '
    (.prs | map({key: .id, value: .}) | from_entries) as $by
    | .prs[] | select(.id == $id) | .depends_on // [] | map($by[.]) | map(select(.repo == $repo))
    | last | .branch // empty' "$file")
  if [[ -n $dep ]]; then
    git -C "$repo" fetch --prune origin >&2 || pi_die "fetch に失敗しました: $repo"
    git -C "$repo" rev-parse --verify --quiet "origin/$dep" >/dev/null \
      || pi_die "依存先のブランチ $dep がまだ push されていません（依存先の PR を先に進める）"
    print -r -- "origin/$dep"
    return
  fi
  local def
  def=$(__hr_default_branch "$repo") || pi_die "既定ブランチを特定できません: $repo"
  print -r -- "origin/$def"
}

cmd_spawn() {
  local file=$1 id=$2 prompt=$3
  [[ -f $file ]] || pi_die "state.json がありません: $file"
  [[ -f $prompt ]] || pi_die "指示ファイルがありません: $prompt"
  [[ -n $(st_get "$file" "$id" .id) ]] || pi_die "計画に $id がありません"
  [[ -z $(st_get "$file" "$id" .pane) ]] || pi_die "$id は起動済みです"
  local hz_err
  hz_err=$(__hz_require 2>&1) || pi_die "$hz_err"

  local repo branch slug sdir wtdir base
  repo=$(st_get "$file" "$id" .repo)
  branch=$(st_get "$file" "$id" .branch)
  slug=$(st_get "$file" "$id" .slug)
  sdir=$(jq -r '.session_dir // empty' "$file")
  [[ -n $repo && -n $branch && -n $slug && -n $sdir ]] \
    || pi_die "$id に repo / branch / slug、state に session_dir が要ります"
  wtdir="$sdir/${repo:t}-$slug"

  base=$(base_of "$file" "$id" "$repo") || exit 1
  __hr_make_worktree "$repo" "$sdir" "$branch" "$wtdir" "$base" \
    || pi_die "worktree を作れません: $branch（base: $base）"

  # 最初の子は main の右に、以降は直前の子を下に割る（main は左に広く残す）
  local main tail target direction=down pane
  main=$(jq -r '.main_pane // empty' "$file")
  if [[ -z $main ]]; then
    main=$(__hz_current_pane) || pi_die "main のペインを特定できません"
    st_update "$file" '.main_pane = $p' --arg p "$main" || pi_die "state.json を更新できません"
  fi
  tail=$(jq -r '.layout_tail // empty' "$file")
  target=${tail:-$main}
  [[ -z $tail ]] && direction=right
  pane=$(__hz_split_pane "$target" "$direction" "$wtdir") || pi_die "ペインを割れません"
  __hz_rename_pane "$pane" "$id"
  st_update "$file" '.layout_tail = $p | (.prs[] | select(.id == $id)) |= (
      .pane = $p | .worktree = $w | .base = $b | .status = "running" | .last_msg = "" | .stale = 0)' \
    --arg id "$id" --arg p "$pane" --arg w "$wtdir" --arg b "$base" \
    || pi_die "state.json を更新できません（ペイン $pane は作成済み）"

  # TUI では agent のラベルが herdr 全体で一意である必要があるので、セッションの名前を前に付ける
  local label="pi-${sdir:t}-$id"
  __hz_start_claude "$label" "$pane" || pi_die "claude を起動できません（ペイン $pane は作成済み）"
  local text="parallel-impl の子として PR を 1 つ実装します。最初に ${prompt:a} を読み、その指示に従ってください。"
  if ! HELLO_RUN_READY_TIMEOUT=${PARALLEL_IMPL_READY_TIMEOUT:-30000} __hz_prompt_agent "$label" "$pane" "$text"; then
    # 何のダイアログかを読んで応答するのは main の claude に任せる
    print -r -- "blocked $pane"
    return 3
  fi
  print -r -- "started $pane"
}

cmd_status() {
  local file=$1 id pane last stale seen state msg marker
  [[ -f $file ]] || pi_die "state.json がありません: $file"
  # 途中で落ちたときに一部の PR だけ更新された state.json を残さないよう、書き換えは最後に 1 回にまとめる
  local -a rows
  # 区切りは US（\x1f）。zsh はタブ 1 文字の IFS を空白として扱い、空の欄を詰めてしまう
  while IFS=$'\x1f' read -r id pane last stale seen; do
    state="" msg="" marker=""
    if [[ -n $pane ]]; then
      IFS=$'\t' read -r state msg < <(__hz_pane_status "$pane")
      state=${state:-none}
      # 印の書式は references/child-prompt.md が子に指示している（変えたらこの正規表現も直す）。
      # 子は区切りで最後に 1 行だけ印を出すので、画面の最後の印を拾う。
      # 子がその雛形の例文（DONE <PR の URL>）を画面に写しただけのものは拾わない
      marker=$(__hz_read_pane "$pane" 60 \
                 | grep -oE 'PARALLEL-IMPL: (DONE https://[^[:space:]]+|NEED-HUMAN [^<[:space:]].*)' | tail -n 1)
      # 一度返した印は、子の画面から流れ出るまで残っている。同じ印を毎 tick 返さないよう、前回の印と同じなら返さない。
      # 画面から消えたら忘れ、子が同じ印をもう一度出したときは新しい印として返す
      if [[ -z $marker ]]; then
        seen=""
      elif [[ $marker == "$seen" ]]; then
        marker=""
      else
        seen=$marker
      fi
      if [[ $state == working && -n $msg && $msg == "$last" ]]; then
        stale=$(( ${stale:-0} + 1 ))
      else
        stale=0
      fi
    fi
    rows+=("$(jq -cn --arg id "$id" --arg pane "$pane" --arg state "$state" --arg msg "$msg" \
                --arg marker "$marker" --arg seen "$seen" --argjson stale "${stale:-0}" \
                '{id: $id, has_pane: ($pane != ""), state: $state, msg: $msg, marker: $marker, seen: $seen,
                  stale: $stale}')")
  done < <(jq -r '.prs[] | [.id, .pane // "", .last_msg // "", (.stale // 0), .seen_marker // ""] | join("\u001f")' "$file")

  local live
  live=$(print -rl -- "${rows[@]}" | jq -sc '.')
  st_update "$file" '
    ($live | map(select(.has_pane)) | map({key: .id, value: .}) | from_entries) as $by
    | .prs |= map(if $by[.id] then .last_msg = $by[.id].msg | .stale = $by[.id].stale | .seen_marker = $by[.id].seen else . end)' \
    --argjson live "$live" || pi_die "state.json を更新できません"
  jq -c --argjson live "$live" '
    ($live | map({key: .id, value: .}) | from_entries) as $by
    | .prs[] | $by[.id] as $r
    | {id, title, status, depends_on: (.depends_on // []), pane, pr_url, stale: (.stale // 0),
       state: $r.state, msg: $r.msg, marker: $r.marker}' "$file"
}

sub=${1:-}
(( $# )) && shift
case $sub in
  spawn)  (( $# == 3 )) || pi_die "使い方: spawn <state.json> <id> <指示ファイル>"; cmd_spawn "$@" ;;
  status) (( $# == 1 )) || pi_die "使い方: status <state.json>"; cmd_status "$1" ;;
  read)   (( $# >= 2 )) || pi_die "使い方: read <state.json> <id> [<行数>]"
          __hz_read_pane "$(pane_of "$1" "$2")" "${3:-80}" ;;
  keys)   (( $# >= 3 )) || pi_die "使い方: keys <state.json> <id> <key>..."
          pane=$(pane_of "$1" "$2"); shift 2; __hz_send_keys "$pane" "$@" ;;
  send)   (( $# == 3 )) || pi_die "使い方: send <state.json> <id> <text>"
          __hz_send_text "$(pane_of "$1" "$2")" "$3" ;;
  *) pi_die "サブコマンド: spawn / status / read / keys / send" ;;
esac
