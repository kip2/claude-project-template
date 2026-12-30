# 変更履歴

形式は [Keep a Changelog](https://keepachangelog.com/ja/1.1.0/) に準拠する。
分類: 追加 / 変更 / 修正 / 削除 / セキュリティ

## [Unreleased]

### 追加

- 2026-10-24: 最初の版。
  - ユーザー全体の安全設定（`global/settings.json`）と安全フック（`global/hooks/guard-bash.sh`）
  - `/new-project` スキル：ドキュメント一式・サンドボックス・git のブランチ運用付きのプロジェクトを作る
  - `/safety-rules` スキル：安全ルールの一覧・追加・削除・点検、`docs/05_safety.md` の自動生成
  - 安全フックのテスト（92 件）
  - このリポジトリ自体のブランチ保護（`.githooks/`、`.github/rulesets/`）
- 2026-12-09: `protect-existing-repos.sh`：自分の既存の Public リポジトリのうち、main / develop の保護（ruleset）がないものを一覧にし、確認のうえ `protect-main-develop` の ruleset をかける一回きりのスクリプト（ユーザーが実行）。Private は「保護できない」と出すだけ。アーカイブ済みは対象外、fork は `--include-forks` のときだけ対象。
- 2026-11-01: `github-setup.sh`：新しいプロジェクトを GitHub に上げ、ブランチ保護・シークレットスキャンの push 保護・Actions の権限・既定のブランチ・自動マージを 1 回で設定するスクリプト（ユーザーが実行）。管理用のログインはスクリプトの間だけ。トークンの対象への追加はブラウザを開いて案内する。Private（無料プラン）では使えない設定を飛ばして続ける。

- 2026-12-10: `/new-project` でライセンスを選べるようにした（MIT（既定）・Apache-2.0・MIT OR Apache-2.0・GPL-3.0-only・付けない）。LICENSE の型（`global/skills/new-project/template-licenses/` の `MIT`・`Apache-2.0`・`GPL-3.0-only`。Apache-2.0 と GPL-3.0-only は Arch の `licenses` パッケージ 20240728-1 の SPDX の本文をそのままコピー）を追加し、どれも型からコピーする。目印 `{{YEAR}}`・`{{LICENSE_NAME}}`（SPDX の表記）を sed の置き換えに、`{{AUTHOR}}`（`git config user.name`）を Edit ツールでの置き換えに加えた。ライセンスがないと、ほかの人が使ってよいか判断できないため（Q-012）。

- 2026-12-30: 雛形に CI（`.github/workflows/ci.yml`・`.github/ci/`・`.github/merge-gate.json`）を足した。単体・結合・形式検証（TLA+ を自動で流す）・静的な点検・秘密の検査を流し、`ci-ok` でまとめる。`tests/test-ci-template.sh`（16 件）でひな形を実際に流して確かめる。テストや仕様があるのに流さないまま PR が通るのを防ぐため（Q-018）。
- 2026-12-11: 雛形に、記録の 1 件 1 ファイル化とまとめ用ブランチ（`batch/〜`）の流れを入れた。Q&A ログは `docs/qa/Q-XXX.md`（1 件 1 ファイル）に書き、一覧 `docs/04_qa_log.md` は `scripts/gen-qa-index.sh` で作る（`--check` で最新かを確かめる）。変更履歴は `changes/<ブランチ名>.md` に PR ごとに書き、リリースのときに `scripts/collect-changes.sh <版>` で `CHANGELOG.md` へまとめてかけらを消す（`--preview`・`--dry-run` あり）。雛形に CI（`.github/workflows/docs.yml`。develop・main・`batch/**` 向けの PR と develop・main への push で一覧を点検）を足した。雛形の CLAUDE.md の「進め方」と「git のブランチ運用」（まとめ用ブランチの切り方・小さな PR の向き先・Claude がマージしてよい条件・batch → develop はユーザー・後片付け）、`docs/development.md`・`docs/05_safety.md`・`docs/02_design/detailed_design.md`、new-project と safety-rules の SKILL.md を合わせて直した。並行する PR が毎回 Q&A ログと CHANGELOG でぶつかり、ユーザーが複数の PR をマージしていたため（Q-015）。

### 変更

- 2026-12-30: 雛形のプロジェクト用の設定の `sandbox.excludedCommands` に、読むだけの `gh pr diff *` と `gh run list *` を追加。PR の差分と CI の実行の一覧が、サンドボックスの中では GitHub の認証がなく読めなかったため（Q-018）。
- 2026-12-11: 雛形のプロジェクト用の設定（`global/skills/new-project/template-claude/settings.json`）の `sandbox.excludedCommands` に `gh pr merge *` を追加。batch/〜 向けの PR を Claude がマージするとき、サンドボックスの中では gh に GitHub の認証が渡らず止まったため。安全設定を緩める変更で、ユーザーの明示の OK 済み（2026-12-11）。通すかどうかは今までどおり安全フック（`batch_merge_gate`）が決め、develop・main 向けは止まったまま。雛形の CLAUDE.md の batch の節に、マージのコマンドはサンドボックスの外で動くと書き足した。`strict-settings.json` には `excludedCommands` の欄がないので変えていない（Q-016）。
- 2026-12-10: 雛形のプロジェクト用の設定（`global/skills/new-project/template-claude/settings.json`）の `sandbox.excludedCommands` に `gh issue create *`・`gh issue list *`・`gh issue comment *`・`gh issue edit *` を追加（`gh issue view *` は既存）。サンドボックスの中では gh に GitHub の認証が渡らず、イシューを作れなかったため。安全設定を緩める変更で、ユーザーの明示の OK 済み。`close`・`delete`・`transfer`・`lock` は入れない。ユーザー全体の設定（`global/settings.json`）には `sandbox` の欄がないので変えていない（Q-013）。
- 2026-12-10: `github-setup.sh` の「6. GitHub の設定」に「マージしたら元のブランチを自動で消す」（`delete_branch_on_merge=true`）を追加。`protect-existing-repos.sh` も、既存の Public リポジトリ（アーカイブ済み・fork を除く）でこの設定がオフのものをオンにするようにした（オン済みは飛ばす）。PR をマージしても作業ブランチが GitHub に残っていたため。
- 2026-10-24: line-bot で行っていた相談の記録（`docs/setup_plan.md`、`docs/qa_log_line-bot.md`）を、このリポジトリに移した。
- 2026-10-24: `/new-project` の手順を、`.githooks` の作成と `git config core.hooksPath` をユーザーが行う形に変更（Claude はサンドボックスと安全設定により行えないため）。雛形の `.gitignore` に、サンドボックスの目印のファイルを追加。

- 2026-11-01: 設計書に「GitHub 側の守りと、その確認」（6 章）を追加。
- 2026-11-01: この PC の gh を、Claude 用の権限を絞ったトークン（Fine-grained PAT）でログインする運用に変更。`/new-project` の GitHub の手順を、リポジトリの作成・リモートの追加・ブランチ保護をユーザーが行う形に変更。README に「Claude 用のトークン」を追加。
- 2026-11-01: `/safety-rules` の一覧表示に「GitHub」欄を追加（push 先の保護、トークンの残り日数）。
- 2026-11-01: 安全フックの時間切れを 10 秒から 30 秒に延長（GitHub への問い合わせのため）。
- 2026-11-01: `/new-project` の GitHub の手順を、`github-setup.sh` を使う形に変更。Private も選べるようにした。
- 2026-12-09: `github-setup.sh` からブラウザでの操作をなくした。管理用の操作は、キーリングに保存した管理用のトークン（Fine-grained PAT、All repositories、Administration の読み書き）で行う（ブラウザでの一時ログインをやめた）。Claude 用のトークンを All repositories にする運用に変え、新しいリポジトリをトークンの対象に足す手順（ブラウザ）を削除。push に失敗したら、Claude 用のトークンが All repositories になっているかを案内する。README に「管理用のトークン」を追加。
- 2026-12-10: ローカルの git の 4 操作を確認なしにした（ユーザーの明示的な指示）。ユーザー全体の `settings.json` の ask から `git rm`・`git branch -d`・`git rebase` を、雛形の `.claude/settings.json` の ask から `git commit` を外した。雛形の CLAUDE.md の「事前確認が必要」から commit を外した。`git rm -r` / `-f`・`branch -D`・`reset --hard`・強制 push などの禁止と、`git checkout --`・`git restore`・`git stash drop` / `clear`・`git config`・push・PR の作成の確認はそのまま。rebase の守りを確認に頼らないよう、安全フックを直した（下の「セキュリティ」）。
- 2026-12-10: 雛形の README の節を決めた（概要・主な機能・動作環境・セットアップとビルド・使い方・テスト・ドキュメント一覧・ブランチ運用・Claude Code の起動方法）。主な機能〜テストは、実装前は「（実装したら書く）」を置き、書き方の例を HTML コメントで添える。雛形の CLAUDE.md に、機能・セットアップ・テストの方法が変わったら README も更新すること、作業の終わりに README の「主な機能」「動作環境」「セットアップとビルド」「使い方」「テスト」が実装と合っているかを見ることを足した。pin-memo で、実装し終えたのに README が雛形のまま残ったため（Q-011）。

- 2026-12-10: 雛形の README を「使う人」向けの型にした（概要・主な機能・動作環境・インストール・使い方・設定とデータの保存先・アンインストール・ライセンス・開発に参加する人へ）。開発向けの節（開発に必要なツール・セットアップとビルド・テスト・ドキュメント一覧・ブランチ運用・Claude Code の起動方法）は、雛形に足した `docs/development.md` に移した。雛形の `docs/03_usage.md` は使う人向けの詳しい使い方（起動と終了・基本の操作・設定・よくあるトラブル）に絞り、開発向けの章（Claude Code の使い方・git の作業の流れ・前提ソフトウェア・セットアップ・開発環境のトラブル）を `docs/development.md` に移した。雛形の CHANGELOG の「最初の版」に、README・`docs/development.md`・LICENSE を足した。雛形の CLAUDE.md の「1. 進め方」の 4・6 を、README・`docs/03_usage.md`・`docs/development.md` を更新し、「（実装したら書く）」が残っていないかを grep で点検する形に直した。README が開発向けの情報になっていると指摘があったため（Q-012）。

### 修正

- 2026-12-10: PR #6 のレビューの指摘の直し（PR #6 の 7c3b7a2）が、push の前にマージされてマージに入っていなかったので入れ直した（このリポジトリには 982b579 として入れ直した）。既存リポジトリ用のスクリプトの `--help` の表示範囲、fork の表示、確認の文の書き分け、README の 2 か所と `docs/design.md` 6.10 の見出し（「1 回」「一回きり」→「何度実行してもよい」）。あわせて、同じスクリプトの冒頭の説明に残っていた「一回きりの作業用」「1 回実行して」をなくし、「入れ済みのものは飛ばすので、何度実行してもよい」が `--help` に出るようにした。

### セキュリティ

- 2026-12-30: 安全フックで、remote が 1 つもない（`git remote` が空の）リポジトリでは、main / develop での commit・merge・cherry-pick・revert・am・rebase を許すようにした。`cwd`・`git -C` の先・`cd` の先のどれでも、対象のリポジトリごとに判定する。`git remote` が失敗したときと、`--git-dir`・`GIT_DIR`・`eval`・`xargs` など対象を確かめられない形は、今までどおり止める。push・remote の追加の禁止と、remote があるリポジトリの守りは変えていない。安全ルールを緩める変更で、ユーザーの明示の OK 済み（2026-12-30）。テストを 28 件足した（Q-017）。

- 2026-12-11: 安全フックの `gh pr merge` の禁止に、まとめ用ブランチ向けの例外（`batch_merge_gate`）を足した。通すのは `gh pr merge <番号> (--squash|--merge|--rebase) [--delete-branch] --match-head-commit <SHA>` の形だけで、`gh pr view --json` で向き先が `batch/` で始まり、元が同じリポジトリの作業ブランチで、開いていて下書きでなく、先頭のコミットが指定の SHA と同じで、CI の結果（`statusCheckRollup`）が 1 つ以上あって全部成功しているときだけ。develop・main 向け、`--admin`・`--auto`・`-R` 付き、向き先や CI が読めないときは止める。例外を通すため、`global/settings.json` の deny から `Bash(gh pr merge *)` を外した（安全ルールを緩める変更。ユーザーの決定。develop・main へのマージは今までどおり人が行う）。`sync-safety-doc.sh` の一覧に説明を足し、`test-guard.sh` にテスト（通す 4 件・止める 22 件）を足した（Q-015）。

- 2026-10-24: 安全フックで止めるもの：権限昇格、ディスク操作、電源操作、取得したスクリプトの即実行、再帰的な削除・ワイルドカード付きの削除・ゴミ箱、git の破壊的な操作、git のフックを飛ばす操作、main / develop への直接の push・commit・取り込み、PR のマージ、リポジトリやブランチ保護の変更、認証情報の読み取り。
- 2026-10-24: 権限チェックを飛ばすモードを禁止。利用状況の送信を停止。
- 2026-11-01: push / PR 作成の前に、安全フックが GitHub 側のブランチ保護（PR 必須・強制 push 禁止・削除禁止、Active、自分が例外でない、Public）を確認する（`check-remote-protection.sh`）。足りないとき・確認できないときは止める。
- 2026-11-01: 安全フックと権限ルールで止めるものを追加：`gh auth token / login / logout` など、`gh secret / variable`、`gh api` の書き込み（GET 以外、`-f` / `-F` / `--input` を含む）、リリースの作成・変更・削除、ワークフローの実行、`gh repo set-default`、`gh ruleset`、リモートの追加・変更、git の認証情報・push 先 URL の設定。テストは 141 件。
- 2026-11-01: 読み取りだけの gh（PR・CI の結果・Issue の閲覧）を許可。PR のコメント・編集・ready は確認を出す。プロジェクトのサンドボックスの外で動かすコマンドに、これらを追加し、`gh repo create` を外した。
- 2026-11-01: 雛形の git の pre-push フックで、gitleaks による秘密情報の検査を行う（ユーザーが入れる）。
- 2026-11-01: Private で GitHub 側の保護がないリポジトリでは、Claude の push / PR 作成を止めずに、毎回確認を出す（`check-remote-protection.sh` の終了コード 3）。ruleset がある Private（有料プラン）は Public と同じに扱う。
- 2026-11-01: 安全フックと権限ルールで、gh を別のログインやトークンで動かす指定（`GH_CONFIG_DIR=`、`GH_TOKEN=` など）と、`github-setup.sh` の実行を止める。テストは 157 件。
- 2026-11-01: 安全フックのすり抜けを修正（実地の検証で見つかったもの）。判定の前に、引用符・バックスラッシュ・コマンドのパス・git の全体オプション（`-C` / `-c` / `--no-pager` など）を取り除いてから調べる。これまで `git -C . push` は push と判定されず、main / develop の確認と GitHub 側の保護の確認を飛ばしていた。あわせて `$(gh auth token)` のような書き方、`gh auth status --show-token`、`git credential`、`gh alias set / import`、`gh extension install / upgrade / exec`、`git -c` での認証情報・push 先の指定を止める。権限ルールにも同じ禁止と、`git -C * push *` / `git -c * push *` の確認を追加。テストは 196 件。
- 2026-12-09: Claude 用のトークンを All repositories に変更（受け入れた危険：保護のない古いリポジトリにも push が届く。push 前の保護の確認と `protect-existing-repos.sh` で補う。無料プランの Private はローカルの守りだけ）。安全フックと権限ルールで、`protect-existing-repos.sh` の実行と、`secret-tool` によるキーリングの読み書きを止める。テストは 207 件。
- 2026-12-10: 安全フックで、`git -C` / `--git-dir` と `cd` の先のブランチも見るようにした。これまでは `cwd` のブランチだけで判定していたため、`git -C <develop> rebase …` や `cd <develop> && git commit …` が止まらなかった。操作先が main / develop なら commit・rebase・merge・cherry-pick・revert・am・push を止める。パスが存在しない・ブランチが読めない・`~` や `$` を展開できないときも止める。あわせて、`git -C "空白 入り" push -f` のように引用符で囲んだ全体オプションの値で、強制 push などの判定をすり抜けられた穴を塞いだ。テストは 248 件。
- 2026-12-10: 自分の最後のコメントを消す `gh issue comment --delete-last` / `gh pr comment --delete-last` を禁止。権限ルール（`global/settings.json` の deny に `Bash(gh issue comment *--delete-last*)`・`Bash(gh pr comment *--delete-last*)`）と安全フック（`gh -R owner/repo` のような前置きのオプション、`&&`・`;`・パイプの途中でも止める）の両方に足した。消したコメントは戻せず、`--yes` で確認も飛ばせるため。コメントを書くことは今までどおり（Q-014）。テストは 259 件。
