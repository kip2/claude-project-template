# 設計

| 項目 | 内容 |
|---|---|
| 最終更新 | 2026-12-10 |

## 1. 目的

- 新しいプロジェクトを始めるたびに、安全ルールやドキュメントの雛形を作る手間をなくす。
- 別の PC でも同じ環境を再現できるようにする。
- git のブランチ運用（main / develop の保護、作業ブランチから PR）を、すべてのプロジェクトで守らせる。

## 2. 2 層構成

| 層 | 置き場所 | 効く範囲 | 中身 |
|---|---|---|---|
| ユーザー全体 | `~/.claude/` | その PC のそのユーザーの、すべての Claude Code | どこで効いても困らないルール |
| プロジェクト | 各プロジェクトの `.claude/`、`.githooks/` | そのプロジェクトだけ | プロジェクトに合わせたより厳しいルール |

**サンドボックスをユーザー全体で有効にしない理由**

- Linux のサンドボックス内では Unix ソケットが遮断されるため、`hyprctl` などのデスクトップの設定作業が動かない。
- サンドボックス内で書き込めるのは作業中のディレクトリだけなので、`~/.config` などを直す作業が失敗する。
- ユーザー全体の設定で「サンドボックスの外での実行を禁止」にすると、プロジェクト側では解除できない。

## 3. 守りの仕組み

| 仕組み | 強さ | 防げないもの |
|---|---|---|
| CLAUDE.md のルール | お願い | 守らない可能性がある |
| 権限ルール（deny / ask） | 強制。コマンドの **先頭** だけを見る | `cd x && rm -rf y` のような途中のもの |
| 安全フック（`guard-bash.sh`） | 強制。コマンド全体を正規表現で見る | 書き方を工夫した（難読化した）コマンド |
| サンドボックス（プロジェクト） | 強制。OS レベル | サンドボックスの外で動かすコマンド（git の通信系と一部の gh） |
| git のフック（`.githooks/`） | 強制。Claude 以外の操作にも効く | `--no-verify`（Claude には使わせない） |
| GitHub のブランチ保護 | 強制。GitHub 上 | 無料プランの Private リポジトリでは使えない |
| push 前の保護の確認（安全フック） | 強制。GitHub の設定を実行の直前に確認する | 確認したあとに GitHub の設定が変わった場合 |

## 4. 主な決定事項

| 決定 | 理由 |
|---|---|
| 再帰的な削除（`rm -r`）・ワイルドカード付きの `rm`・ゴミ箱に入れるコマンドを禁止。ファイルは 1 つずつ確認して消し、フォルダはユーザーが消す | 元に戻せない一括削除を防ぐ。ゴミ箱も、消す前に確認することに統一するため使わない |
| main / develop への直接の push・commit を禁止。作業ブランチから develop への PR で取り込み、マージは人が行う | 変更を必ず PR で見てから取り込むため |
| main / develop にいるときの merge / cherry-pick / revert / am / rebase も禁止 | 手元の main / develop に直接変更を入れないため（`git pull` は許可） |
| 最初のコミット（コミットが 1 つもないリポジトリ）だけは main で許可 | develop を作るため |
| remote が 1 つもない（`git remote` が空の）リポジトリでは、main / develop での commit・merge・cherry-pick・revert・am・rebase を許可。push と remote の追加は禁止のまま。`git remote` が失敗したときと、`--git-dir`・`GIT_DIR`・`eval`・`xargs` など対象を確かめられない形は例外にしない | GitHub に上げない学習用のリポジトリには守る対象がなく、開発が止まるため（Q-017） |
| ローカルの `git commit`・`git rebase`・`git branch -d`・`git rm`（1 ファイル）は確認なし（ask に入れない）。`git rm -r` / `-f` は禁止のまま。`git checkout --`・`git restore`・`git stash drop` / `clear`・`git config`・push・PR の作成は確認を残す | どれも git の履歴から元に戻せ、毎回の確認が作業の妨げになっていたため。コミットしていない変更が消える操作と、外に出る操作は確認を残す（Q-009） |
| main / develop の最初の push はユーザーが `--no-verify` で行う | git のフックが止めるため。Claude には `--no-verify` を使わせない |
| `core.hooksPath` は `.githooks` にだけ設定できる | git のフックを Claude が外せないようにするため |
| `.githooks` の作成と `git config core.hooksPath .githooks` はユーザーが行う | ユーザー全体で `Edit(./.githooks/**)` を拒否しているため、サンドボックスがそのパスを塞ぎ、Claude は作れない。また、サンドボックスは `.git/config` への書き込みを保護している。どちらも、Claude が git のフックを外せないようにする仕組みとして意図どおり |
| 雛形の `.gitignore` に「サンドボックスの目印」（`.bashrc`、`.gitconfig`、`.vscode` など）を入れる | サンドボックスは書き換えを禁止したファイルを空の特殊ファイルで塞ぐ。git がこれを拾うと `git add -A` が失敗するため |
| 雛形の README は「使う人」向けにし、節の順を決めておく：概要 → 主な機能 → 動作環境 → インストール → 使い方 → 設定とデータの保存先（あれば）→ アンインストール（あれば）→ ライセンス → 開発に参加する人へ。開発向け（開発に必要なツール・セットアップとビルド・テストと CI・ドキュメント一覧・ブランチ運用・Claude Code の起動方法・開発環境のトラブル）は雛形の `docs/development.md` に分ける。雛形の `docs/03_usage.md` は使う人向けの詳しい使い方（起動と終了・基本の操作・設定・よくあるトラブル）に絞り、開発向けの章は development.md へ移した（重複させない）。実装に合わせて埋める節は、実装前は「（実装したら書く）」を置き、書き方の例を HTML コメントで添える。雛形の CLAUDE.md で、使い方・機能が変わったら README と docs/03_usage.md を、開発の手順が変わったら docs/development.md を更新し、作業の終わりに README・03_usage.md・development.md に「（実装したら書く）」が残っていないかを grep で見て（要らない節は消す）、埋めた節が実装と合っているかを見るようにした | pin-memo で、実装し終えたのに README が雛形のまま残ったため（Q-011）。そのあと、README が開発向けの情報になっていると指摘があり、最初に読む「使う人」向けにして、開発向けを分けた（Q-012） |
| `/new-project` の途中でライセンスを聞く。選択肢は MIT（既定）・Apache-2.0・MIT OR Apache-2.0・GPL-3.0-only・付けない（表記は SPDX にそろえる）。本文はどれも `template-licenses/` の型（`MIT`・`Apache-2.0`・`GPL-3.0-only`）からコピーする。Apache-2.0 と GPL-3.0-only の型は、Arch の `licenses` パッケージ（20240728-1）の `/usr/share/licenses/spdx/Apache-2.0.txt`・`GPL-3.0-only.txt` をそのままコピーしたもの。著作権者は `git config user.name`（メールアドレスは使わない）で、記号が入っても壊れないよう sed ではなく Edit ツールで入れる。年は今年。「付けない」なら README のライセンスの節を「ライセンスは未定」にする | ライセンスがないと、ほかの人は使ってよいか判断できないため。既定はユーザーの決定。長い本文を記憶から書くと公式と食い違うおそれがあり、ネットから取ってくる手順は取得したものの即実行と同じ危うさがあるため、リポジトリに入れる時点で一度だけ確かめた型を使う。型は `template/` の外に置き、雛形のコピーで紛れ込まないようにした（Q-012） |
| PR のマージ、リポジトリの削除・設定変更、ブランチ保護の変更は Claude に禁止。例外は、まとめ用ブランチ（`batch/〜`）向けで条件を満たす PR のマージだけ（7 章） | 取り込みや公開範囲・保護の判断は人が行うため。develop・main へのマージは例外なく人が行う |
| 雛形のプロジェクトでは、Q&A ログを `docs/qa/Q-XXX.md`（1 件 1 ファイル）、変更履歴を `changes/<ブランチ名>.md`（PR ごとに 1 ファイル）に書く。一覧（`docs/04_qa_log.md`）と `CHANGELOG.md` はスクリプトで作る | 並行する PR が同じファイルの同じ場所に書き足し、毎回ぶつかっていたため（Q-015、7 章） |
| 権限チェックを飛ばすモードを禁止 | すべての確認が素通りになるため |
| テンプレートリポジトリは Public にする | 無料プランで GitHub のブランチ保護を使うため |
| プロジェクトのサンドボックスで、`git push` / `fetch` / `pull` と、`gh` の一部（PR の作成・閲覧、リポジトリの作成、ログイン状態の確認）は外で動かす | サンドボックス内では gh の認証情報を読めないため。広い指定（`gh *`）は避けた |
| `pacman` / `yay` / `systemctl` は、ユーザー全体では「確認」、プロジェクトでは「拒否」 | デスクトップの設定作業では必要になるため |
| 環境変数の例ファイルは `env.example`（`.env.example` ではない） | `.env.*` を一律に読み書き禁止にしているため |
| 利用状況の送信を停止、履歴は 180 日 | ユーザーの希望 |

## 5. Trail of Bits の設定から取り込まなかったもの

- macOS 用のパス（`~/Library/...`）。Linux なので意味がない。Linux のパスワード保管庫（`~/.local/share/keyrings`）に置き換えた。
- `~/.npm/**` の読み取り禁止。npm のエラーログの確認に必要なため。認証情報の入る `~/.npmrc` は禁止した。
- エージェントチームの実験的な設定と、ステータスライン。安全とは関係ないため。

## 6. GitHub 側の守りと、その確認

### 6.1 考え方

- **本当の守りは GitHub 側に置く**：ブランチ保護（ruleset）と、権限を絞った Claude 用のトークン。PC 側の設定がすり抜けられても、ここで止まる。
- **ローカルは、それを確認して補う**：GitHub 側の守りが有効なことを、Claude が push する前に安全フックで確かめる。
- **トークンを Claude から隠し切ろうとしない**：Claude は、トークンを使う道具（gh / git）を実行できる。そのため、トークンの文字列を完全に隠すことは難しい。トークンを渡す仕組み（ラッパー）は入れず、「漏れても被害が小さいトークン」にする。

### 6.2 push 前の保護の確認（安全フック）

- **対象**：`git push`、`gh pr create`。
- **確認する内容**（push 先リポジトリの main と develop）：

  | 確認項目 | 足りないときに起きること |
  |---|---|
  | `pull_request`・`non_fast_forward`・`deletion` のルールがかかっている | PR を経ずに入れる。強制 push やブランチ削除ができる |
  | ruleset が `active`（`evaluate` ではない） | ルールがあっても何も止めない |
  | 自分が例外（bypass）になっていない（`current_user_can_bypass` が `never`） | 管理者が例外だと、Claude の操作も素通りする |
  | 無料プランの Private リポジトリではない | ルールが効かない |

- **使う API**：ブランチにかかっているルールは `GET /repos/{owner}/{repo}/rules/branches/{branch}` で取る（読み取り権限で使える）。
- **足りないとき**：コマンドを止め、GitHub の画面のどこで何を設定すればよいかを表示する。Claude はそれをユーザーに伝える。
- **確認できないとき**（オフライン、認証切れ、API のエラー）：コマンドを止め、ユーザーに聞く。黙って通さない。
- **頻度**：毎回確認する。
- **限界**：確認するのは実行の直前の状態。そのあとに GitHub の設定が変わった場合は追えない。

### 6.3 Claude 用のトークン（Fine-grained PAT）

- ユーザーが GitHub の画面で発行する。Claude にトークンの文字列を見せない。
- **対象**：All repositories（2026-12-09 に「選んだリポジトリだけ」から変更。6.10）。
  - 変えた理由：新しいリポジトリのたびに、GitHub の画面でトークンの対象に足す手間をなくすため（API では足せない）。
  - 受け入れた危険：保護（ruleset）のない古いリポジトリにも Claude の push が届く。`git push` は安全フックの push 前の保護の確認（6.2）で止まり、`gh api` の書き込みは安全フックが止める。サンドボックスの中からは `~/.config/gh` とキーリングを読めない。古い Public のリポジトリには `protect-existing-repos.sh`（6.10）で保護をかける。無料プランの Private は ruleset が使えず、守りはローカルだけ。
- **権限**：Contents（読み書き）、Pull requests（読み書き）、Metadata（読み取り）だけ。Administration と Workflows は付けない。
- **有効期限**：30〜90 日。
- **できなくなること**：リポジトリの作成、設定やブランチ保護の変更、ワークフローの変更。これらはユーザーが行う。
- ユーザー自身の gh のログイン情報（`~/.config/gh`）は権限が広いので、これまでどおり Claude には読ませない。

### 6.4 GitHub 側で追加する設定（ユーザーが画面で行う）

| 設定 | 場所 | 理由 |
|---|---|---|
| シークレットスキャンの push 保護 | Settings → Code security | トークンなどを含む push を GitHub が止める |
| Actions の既定の権限を読み取りのみにする。Actions による PR の作成・承認を許可しない | Settings → Actions → General | ワークフロー経由で権限が広がるのを防ぐ |
| 既定のブランチを develop にする | Settings → General | PR の向き先の間違いを防ぐ |
| 自動マージをオフにする | Settings → General | Claude が PR に自動マージを仕込めないようにする |
| マージしたら元のブランチを自動で消す（Automatically delete head branches） | Settings → General | マージ済みの作業ブランチが GitHub に残り続けないようにする（2026-12-10 から。セットアップのスクリプトが入れる。6.10） |
| メールアドレスを含む push を拒否する | 個人の Settings → Emails | 個人のメールアドレスの公開を防ぐ |

これらは `/new-project` の手順に入れ、`/safety-rules` の点検で確認できるものは確認する。

### 6.5 ローカルの権限ルールの追加

| 区分 | コマンド |
|---|---|
| 許可（読み取りだけ） | `gh pr view` / `gh pr list` / `gh pr checks` / `gh run view` / `gh issue view` |
| 確認を出す | `git push`（作業ブランチだけ）、`gh pr create`、`gh pr comment`、`gh pr edit`、`gh pr ready` |
| 禁止（追加） | `gh auth token`・`gh auth login`・`gh auth logout`、`gh secret`、`gh api` の書き込み（`-X` / `--method` で GET 以外）、`gh release delete`、`gh workflow run`、`gh repo set-default`、`gh ruleset`、`git remote add` / `set-url`、`git config credential.*`、コメントの削除（`gh issue comment` / `gh pr comment` の `--delete-last`。2026-12-10 から。安全フックでも、`gh -R owner/repo` のような前置きのオプションや `&&` の途中にあっても止める。消したコメントは戻せないため。コメントを書くことは今までどおり） |
| 禁止（今までどおり） | PR のマージ、リポジトリの削除・設定変更、ブランチ保護を変える API、強制 push、main / develop への push |

### 6.5.1 サンドボックスの外で動かすコマンド（プロジェクトの設定）

サンドボックスの中では `~/.config/gh` が隠されるため、gh に GitHub の認証が渡らない。GitHub と通信するコマンドは、雛形のプロジェクト用の設定（`global/skills/new-project/template-claude/settings.json`）の `sandbox.excludedCommands` に挙げて、サンドボックスの外で動かす。ユーザー全体の設定（`global/settings.json`）には `sandbox` の欄がない。

| 区分 | コマンド |
|---|---|
| git の通信 | `git push` / `git fetch` / `git pull` |
| gh（PR・Actions） | `gh auth status`、`gh pr create` / `view` / `list` / `checks` / `comment` / `edit` / `ready` / `merge`、`gh run view`（merge は 2026-12-11 から。batch/〜 向けの PR を Claude がマージするため。通すかどうかは安全フック `batch_merge_gate` が決める。Q-016）。読むだけの `gh pr diff`・`gh run list`（2026-12-30 から。Q-018） |
| gh（イシュー） | `gh issue create` / `view` / `list` / `comment` / `edit`（create・list・comment・edit は 2026-12-10 から。Q-013） |

`gh issue close` / `delete` / `transfer` / `lock` などは入れない。`gh *` のような広い指定もしない。

### 6.6 その他

- **pre-push でのシークレット検査**：`.githooks/pre-push` で gitleaks を動かす。GitHub 側の push 保護と二重にする。gitleaks のインストールと `.githooks` の変更はユーザーが行う。
- **トークンの期限の管理**：GitHub の API の応答には、トークンの期限（`github-authentication-token-expiration`）が入る。`/safety-rules` の点検で残りの日数を表示し、7 日を切ったら知らせる。

### 6.7 トークンの使わせ方

- この PC の gh のログインそのものを、Claude 用のトークンにする（`gh auth login --with-token`）。git も gh 経由で同じトークンを使う。
- ユーザーはローカルの gh をほとんど使わないため、ユーザー側の権限も狭くてよい。リポジトリの作成、ブランチ保護の登録、設定の変更は GitHub の画面で行う。
- ~~トークンの対象は「選んだリポジトリだけ」なので、新しいリポジトリを作るたびに、ユーザーが GitHub の画面でトークンの対象に足す。~~ → 2026-12-09 に All repositories に変更（6.3）。
- リポジトリの作成と設定は、キーリングに保存した管理用のトークンで `github-setup.sh` が行う（6.10）。

### 6.8 実装の形

- 保護の確認は `check-remote-protection.sh`（`~/.claude/hooks/`）にまとめ、安全フックと `/safety-rules` の点検の両方から呼ぶ。
- 確認する相手は、`git push` なら push 先のリモート（指定がなければ現在のブランチの upstream、なければ origin）、`gh pr create` なら `-R` で指定したリポジトリ（指定がなければ gh の既定、upstream、origin の順）。
- 安全フックの時間切れ（タイムアウト）は 10 秒から 30 秒に延ばす。GitHub への問い合わせを毎回行うため。時間切れのときもコマンドは止まる。
- Private リポジトリは、ruleset があれば Public と同じに確認する。なければ、止めずに毎回ユーザーに確認を出す（6.10）。
- 見るのは ruleset だけ。昔からのブランチ保護（classic branch protection）は読むのに Administration の権限が要るため、見ない（ruleset がなければ「足りない」と判定する）。
- テストでは、本物の gh の代わりに偽の gh（`PATH` の先頭に置く）を使い、ネットワークに出ずに GitHub 側の状態を切り替える。
- `gh api` の書き込みは、`-X` / `--method` で GET・HEAD 以外を指定した場合に加え、`-f` / `-F` / `--input` で値を渡した場合（gh が自動で POST にする）も止める。

### 6.10 GitHub のセットアップスクリプト（`github-setup.sh`）

新しいプロジェクトを GitHub に上げるときの画面での作業を、1 回のスクリプトにまとめる。ユーザーが自分のターミナルで、プロジェクトのフォルダで実行する。ユーザーの手作業は「3. 上げる内容の確認」の Enter だけ（2026-12-09 から。それまではブラウザでの管理用ログインと、トークンの対象への追加もあった）。

```
bash ~/.claude/skills/new-project/scripts/github-setup.sh [--private] [リポジトリ名]
```

| 手順 | 内容 | Private（無料プラン）のとき |
|---|---|---|
| 1. 前提の確認 | git リポジトリか、main と develop があるか、gh・jq・gitleaks・secret-tool があるか、origin がまだないか、管理用トークンがキーリングにあり GitHub に入れるか | 同じ |
| 2. 秘密情報の検査 | 全履歴を gitleaks で調べる（最初の push は `--no-verify` でフックを飛ばすため） | 同じ |
| 3. 上げる内容の確認 | リポジトリ（`owner/名前`）・公開範囲・ファイルの一覧を表示し、Enter で進む | 同じ |
| 4. リポジトリの作成 | 管理用トークンで作成し、origin を足す | `--private` で作る |
| 5. 最初の push | main と develop を Claude 用のトークンで push する。失敗したら「Claude 用のトークンが All repositories になっているか」を表示して、Enter でやり直す | 同じ |
| 6. GitHub の設定 | ruleset、シークレットスキャンの push 保護、Actions の権限、既定のブランチ、自動マージのオフ、マージしたら元のブランチを自動で消す（`delete_branch_on_merge`。2026-12-10 から） | ruleset と push 保護は試して、断られたら飛ばす |
| 7. 確認 | `check-remote-protection.sh` を Claude 用のトークンで実行する | 「GitHub 側の保護なし」と表示する |

- **管理用のトークン**（2026-12-09 から。それまでは一時フォルダへの `gh auth login --web`）：
  - ユーザーが 1 回だけ作る Fine-grained PAT。Repository access は All repositories、権限は Administration（Read and write）だけ（Metadata の読み取りは自動で付く）。使う API と必要な権限は次のとおり（GitHub の「Permissions required for fine-grained personal access tokens」による）。
    | API | 権限 |
    |---|---|
    | リポジトリの作成（`POST /user/repos`） | Administration（書き込み）。ドキュメントでは「Repository creation」の欄にも出ている（6.9） |
    | ruleset の登録（`POST /repos/{owner}/{repo}/rulesets`） | Administration（書き込み） |
    | リポジトリの設定の変更（既定のブランチ・自動マージ・ブランチの自動削除・シークレットスキャン。`PATCH /repos/{owner}/{repo}`） | Administration（書き込み） |
    | Actions の権限（`PUT .../actions/permissions/workflow`） | Administration（書き込み） |
    | リポジトリの一覧・ruleset の一覧・ブランチのルールの読み取り | Metadata（読み取り） |
  - 保存先はキーリング：`secret-tool store --label="GitHub admin token (github-setup)" service github-setup account admin`（ユーザーが自分のターミナルで、トークンを貼り付けて入れる）。gh 自身のキーリングの項目とは別なので、Claude 用のトークンのログインを上書きしない。
  - スクリプトは `secret-tool lookup service github-setup account admin` で読み、シェル変数（export しない）に入れる。管理用の gh の呼び出しにだけ `GH_TOKEN=` で渡す。
  - 見つからない・GitHub に入れない（期限切れ・取り消し）ときは、作り方と保存のコマンドを表示して中止する。ブラウザでのログインに戻す道は残さない（2 つの道を保守しないため）。
  - 期限はユーザーが決める。切れたら同じ手順で作り直して保存し直す。
- **既存のリポジトリの保護とブランチの自動削除（`protect-existing-repos.sh`。入れ済みのものは飛ばすので、何度実行してもよい）**：Claude 用のトークンを All repositories にすると、保護のない古いリポジトリにも push が届く。安全フックの push 前の確認で止まるが、GitHub 側にも保護をかけておく。
  ```
  bash ~/.claude/skills/new-project/scripts/protect-existing-repos.sh [--include-forks]
  ```
  - 管理用トークンで自分が持ち主のリポジトリを一覧にし、次のように分ける。かけるものの一覧を見せて、Enter で登録する。登録のあと、ブランチのルールを読み直して確かめる。
    | 種類 | 扱い |
    |---|---|
    | Public で、main / develop に必要なルール（PR 必須・強制 push 禁止・削除禁止）が有効でない | `protect-main-develop.json` と同じ ruleset を登録する |
    | 保護済み | 何もしない |
    | Private | 「保護できない（無料プラン）」と出すだけ |
    | アーカイブ済み | 何もしない（読み取り専用で push できないため） |
    | fork | 既定は対象外（上流と同期する「Sync fork」などを PR 必須が止めるため）。`--include-forks` で対象にする |
    | 同じ名前（protect-main-develop）の ruleset があるのに有効でない（無効・試験モード・内容が違う） | 上書きせず、GitHub の画面で直すよう出す（同じ名前では登録できないため） |
    | 状態が読めない | 何もしない |
  - **develop がないリポジトリ**にもかける。ruleset は名前（`refs/heads/develop`）で当たるので、ブランチがなくても害はなく、あとで作った develop も守られる。ブランチのルールの API もブランチがなくてもよい（GitHub のドキュメント：「The branch does not need to exist」）。あとから develop を push で作るときに PR 必須に断られるかは確かめていない（6.9）。断られたら GitHub の画面で作る。
  - **既定のブランチが main / develop でないもの**（master など）にもかけるが、既定のブランチ自体は守られない、と一覧に出す。
  - **マージしたら元のブランチを自動で消す（`delete_branch_on_merge`。2026-12-10 から）**：ruleset と同じ対象（Public。アーカイブ済みと fork は除く。`--include-forks` で fork も）について、`GET repos/{owner}/{repo}` の `delete_branch_on_merge` を読み、オフのものを一覧に出す。ruleset と同じ確認（Enter）のあと、管理用トークンで `PATCH repos/{owner}/{repo}`（`delete_branch_on_merge=true`）を流し、読み直して確かめる。オン済み・読めないものは何もしない。保護済みで ruleset を登録しないリポジトリも、この設定の対象にする。結果は「入れた・飛ばした・失敗」の件数と、失敗の一覧で出す。
- **Claude に実行させない・管理用トークンを使わせない守り**：
  - 2 つのスクリプト自身が、環境変数 `CLAUDECODE` があれば何もせずに終了する。
  - 安全フックと権限ルールで、2 つのスクリプトの実行を止める。
  - 安全フックと権限ルールで、gh を別のログインやトークンで動かす指定（`GH_CONFIG_DIR=`、`GH_TOKEN=`、`GITHUB_TOKEN=` など）を止める。
  - 安全フックと権限ルールで、`secret-tool` によるキーリングの読み書き（`lookup` / `search` / `store` / `clear` など）を止める。
  - サンドボックスの中からは、キーリング（D-Bus の Secret Service）に届かない。
- **Private で GitHub 側の保護がないとき**：`check-remote-protection.sh` は終了コード 3 を返す。安全フックは止めずに、毎回ユーザーに確認を出す（理由として「GitHub 側の保護がなく、ローカルの守りだけ」と表示する）。有料プランで ruleset がある Private は、Public と同じに扱う。
- **残る危険**：
  - Private では GitHub 側の最後の砦がない。Claude が安全フックをすり抜ける書き方をした場合、トークンの Contents の書き込み権限で develop や main に直接書き込める余地がある。All repositories にしたので、この余地はすべての Private のリポジトリに広がる。確認のたびに、push 先をユーザーが見る。
  - 管理用トークンは、ログインしている間ずっとキーリングにある。サンドボックスのないセッションで、Claude がスクリプトに書いて実行する・別の言語のライブラリ（Python の keyring など）から読む、といった書き方は正規表現では塞げない（6.11 の限界と同じ）。

### 6.9 要検証（実際の環境で確かめる）

- 安全フックの中から gh を使えるか。フックはサンドボックスの外で動くはずだが、プロジェクト（サンドボックスあり）で実際に試す。
- ~~`current_user_can_bypass` が、Claude 用のトークン（Administration なし）でも読めるか~~ → 2026-11-01 に確認済み。Claude 用のトークン（Contents・Pull requests・Metadata だけ）で、このリポジトリの保護の確認が「保護あり」になった。Administration は不要。
- シークレットスキャンの push 保護が有効か。Claude 用のトークンでは `security_and_analysis` が読めないため、GitHub の画面で確かめる。
- 管理用トークン（Administration の読み書きだけ）で、リポジトリの作成（`POST /user/repos`）ができるか。GitHub のドキュメントでは「Administration」と「Repository creation」の両方の欄に出ている。断られたら、トークンの画面に「Repository creation」があれば足す（スクリプトもそう表示する）。
- `protect-existing-repos.sh` で develop がないリポジトリに ruleset をかけたあと、develop を `git push` で作れるか（PR 必須のルールが、ブランチの作成も止めるか）。

### 6.11 すり抜けへの備え（コマンドの正規化）

2026-11-01 の検証（[qa_log.md](qa_log.md) の Q-007）で、安全フックの正規表現をすり抜ける書き方が見つかった。書き方ごとにルールを足すのではなく、判定の前にコマンドを次のように「正規化」し、すべてのルールが同じ形を見るようにする。

| 正規化 | 例 | 正規化しないと起きること |
|---|---|---|
| 引用符（`'` `"`）とバックスラッシュを取り除く | `"gh" pr merge`、`g''h pr merge`、`\gh pr merge` → `gh pr merge` | 引用符で区切るだけでルールに当たらない |
| コマンドのパスを取り除く | `/usr/bin/gh`、`/usr/bin/git` → `gh`、`git` | フルパスで書くとルールに当たらない |
| git の全体オプションを取り除く | `git -C dir push`、`git -c x=y push`、`git --no-pager push` → `git push` | push と判定されず、main / develop の確認と GitHub 側の保護の確認を飛ばす。権限ルールの確認も出ない |
| 全体オプションの値が引用符で囲まれていれば、先に 1 語にまとめる | `git -C "a b" push -f` → `git push -f` | 空白で値が分かれて `git b push` の形になり、push と判定されない |

#### 操作先のブランチ（2026-12-10、Q-009）

main / develop での commit・rebase などの禁止は、もともとセッションの作業フォルダ（入力の `cwd`）のブランチだけで判定していた。そのため `git -C <develop のチェックアウト> rebase …` や `cd <develop のチェックアウト> && git commit …` は止まらなかった（commit は `.githooks/pre-commit` が止めるが、rebase には守りがなかった）。

- commit / rebase / merge / cherry-pick / revert / am / push を含むコマンドで、`cd` / `pushd` か `-C` / `--git-dir` があるときは、元のコマンドを引用符を解きながら語に分け、操作先を追う。
  - `cd <パス>` は、`&&`・`;`・`|`・改行のあとの git にも効くものとして扱う。
  - `git -C <パス>`（複数の `-C` は順に重ねる）と `--git-dir <パス>` を見る。相対パスは `cwd`（または直前の `cd` の先）を起点に解く。
- 操作先が main / develop なら、`cwd` のときと同じ扱い・同じ文言で止める（コミットが 1 つもないリポジトリの最初のコミットは許可）。リベース中で HEAD が切り離されているときは、リベース前のブランチで判定する。
- 安全側に倒すもの：パスが存在しない、git のリポジトリでない、ブランチが読めない、`~` や `$` が入っていて展開できない、引数のない `cd`。これらは止める（絶対パスで書き直せば通る）。
- `cwd` での判定はそのまま残す（作業フォルダが develop なら、`cd <作業ブランチ>` しても止まる）。

- 正規化はルールに当たる範囲を広げるだけで、狭めない（引用符の中の文字も、もともと正規表現の対象だった）。
- `git -c` で設定を渡す書き方のうち、フックの場所（`core.hooksPath`）・認証情報（`credential`）・push 先（`insteadOf`、`url`）を変えるものは止める。正規化で `-c` が消える前の、元のコマンドで調べる。
- gh のルールでは、コマンドの後ろの区切りに、空白だけでなく `)` `` ` `` `|` `;` なども認める（`$(gh auth token)` を止めるため）。
- 次も止める対象に足す：
  - トークンを表示する別の方法：`gh auth status --show-token`（`-t`）、`git credential`（`fill` など）
  - 検査を逃れる道になるもの：`gh alias set` / `gh alias import`（`gh pr merge` などに別名を付けられる）、`gh extension install` / `upgrade` / `exec`（任意のプログラムを入れて動かせる）
- 権限ルールにも、`git -C * push *` / `git -c * push *` の確認と、上の禁止を足す。
- **限界**：スクリプトに書いて実行する、別の言語から呼ぶ、変数でコマンド名を組み立てる、などは正規表現では塞げない。最後の守りは GitHub 側（ruleset と権限を絞ったトークン）に置く（6.1）。ただし、ruleset の PR 必須は承認 0 件なので、ローカルの守りをすり抜けた場合、Claude 用のトークンで PR をマージできる。1 人で使うリポジトリでは承認を必須にできないため、残る危険として受け入れる。

## 7. 並行する作業：まとめ用ブランチと記録の 1 件 1 ファイル（2026-12-11、Q-015）

pin-memo で並行した PR が毎回ぶつかり、ユーザーがそのたびに複数の PR をマージしていた。ユーザーは最後の状態しか見ないので、小さな PR は Claude がまとめ用ブランチに集め、develop への PR を 1 つにする。

### 7.1 記録の 1 件 1 ファイル（雛形）

| 記録 | 書く場所 | まとめ方 |
|---|---|---|
| Q&A ログ | `docs/qa/Q-XXX.md` | `scripts/gen-qa-index.sh` が各ファイルの 1 行目（`# Q-XXX: 件名（YYYY-MM-DD）`）から一覧 `docs/04_qa_log.md` を作る。一覧はコミットし、CI（雛形の `.github/workflows/docs.yml`）が `--check` で最新かを確かめる。古ければ落ちて、直し方のコマンドを出す |
| 変更履歴 | `changes/<ブランチ名の / を - にしたもの>.md` | 見出しは CHANGELOG の区分（追加・変更・修正・削除・セキュリティ）。リリースのときに `scripts/collect-changes.sh <版>` が区分ごとにまとめて `CHANGELOG.md` の `[Unreleased]` の後に `## [版] - 日付` を足し、かけらを消す |

- スクリプトは bash と標準のコマンド（awk・find・sort・diff）だけで書いた（依存を増やさない）。
- 一覧は生成物なので、並行する PR で一覧だけがぶつかることは残る。そのときは手で直さず、取り込み直してスクリプトで作り直す（機械的に直せるので、ユーザーの手は要らない）。Q&A の番号がぶつかったら、あとから入れる方が付け直す。
- 一覧のファイル名は `docs/04_qa_log.md` のまま（README・設計書からのリンクと、docs の番号の並びを変えないため）。
- このリポジトリ自体の記録（`docs/qa_log.md`・`CHANGELOG.md`）は、今までどおり 1 ファイルに書く。

### 7.2 まとめ用ブランチ（batch/〜）の流れ

1. 並行する作業が 2 つ以上あるとき、develop の最新から `batch/<名前>` を切って push する。
2. 各作業は `batch/<名前>` から作業ブランチを切り、`batch/<名前>` へ PR を出す。雛形の CI は `pull_request` の `batch/**` でも動く。
3. CI が全部通り、レビューで「直すべき」指摘が 0 なら、Claude が batch へマージしてよい。
4. 最後に `batch/<名前>` → `develop` の PR を 1 つ出し、それだけをユーザーがマージする。
5. develop に入ったら batch を片付ける。

### 7.3 安全フックの例外（`batch_merge_gate`）

`gh pr merge` は今までどおり止める。次をすべて満たすときだけ通し、1 つでも満たさない・確かめられないときは止める。

1. コマンドが `gh pr merge <番号> (--squash|--merge|--rebase) [--delete-branch] --match-head-commit <40 桁の SHA>` の形だけ（正規化する前の生のコマンドで照合。ほかのコマンドとつながない。`--admin`・`--auto`・`-R` などは付けられない）。
2. `gh pr view <番号> --json baseRefName,...` で読んだ向き先が `batch/` で始まる。
3. 元が同じリポジトリの作業ブランチ（`feature/`・`fix/`・`docs/`）。開いていて、下書きでない。
4. PR の先頭のコミットが指定の SHA と同じ（確かめたあとに push されたものを取り込まない）。
5. `statusCheckRollup` が 1 つ以上あり、全部が完了・成功（skipped・neutral は可。成功が 1 つ以上）。

- 「レビューで直すべき指摘が 0」は機械では確かめられないので、雛形の CLAUDE.md のルールで守る。
- ユーザー全体の `settings.json` の deny から `Bash(gh pr merge *)` を外した（権限ルールの deny はフックより先に止めるため、例外を通すには外す必要がある）。判断は安全フックだけで行う。
- **何が危なくなるか**: Claude が batch/〜 へのマージを人の目を通さずに行える。ただし、入るのは CI が全部成功した作業ブランチの PR だけで、batch/〜 → develop の PR は人がマージするので、develop・main には人が見たものしか入らない。CI のない（結果が 1 つもない）リポジトリではマージできない。
- **残る弱み**: batch/〜 は GitHub の ruleset で守っていないので、batch/〜 への直接の push はフックでも git のフックでも止まらない（CLAUDE.md のルールで禁じている）。CI の中身を甘くする PR（`.github/` を変えるもの）も、batch へは条件を満たせば入る。どちらも、最後の batch/〜 → develop の PR で人が見る。
- ユーザーの `~/.claude` の安全フックには、別に「自動化の対象のリポジトリ」の develop 向けの例外（`merge_gate`）が入っている。このリポジトリの `guard-bash.sh` にはまだ入っていないので、写すときは `batch_merge_gate` を `merge_gate` より先に呼び、batch/ 向けならそちらで判断する形にする。

## 8. 雛形の CI（2026-12-30、Q-018）

`.github/workflows/ci.yml` が、PR と develop・main への push で 5 つの段階を流す。手元では `bash .github/ci/run.sh all` で同じものが流れる。

| 段階 | 流すもの | 「なし」（`none`）にできるか |
|---|---|---|
| `unit`・`integration` | `.github/merge-gate.json` の `run` に書いたテスト | 理由を書けばできる。ただし、コードがあるのに `unit` が `none` なら失敗 |
| `formal` | TLA+（`X.tla` と同じ名前の `X.cfg`）を TLC で流す。ほかの道具の仕様は、`run` に流し方を書くまで失敗 | 仕様がなければできる |
| `static` | JSON とシェルスクリプトの点検。lint・型チェック・ビルドは `run` に足す | できる |
| `secrets` | gitleaks で全履歴を調べる | できない |

- `ci-ok` が全部の結果をまとめる。ruleset の必須のチェックには、これを 1 つ入れればよい（設定はユーザーが行う）。`protect-main-develop.json` には入れていない。CI のない既存のリポジトリにも同じ ruleset をかけるので、入れるとマージできなくなるため。
- 権限は `contents: read` だけ。secret は使わない。外部の Action は SHA で、取得する道具（gitleaks・TLC）は版と SHA-256 で固定する。
- `jobs` には、その段階を受け持つ CI のジョブの名前を書く。安全フックの側の関門が、マージの前にその成功を確かめるのに使う。`protect` には、人がマージする場所（パスの先頭）を書く。
- すでに作ったプロジェクトには自動では入らない。入れるときは、`.github/ci/`・`.github/merge-gate.json`・`.github/workflows/ci.yml` を写し、`run` と `jobs` を書く。
