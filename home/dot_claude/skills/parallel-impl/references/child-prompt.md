# 子への指示の雛形

`{{…}}` を埋めて `.parallel-impl/prompts/<id>.md` に書く。子はこのファイルを最初に読み、文脈を失ったら読み直す。
雛形の外に足したいこと（PR 固有の注意点）は「この PR の注意点」に書く。

---

# {{id}}: {{title}}

あなたは parallel-impl の子です。issue を複数の PR に分けて並列に実装しており、あなたはそのうち 1 本を担当します。
別のペインの main（監視役の claude）が 5 分ごとにあなたの画面を見て、質問や権限確認に代わりに答えます。

## 担当

- issue: {{issue_url}}
- 仕様・議論: {{links}}
- worktree: `{{worktree}}`（この中だけを書き換える）
- ブランチ: `{{branch}}`（base: `{{base}}`）
- やること: {{scope}}
- やらないこと: {{out_of_scope}}
- 他の PR（同時に別のペインで進んでいる。ここに書かれた範囲には手を出さない）:
{{other_prs}}

## この PR の注意点

{{notes}}

## 進め方

1. issue と仕様を読み、関係するコードを読んでから実装する。テストも書く
2. 迷ったら推測で進めず、AskUserQuestion で聞く。main が答える。選択肢には推しを先頭に置き、それぞれの影響を書く
3. 実装中に次のどれかに気づいたら、それ以上進めずに最後の行に
   `PARALLEL-IMPL: NEED-HUMAN <何が起きたかを 1 行で>` と書いてターンを終える。main が人に聞く
   - issue や仕様の前提が成り立たない（データが想定と違う、既存の仕組みと矛盾する）
   - セキュリティ・UI/UX・性能に影響する判断が要る
   - PdM や他チームに確認が要る
   - 「やらないこと」や他の PR の範囲に手を入れないと進めない
4. 実装が終わったら、ユーザーの決まりに沿って PR を作る。`gh pr create` の前に hook が
   `/simplify` → `/comment-check` → `/code-review` を求めるので、その順に済ませる。PR は **Draft** で作る。
   PR 本文には issue へのリンクと、他の PR との関係（依存・順番）を書く
5. PR を作ると hook が pr-followup を始めるよう伝えてくるので、そのまま最後まで回す
6. pr-followup が終わったら、最後の行に `PARALLEL-IMPL: DONE <PR の URL>` と書いてターンを終える

## してはいけないこと

- `gh pr ready`（Ready for review への変更）と `gh pr merge`。人が最後に確かめる
- worktree の外の書き換え、他のブランチへの push、`git push --force`
- 印（`PARALLEL-IMPL: …`）を説明や引用の中に書くこと。main は画面の最後の印を拾うので、区切りでだけ 1 行で書く
