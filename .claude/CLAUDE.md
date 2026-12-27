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

## worktree: Orca の中なら Orca のルール、外なら ghq の隣

Orca から起動されたかどうかで作り方を変える。環境変数 `ORCA_CLI_COMMAND` か `ORCA_TERMINAL_HANDLE` があれば Orca の中にいる。どちらの場合も、エージェント組み込みの worktree 機能（Claude Code の EnterWorktree、Codex の worktree など）は置き場所が変わるので使わない。

置き場所は次の2つになる。どちらも同じリポジトリの git worktree なので、リポジトリの中で `git worktree list` や `gwq list` を実行すれば両方出る。

- Orca の中で作るもの: Orca が管理する `~/orca/workspaces/<repo>/<name>`
- Orca の外で作るもの（人が `wn` で作るものも）: ghq の隣の `~/ghq/github.com/<owner>/<repo>=<branch>`

### Orca の中

worktree の作成・一覧・削除は orca-cli skill のルールに従う（`orca worktree create` など）。補足は次のとおり。

- 起点はリポジトリごとの base ref（`orca repo set-base-ref` で `origin/<デフォルトブランチ>` にしてある）
- Orca に未登録のリポジトリは、先に `orca repo add --path <path>` と `orca repo set --repo path:<path> --external-worktree-visibility show`（Orca の外で作った worktree も Orca に出す）
- `.env*` ファイルは Orca の setup script（`copy-env-files`）がコピーする。リポジトリに setup が設定されていないときは `copy-env-files <worktree のパス>` を実行する

### Orca の外

- 作成: `git worktree add -b <branch> <path> <start-point>`
  - 例: `git worktree add -b feat/foo ~/ghq/github.com/<owner>/<repo>=feat-foo origin/main`
  - パスは必ず上の形の絶対パスで渡す（ブランチ名の `/` と `:` は `-` にする）。相対パスや省略はしない
  - `gwq add` は使わない。2つ目の引数が起点ではなくパスで、`gwq add -b <branch> origin/main` と書くとリポジトリの中の `origin/main` に worktree ができる
  - 作成後に `copy-env-files <そのパス>` を実行し、元の worktree から `.env*` ファイルをコピーする。人間用の `wn` も同じことをしているため、ないと動かない
- 一覧: `gwq list`（全リポジトリ分は `gwq list -g`、機械的に読むときは `--json`）
- パス取得: `git worktree list --porcelain` から解決する（`gwq get` は複数一致すると fzf が開く）
- 削除: 一意に一致するパターンを指定して `gwq remove <pattern>`。先に `-d`（dry-run）で対象を確認する。ブランチも消すときは `-b`

## オーケストレーション: Orca の worker

Orca の中だけで使う。手順は orchestration skill に従い、ここには共通の決まりを書く。どの作業にどのエージェントとモデルを使うかは、手元の `~/.claude/local.md` に従う。Claude Code は次の行で自動で読み込む。ほかのエージェントは自分で開いて読む。ファイルがなければ、起動する前に人に聞く。

@~/.claude/local.md

- 使うのは、並行作業や別エージェントのレビューを頼まれたとき。頼まれていなくても独立した作業が3つ以上あるときは提案し、承認されてから起動する
- 話しているチャットは指揮役に回り、分割・指示・結果の確認をする
- 同時に動かすのは4つまで。worker からさらに worker は起動しない
- push、PR 作成、マージは worker にさせない。指揮役が人に確認してから行う（worker は確認なしでコマンドを実行できるため、指示に毎回書く）
- `worker-start` には `--agent` `--model` `--effort` `--worktree` を必ず全部付ける。skill には「モデルは人が指定したときだけ付ける」とあるが、`local.md` の表を人の指定として扱う。依頼の中で別のモデルを指定されたら、そちらを優先する
- `xhigh` 以上の effort は、人が指定したときだけ使う
- `new-child` は新しい作業のとき。既存の worktree の続きはそのセレクタを渡す。git でないフォルダでは `new-child` を使えないので `current` にする
- レビューは実装が終わってから始め、ファイルは編集させない。直しは実装した worker に `send` で戻す。自分が起動した worker の変更でなければ、指摘を人に報告して止まる
- 枠の上限で止まったら、別のモデルに切り替えてよいか人に確認する
- モデルが見つからないときは `orca agent models` で今の ID を確認する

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
