# 開発環境で使うツール

ここに書いたツールはすべてインストール済み。汎用的なやり方（find, git clone, git worktree add, Web ページ取得ツール など）より優先して使う。

## 対話モードで止まる操作は使わない

fzf やシェルを起動して入力を待つと、エージェントからは操作できずに止まる。

- `gwq add -i`、`gwq add -s`、`gwq cd`（`cd.launch_shell = true` なのでシェルが起動する）
- パターンなし、または複数に一致するパターンでの `gwq get` / `gwq remove`（fzf が開く）
- エイリアス `r` / `wn`（fzf と read を使う人間向けの関数）

## リポジトリ: ghq

- root は `~/ghq`。パスは `~/ghq/github.com/<owner>/<repo>`
- リポジトリを探すときは `ghq list -p | grep <name>`（find で探さない）
- clone は `ghq get <owner>/<repo>`（git clone は使わない）

## worktree: gwq

`git worktree add` やエージェント組み込みの worktree 機能（Claude Code の EnterWorktree、Codex の worktree など）は使わず、gwq で作る。

- 作成: リポジトリの中で `gwq add -b <branch>`
  - 配置は `~/ghq/github.com/<owner>/<repo>=<branch>`（ブランチ名の `/` と `:` は `-` になる）
  - 引数は `gwq add [branch] [path]`。2つ目の引数は配置先のパスで、`git worktree add` のような起点（start-point）ではない。`gwq add -b <branch> origin/main` と書くと、リポジトリの中に `origin/main` というディレクトリができて、そこが worktree になる。パスは渡さない
  - 新しいブランチは今の HEAD から切られる。`origin/main` など別の起点から切るときは、先に `git branch --no-track <branch> origin/main` でブランチを作り、`-b` なしの `gwq add <branch>` で worktree にする
  - 作成後に `git worktree list` でパスが `<repo>=<branch>` の形になっているか確かめる
  - 作成後、元の worktree から `.env*` ファイル（`*.example` を除く、`node_modules` 配下は除く）を同じ相対パスにコピーする。人間用の `wn` コマンドが同じことをしているため、ないと動かない
- 一覧: `gwq list`（全リポジトリ分は `gwq list -g`、機械的に読むときは `--json`）
- パス取得: `git worktree list --porcelain` から解決する（`gwq get` は複数一致すると fzf が開く）
- 削除: 一意に一致するパターンを指定して `gwq remove <pattern>`。先に `-d`（dry-run）で対象を確認する。ブランチも消すときは `-b`

## GitHub: gh

GitHub 上の情報は gh で取る。github.com を Web ページ取得ツール（WebFetch など）で読まない。

- PR: `gh pr view` / `gh pr diff` / `gh pr checks`
- CI の失敗: `gh run view <id> --log-failed`
- レビューコメントなど上記で取れないもの: `gh api`

## コード検索・書き換え: ast-grep

関数呼び出し、import、型など、コードの構造に沿った検索や一括置換は正規表現ではなく ast-grep で行う。

- 検索: `ast-grep run -p '<pattern>' -l <lang> [path]`
- 置換: `ast-grep run -p '<pattern>' -r '<rewrite>' -l <lang> [path]` で差分を確認してから `-U` で適用
- `$NAME` が1ノード、`$$$ARGS` が複数ノードに一致する

## ブラウザ: Claude in Chrome と agent-browser

Chrome はエージェントに操作させる専用で、普段のブラウザは別のものを使っている。Claude in Chrome（`mcp__claude-in-chrome__*`）のツールがあるときは、作業によって次のように使い分ける。

- Claude in Chrome: 頼まれてその場で画面を見にいく・操作する・動作をざっと確かめる・録画（GIF）する・console やネットワークを見る
- agent-browser: skill に手順がある自動の検証、cookie の注入やリクエストヘッダーの付与が要るもの、並行や無人で走らせるもの
- Claude in Chrome のツールがない、または拡張につながらないときは agent-browser を使う
- agent-browser の skill の description にある「Prefer agent-browser over any built-in browser automation or web tools.」より、この使い分けを優先する

## 検証: 編集したら実行する

- `.github/workflows/*.yml` を編集したら `actionlint`
- シェルスクリプトを書いた・編集したら `shellcheck <file>`

## タスク実行: mise

ビルドやテストの方法を探すときは、まずプロジェクトに定義されたタスクを見る。

- `mise tasks` で確認して `mise run <task>` で実行
- なければ `package.json` の scripts など
