---
name: parallel-impl
description: 1 つの issue を複数の PR に分けて並列に実装する。main ペインで分割計画を出し、承認されたら PR ごとに worktree を切って同じタブに herdr のペインを割り、子の claude に実装から Draft PR・pr-followup までを任せる。main は 5 分ごとに各ペインを見て、子の質問（AskUserQuestion）や権限確認に代わりに答え、止まっていれば指示を出す。前提が覆る判断（セキュリティ・UI/UX・性能・要求のずれ、PdM の確認が要るもの）は人に聞き、軽微な判断は subagent に Slack・Notion・過去の PR を調べさせて第三者検証してから進める。マージと Ready for review は人がする。「並列で実装して」「PR を分けて同時に進めて」「ペインを分けて実装させて」「parallel-impl」「分割実装」「子ペインを監視して」などと言われたときに使う。issue を複数の PR に分けて進める話が出たら、スキル名を言われなくても提案すること。PR 1 本で済む実装や、takt に流すなら takt-order を使う。
argument-hint: "[issue の URL | tick <state.json> | status <state.json>]"
---

# parallel-impl

1 つの issue を複数の PR に分け、PR ごとに herdr のペインを割って子の claude に並列で実装させる。
このスキルを読んでいる自分は **main**（監視役）で、自分ではコードを書かない。役目は 4 つ。

1. 分割計画を出して承認を得る
2. PR ごとに worktree とペインを用意して子を起動する
3. 5 分ごとに子を見て、質問に答え、止まっていれば指示を出す
4. 全部の Draft PR がそろったら、人が見るべきものをまとめて報告する

**マージと Ready for review への変更はしない**（子にもさせない）。人が最後に確かめるためで、
このスキルの到達点は「pr-followup を終えた Draft PR がそろっている」状態まで。

## 前提

- herdr の中で動いていること（TUI なら `HERDR_ENV=1`、Herdr.app なら `HC_TERMINAL_ID`）。`wt`・`gh`・`jq` が要る
- main ペインの cwd は hello-run のセッションディレクトリ（`<root>/.sessions/issue-<N>/`）を想定する。
  ここに各リポジトリの worktree があり、PR 用の worktree も `<セッション>/<repo>-<slug>` に並べる
- ペインの操作はすべて `~/.claude/skills/parallel-impl/scripts/panes.zsh` を通す（以下 `panes.zsh`）。
  herdr の TUI と app の違いはこのスクリプトが吸収するので、`herdr` や `hc` を直接叩かない

## 置き場

`<セッション>/.parallel-impl/` に置く。worktree の外なので git を汚さない。

| ファイル | 中身 | 書く人 |
|---|---|---|
| `state.json` | 計画（PR の一覧と依存）と、ペイン・worktree・状態 | 計画は main、ペインの欄は `panes.zsh` |
| `plan.md` | 承認された計画（人が読む形） | main |
| `prompts/<id>.md` | 子への指示 | main |
| `decisions.md` | main が子の代わりに決めたことと、その検証結果 | main |

`state.json` の形:

```json
{
  "issue": "https://github.com/<owner>/<repo>/issues/<N>",
  "session_dir": "/abs/path/.sessions/issue-<N>",
  "prs": [
    {"id": "p1", "title": "…", "repo": "/abs/path/.sessions/issue-<N>/<repo>",
     "slug": "card-score", "branch": "<ブランチ名>", "depends_on": [], "status": "planned"}
  ]
}
```

- `repo` はそのリポジトリのチェックアウト（セッション内の worktree でよい）。`slug` は worktree の名前になる
- `depends_on` に同じリポジトリの PR を書くと、そのブランチから切る（積み上げる PR）。別のリポジトリの PR を
  書いたときは順番の制約だけになり、既定ブランチから切る。明示したければ `base` を書く
- `status` は main が進める: `planned` → `running`（spawn が書く）→ `waiting_human` / `pr_open` → `done`
- `pane` `worktree` `base` `last_msg` `stale` `seen_marker` `main_pane` `layout_tail` は `panes.zsh` が書くので触らない

## モード

| 引数 | すること |
|---|---|
| issue の URL（または無し） | §1 計画 → §2 起動 → 監視を始める |
| `tick <state.json>` | §3 を 1 回だけ回す（5 分ごとの cron がこれを呼ぶ） |
| `status <state.json>` | 今の状態を表で報告するだけ |

引数が無ければ、cwd の `.parallel-impl/state.json` があればそれを `status` として扱い、無ければ
cwd のセッションの `.issue-url` から issue を取って §1 を始める。

## §1 計画を出す

1. issue と、リンクされた仕様・Slack・Notion を読む。背景が足りなければ hello-search スキルで集める。
   `./kb/issues/` に既存のメモがあれば読む
2. 関係するコードを読み、PR に分ける。分け方の基準:
   - **1 つの PR を単独でレビューできる**こと。1 本あたり差分 400 行程度までを目安にする
   - 同じファイルを複数の PR で大きく書き換えない（並列で進めるとコンフリクトする）。避けられなければ依存にして順番に進める
   - BE の API → FE の画面のように、受け渡しがあるものは依存を書く
   - 同時に動かすのは **4 ペインまで**。それより多ければ依存の順に後から起動する
3. 計画を表で見せる。列は「id・タイトル・リポジトリ・やること・やらないこと・依存・base」。
   PR ごとの「やらないこと」は、隣の PR と境界がぶつからないことを確かめるために必ず書く
4. AskUserQuestion で承認を取る（このときだけ main で AskUserQuestion を使ってよい。§5 を参照）。
   直しが入れば直して見せ直す
5. 承認されたら `.parallel-impl/state.json` と `plan.md` を書く

## §2 子を起動する

起動してよい PR は、`planned` で、依存先がすべて `pr_open` か `done`、かつ動いている子が 4 未満のもの。

1. `references/child-prompt.md` の雛形を埋めて `.parallel-impl/prompts/<id>.md` に書く
2. 起動する

   ```bash
   ~/.claude/skills/parallel-impl/scripts/panes.zsh spawn <state.json> <id> <prompts/<id>.md>
   ```

   - `started <pane>`: 起動して指示を送った
   - 終了コード 3 で `blocked <pane>`: 子がダイアログで止まっている（新しい worktree での信頼確認など）。
     `panes.zsh read` で読み、§4 の権限確認と同じ基準で答えてから、`panes.zsh send` で
     「最初に <指示ファイル> を読み、その指示に従ってください。」を送る
3. 初回の起動が済んだら監視を始める。CronCreate で、このセッションの中だけの 5 分ごとの cron を作る

   - cron: `*/5 * * * *`
   - prompt: `/parallel-impl tick <state.json の絶対パス>`

   作った cron の ID は `plan.md` の末尾に書いておく（§6 で消すため）

## §3 tick（5 分ごと）

```bash
~/.claude/skills/parallel-impl/scripts/panes.zsh status <state.json>
```

PR ごとに 1 行の JSON が出る。`state` はペインの claude の状態、`msg` は子が出している一言、
`marker` は子が最後に出した印で、同じ印は一度しか返さない（前回の印は `seen_marker` に残る）。`stale` は同じ `msg` のまま `working` だった回数。

| 見えたもの | すること |
|---|---|
| `working` | 何もしない。`stale` が 6 以上（30 分同じ一言。一言は app だけが報告するので TUI では数えない）なら `read` で画面を見て、固まっていれば `send` で状況を聞く |
| `blocked` | `read` でダイアログを読み、§4 で答える |
| `marker` が `PARALLEL-IMPL: NEED-HUMAN …` | §5。子は自分で止まっている |
| `marker` が `PARALLEL-IMPL: DONE <PR の URL>` | `pr_url` を書き `status` を `done` に。§2 に戻って起動できる PR があれば起動する |
| `idle` / `done` で印が無い | `read` で最後の発言を見る。質問を文で書いて止まっていれば §4、作業の途中で止まっていれば `send` で続きを指示する |
| `none` | ペインに claude が居ない（落ちた・閉じられた）。人に知らせる |

Draft PR ができた時点（子が `gh pr create` した直後）で `status` を `pr_open` にし、`pr_url` を書く。
依存している PR はこの時点で起動してよい（ブランチが push されているので）。

`waiting_human` の PR があっても、他の PR の監視は続ける。

## §4 子の質問と権限確認に答える

判断の線引きは `references/judgment.md` にある。最初の tick で読み、迷ったら読み直す。流れ:

1. 質問か権限確認かを見分ける
2. **権限確認**: `references/judgment.md` の「権限確認」の表で決める。許可は `keys` で番号を押す。
   人に聞くものは §5
3. **質問（AskUserQuestion や文での質問）**: まず「前提が覆るか」を判定する
   - 覆る（セキュリティ・UI/UX・性能に影響する、要求とずれる、PdM や他チームに確認が要る）→ §5
   - 軽微 → 自分の答えを決め、`references/verify.md` で **第三者検証の subagent** を起動し、
     結果の扱いも verify.md の「結果の扱い」に従う（不合格なら §5、より良い代替案があれば採る）
4. 返し方: ダイアログ（AskUserQuestion）は `keys <id> esc` で閉じてから、`send` で答えを文で送る。
   「質問への回答: <答え>。理由: <根拠と、検証で見つかった先例のリンク>」の形にする。
   ダイアログの選択肢をキーで選ぶより、閉じて文で送るほうが「Other」の入力欄の扱いに左右されず、
   理由も一緒に渡せる
5. `decisions.md` に追記する: 日時・PR の id・質問・答え・軽微と判断した理由・検証の結論と根拠のリンク・採らなかった案

## §5 人に聞く

1. その PR の `status` を `waiting_human` にする。子には `send` で「人の判断を待つので、この件に関わる作業を止めて待機してください」と送る
   （子が NEED-HUMAN を出して止まっているなら不要）
2. その PR に依存していて、まだ起動していない PR は起動しない。他の PR は続ける
3. PushNotification で通知する（ツールが deferred なら ToolSearch で読み込む）。本文は「<PR の id とタイトル>: <何を決めてほしいか>」
4. main のチャットに質問を書いてターンを終える。**AskUserQuestion は使わない**。ダイアログが開いている間は main が
   入力待ちにならず cron が発火しないので、他のペインの監視が止まる。書く内容:
   - 何が起きたか（子の画面から要点を引く）と、前提が覆ると判断した理由
   - 選択肢と、それぞれの影響。自分の推し
   - 判断の材料にしたリンク（issue、仕様、Slack、Notion、PR）
5. 人の答えが来たら子に `send` で伝え、`status` を `running` に戻し、`decisions.md` に「人が決めた」として残す

## §6 終わり

すべての PR が `done` になったら:

1. CronDelete で §2 の cron を消す
2. 報告する。形:
   - PR の表（id・タイトル・PR のリンク・CI・claude-review の状態・依存）。依存がある PR は、マージする順番も書く
   - main が子の代わりに決めたこと（`decisions.md` の要約と、検証の根拠のリンク）。人が見直すならここ
   - 人がすること: 各 PR の確認、Ready for review、マージ
3. ペインと worktree は消さない。人が確認に使う。マージ後の片付けは `wrm`

途中でやめるとき（人に頼まれたとき）も 1 の cron は必ず消す。

## 再開

コンパクションやセッションの再起動で文脈が失われても、`state.json`・`plan.md`・`decisions.md` から再開できる。
`/parallel-impl status <state.json>` で状態を見てから、cron が残っていなければ §2 の 3 で作り直す
（CronList で確かめる。二重に作らない）。
