# 開発環境で使うツール

ここに書いたツールはすべてインストール済み。汎用的なやり方（find, git clone, Web ページ取得ツール など）より優先して使う。

## 対話モードで止まる操作は使わない

fzf やシェルを起動して入力を待つと、エージェントからは操作できずに止まる。

- `gwq add -i`、`gwq add -s`、`gwq cd`（`cd.launch_shell = true` なのでシェルが起動する）
- パターンなし、または複数に一致するパターンでの `gwq get` / `gwq remove`（fzf が開く）
- エイリアス `r` / `wn`（fzf と read を使う人間向けの関数）

## リポジトリ: ghq

- root は `~/ghq`。パスは `~/ghq/github.com/<owner>/<repo>`
- リポジトリを探すときは `ghq list -p | grep <name>`（find で探さない）
- clone は `ghq get <owner>/<repo>`（git clone は使わない）

## worktree: エージェントは Orca で作る

置き場所は2つある。どちらも同じリポジトリの git worktree なので、Orca の画面と `gwq list` の両方に出る。

- エージェントが作るもの: Orca が管理する `~/orca/workspaces/<repo>/<name>`
- 人が `wn` で作るもの: ghq の隣の `~/ghq/github.com/<owner>/<repo>=<branch>`

エージェント組み込みの worktree 機能（Claude Code の EnterWorktree、Codex の worktree など）は置き場所が変わるので使わない。

- 作成: `orca worktree create --name <name> --no-parent --json`
  - 起点はリポジトリごとの base ref（`orca repo set-base-ref` で `origin/<デフォルトブランチ>` にしてある）。ほかの起点が要るときだけ `--base-branch`
  - 今いるリポジトリなら `--repo` は省く。別のリポジトリは `--repo path:<path>`。Orca に未登録なら先に `orca repo add --path <path>` と `orca repo set --repo path:<path> --external-worktree-visibility show`
  - `.env*` ファイルは Orca の setup script（`copy-env-files`）がコピーする。リポジトリに setup が設定されていないときは `copy-env-files <worktree のパス>` を実行する
  - 別の agent に作業を渡すときは `--agent` と `--prompt` を付ける（orca-cli skill を参照）
- Orca が動いていない（`orca status --json` の `result.app.running` が false）ときは ghq の隣に作る
  - `git worktree add -b <branch> ~/ghq/github.com/<owner>/<repo>=<branch> <start-point>`（パスのブランチ名は `/` と `:` を `-` にする。パスは必ず絶対パス）
  - `gwq add` は使わない。2つ目の引数が起点ではなくパスで、`gwq add -b <branch> origin/main` と書くとリポジトリの中の `origin/main` に worktree ができる
  - 作成後に `copy-env-files <そのパス>` を実行する
- 一覧: `orca worktree list --json`、またはリポジトリの中で `gwq list --json`
- パス取得: `orca worktree list --json` の `path`、または `git worktree list --porcelain`（`gwq get` は複数一致すると fzf が開く）
- 削除: Orca のものは `orca worktree rm --worktree path:<path> --json`（ブランチも消すときは `--delete-branch`。マージ済みのときだけ消える）。ghq の隣のものは一意に一致するパターンで `gwq remove <pattern>`、先に `-d` で対象を確認し、ブランチも消すときは `-b`。どちらも未コミットの変更を捨てる `--force` は頼まれたときだけ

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
