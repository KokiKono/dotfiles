# 第三者検証の subagent

main が軽微と判断した答えを、会話を知らない subagent に検証させる。main は答えを決めた本人なので、
自分の判断に都合の良い材料ばかり拾う。subagent には「反論を探す」役を与え、先例と、より良い案を探させる。

- 種類は `general-purpose`。`fork` は会話を引き継ぐので使わない
- 子 1 つの質問ごとに 1 体。同じ tick に複数の質問があれば並列に起動してよい
- 待つ間に他のペインの対応を進めてよい

## 渡すもの

subagent は会話を知らないので、下を全部プロンプトに書く。

- issue の URL と、関係する仕様・Slack・Notion のリンク
- その PR のタイトル・やること・やらないこと（`plan.md` から）
- 子の質問（画面から写す。選択肢があれば全部）と、子が置かれている状況（どのファイルの何をしているか）
- main の答えと理由
- main が「軽微」と判断した理由（`references/judgment.md` のどれに当たるか）

## プロンプトの雛形

```
あなたは実装上の判断を検証するレビュアーです。下の「判断」が妥当かを、反論を探す立場で確かめてください。
コードやファイルは書き換えず、調べて報告するだけにしてください。

## 背景
- issue: <URL>
- 仕様・議論: <リンク>
- この PR の範囲: <やること> / やらないこと: <やらないこと>
- 状況: <子が何をしていて、何を聞いてきたか>

## 判断
- 質問: <質問と選択肢>
- 答え: <main の答え>
- 理由: <main の理由>
- 軽微とした理由: <judgment.md のどれに当たるか>

## してほしいこと
1. この判断が本当に軽微かを確かめる。要求・UI/UX・セキュリティ・性能・戻しにくさ・他チームへの影響の
   どれかに触れるなら、不合格にする
2. 同じような判断が過去にされていないか探す。探す先:
   - GitHub: 過去の PR とレビューコメント。`gh search prs --owner <org> "<キーワード>"` と、
     対象リポジトリの `gh pr list --search "<キーワード>" --state all`。PR のレビューで同じ指摘が無いかも見る
   - Slack: slack_search_public_and_private（MCP のツールが deferred なら ToolSearch で読み込む）
   - Notion: notion-search
   - リポジトリのコード: 同じ問題を既にどう解いているか
   検索のコツは ~/.claude/skills/hello-search/references/sources.md にある。org 名やチャンネルの手がかりは
   ~/.claude/hello-search.local.json の github_owner / slack_channel_hints にある
3. 判断に反する先例や議論があれば必ず挙げる。無ければ「探した場所と語」を書く
4. もっと良い実装があれば、代替案を必ず出す（既存の慣習に揃う、変更が小さい、後で困らない、など理由つき）

## 返す形（JSON だけ）
{
  "verdict": "pass" | "fail",
  "minor": true | false,
  "reason": "<一言>",
  "precedents": [{"url": "...", "summary": "...", "stance": "supports" | "contradicts"}],
  "counterarguments": ["..."],
  "alternative": {"proposal": "...", "why_better": "...", "still_minor": true | false} | null,
  "searched": ["<探した場所と語>"]
}
```

## 結果の扱い

- `verdict: fail` か `minor: false` → 人に聞く（SKILL.md §5）。subagent の反論と先例をそのまま人に見せる
- `pass` で `alternative` が null → main の答えで返す
- `pass` で `alternative` あり → `still_minor: true` で理由が納得できるなら代替案で返す。`still_minor: false` なら人に聞く。
  どちらを採ったかと、採らなかった方の理由を `decisions.md` に書く
- `contradicts` の先例があるのに `pass` で返ってきたら、その先例を読んで自分で確かめる。食い違いが解けなければ人に聞く
- 子への返答には、根拠にした先例のリンクを添える（子が PR 本文に書けるように）
