---
name: hc
description: Herdr.app（デスクトップの herdr）のターミナルとウィンドウを、hc（herdr-core）と herdr-app の CLI で操作する。別のターミナルでエージェントやプログラムを動かす、画面を読む、テキストやキーを送る、終わるまで待つ、タブ・スペース・ペインを作る・割る・切り替える、といったときに使う。「herdr で」「hc で」「別のペインで claude を動かして」「隣のターミナルの出力を読んで」「タブを作って」などと言われたら使うこと。HC_TERMINAL_ID が入っている（Herdr.app のターミナルの中にいる）ときが前提。TUI の herdr（HERDR_ENV=1 だけのとき）や、バックグラウンドで済むただのコマンド実行には使わない。
---

# hc と herdr-app で Herdr.app を操作する

Herdr.app は 2 つの CLI で操作する。

- `hc`（herdr-core）: ターミナルの中身。プログラムやエージェントの起動・画面の読み取り・入力の送信・待機・終了
- `herdr-app`: ウィンドウの見た目。スペース・タブ・ペインの作成、分割、フォーカスの移動

## 最初に公式のマニュアルを読む

操作する前に、両方のマニュアルを読む。どちらもインストール済みの版に合わせた文面を出すので、このスキルに写さずその場で読む（写すと app の更新で古くなる）。

```sh
hc --skill
herdr-app --skill
```

細かい引数は `hc <command> --help` と `herdr-app commands` で確かめる。

## 守ること

- 自分のアドレスは `$HC_TERMINAL_ID`（`t7` のような形）。pane の ID ではない
- 画面を変える操作（`herdr-app do space.new` / `tab.new` / `pane.split` など）は、頼まれたときだけ行う。人の見ている画面が勝手に動くため。見せなくてよい作業は `hc run --bg` で済ませる
- エージェントは `hc run --bg --name <名前>` で起動する。`--bg` を付けないと相手の画面が全部こちらの出力に流れ込む
- 待つときは `sleep` ではなく `hc wait`
- 人の app や core を止めたり再起動したりしない（`hc server stop` / `restart` を叩かない）
- `herdr` コマンドは TUI の herdr 用なので、Herdr.app の操作には使わない

## このリポジトリ（dotfiles）のスクリプトから操作するとき

zsh のスクリプトでは、`hc` / `herdr-app` を直接書かず `~/.config/zsh/herdr-lib.zsh` の `__hz_*` を使う。TUI と app の差をそこだけが持っているため。
