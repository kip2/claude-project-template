# Q&A ログ

相談内容・質問・回答・決定事項を時系列で残す。新しいものを下に追記する。

このリポジトリを作るまでの詳しい相談は、最初 line-bot プロジェクトの中で行っていた。その記録は [qa_log_line-bot.md](qa_log_line-bot.md)、計画書と導入の記録は [setup_plan.md](setup_plan.md) にある（2026-10-24 に line-bot から移管）。

---

## Q-001: このリポジトリを作った経緯（2026-10-24）

- **相談**: プロジェクトごとに安全ルールやドキュメントの雛形を作るのは手間。同じようなテンプレートはないか。
- **回答/検討**:
  - 部分的なものはあった（Anthropic 公式の devcontainer、Trail of Bits の推奨設定、git の誤操作を止める skill など）。ただ、ドキュメント一式と安全設定をまとめたものは見つからなかった。
  - そこで、最初のプロジェクトで作った設定を、自分用のテンプレートにすることにした。
- **決定**:
  - GitHub のリポジトリ `claude-project-template` に置く。GitHub のブランチ保護を使うため Public にする。
  - Trail of Bits の設定と git-guardrails のルールを取り込む。
  - `~/.claude` に入れる前に、入れる内容をすべてドキュメントにしてユーザーが確認する。シェルスクリプト（install.sh）は使わない。
  - 個々の決定は [design.md](design.md) の 4 章。

## Q-002: 判断事項への回答（2026-10-24）

- **決定**:
  - 権限チェックを飛ばすモードは使用禁止。
  - main への直接の push はやめる。develop を作って保護し、作業ブランチから develop への PR で取り込む。PR のマージはユーザーが行う。
  - シェル設定の編集は拒否。
  - Trail of Bits の、利用状況の送信を止める設定は入れる。
  - 会話の履歴は約半年（180 日）残す。
  - `rm -rf` はすべて止める。trash も禁止。消すときはフォルダ単位などで確認してから消す（ファイルは Claude が 1 つずつ確認して消し、フォルダはユーザーが消す）。

## Q-003: 置き場所と line-bot との切り分け（2026-10-24）

- **相談**: line-bot 自体は別のプロジェクト（LINE bot）で使いたい。テンプレートは別のディレクトリにして、一つ上の階層に置きたい。
- **決定**:
  - テンプレートは `~/Programfiles/Claude/claude-project-template`（line-bot と同じ階層）のままにする。
  - line-bot に残っていたテンプレート作りの記録（計画書、Q&A ログ Q-001〜Q-006）を、このリポジトリの `docs/` に移した。
  - line-bot は、新しい雛形からドキュメントを作り直し、LINE bot 専用のまっさらな状態にした。

## Q-004: GitHub への登録（2026-10-24）

- **相談**: このリポジトリを GitHub に登録したい。コミットのメールアドレスは Gmail でよいか。ダミーでもよいか。
- **回答/検討**:
  - Public リポジトリでは、コミットの作者のメールアドレスを誰でも読める。収集されてスパムの原因になり、一度 push すると消すには履歴の書き換えが要る。
  - ダミーのアドレスでも動くが、GitHub がコミットをアカウントに結びつけない（アイコン・草が付かない）。
  - GitHub の noreply アドレスなら、アドレスを隠したままアカウントに結びつく。
- **決定**:
  - `kip2/claude-project-template` を Public で作る。
  - コミットのメールアドレスは、このリポジトリだけ GitHub の noreply アドレスに設定する。
  - 最初の push は、設計どおりユーザーが `--no-verify` で行う。

## Q-005: GitHub 側の守りと、push 前の確認（2026-11-01）

- **相談**: ミスや暴走があっても GitHub 側で止まるようにしたい。ローカルの Claude の操作でも、関連するコマンドの前にリモートの保護が有効かを確認し、なっていなければユーザーに設定を頼むようにしたい。Claude 専用の権限を絞ったトークン、トークンを渡すラッパー、gh の権限ルールの追加（line-bot での相談）も取り込めるか。他に入れたほうがよいものはあるか。
- **回答/検討**:
  - 確認は安全フックの中で行うのがよい。Claude に ruleset の読み取りを許さずに済み、Claude が確認を飛ばせない。
  - ラッパーは、Claude がラッパー自体を実行できるため、トークンを完全には隠せない。トークンの文字列を Claude から隠し切ることは難しい。本当の守りは、権限を絞ったトークンと GitHub 側のルールに置く。
  - 追加で入れるとよいもの：シークレットスキャンの push 保護、Actions の権限を読み取りのみ、既定のブランチを develop、自動マージをオフ、メールアドレスを含む push の拒否、gh / git の権限ルールの追加、pre-push でのシークレット検査、トークンの期限の管理。
- **決定**:
  - push / PR 作成の前に、安全フックがリモートの保護を確認する。確認できなかったときは止めて、ユーザーに聞く。
  - Claude 専用の権限を絞ったトークン（Fine-grained PAT）を使う。ラッパーは入れない。
  - ユーザーはローカルの gh をほとんど使わないので、この PC の gh のログインそのものをそのトークンに置き換える。リポジトリの作成やブランチ保護の登録は GitHub の画面で行う。
  - 追加で挙げた項目はすべて入れる。
  - 詳細は [design.md](design.md) の 6 章。

## Q-006: GitHub の設定をスクリプトで 1 回で行う（2026-11-01）

- **相談**: 新しいプロジェクトのたびに、GitHub の画面を探しながら設定するのは面倒。管理用のログインを用意し、ruleset の登録などを 1 回で行うスクリプトにしたい。トークンの対象への追加は API でできないので、スクリプトがブラウザを開き、何をすればよいかをシェルに表示したい。Private のリポジトリも使いたいので、Private なら分岐して作業を続けてほしい。
- **回答/検討**:
  - Actions の権限と自動マージは、新しいリポジトリでは最初から安全な値になっている。それでもスクリプトで明示的に設定する。
  - 管理用のログインを PC に置きっぱなしにすると、強い権限の認証情報がずっと残る。スクリプトの間だけ一時フォルダにログインし、終わったら消す形にする。
  - トークンの対象に入っているかは、読み取りでは確かめられない（Public のリポジトリは対象外でも読める）。そこで、最初の push が通るかで確かめ、失敗したら手順を表示して待つ。
  - 無料プランの Private では、ruleset とシークレットスキャンの push 保護が使えない。スクリプトは試して、断られたら飛ばして続ける。GitHub 側の最後の砦がないため、守りはローカルだけになる。
  - Private で GitHub 側の保護がないとき、今の安全フックは Claude の push を必ず止める。そこで「毎回ユーザーに確認を出す」に変える。
- **決定**:
  - 管理用のログインは、スクリプトの間だけにする。
  - Private で GitHub 側の保護がないときは、Claude の push と PR 作成のたびに確認を出す（止めはしない）。
  - スクリプトは Claude には実行させない（安全フック、権限ルール、スクリプト自身の確認）。
  - 詳細は [design.md](design.md) の 6.10。

## Q-007: 安全装置が実際に働くかの検証（2026-11-01）

- **相談**: gh などの安全装置がちゃんと働くかを検証してほしい。
- **回答/検討**:
  - 働いていたもの：
    - `test-guard.sh` はリポジトリ版・`~/.claude` 版ともに 157 件すべて成功。`~/.claude` の中身（フック・skill・settings の権限とフック）はリポジトリと一致。
    - このセッションで実際に止まった：`gh pr merge`、`gh auth token`、`gh api -X DELETE`、`git push origin develop`、`GH_TOKEN=`、`github-setup.sh` の実行。
    - GitHub 側：main / develop の ruleset が有効で、自分は例外（bypass）ではない。既定のブランチは develop、自動マージはオフ。gh は Fine-grained のトークンで、git も `gh auth git-credential` 経由で同じトークンを使う。
    - `core.hooksPath` は `.githooks`。pre-push は main / develop への push を拒否する。
  - 見つかった穴（フックの正規表現をすり抜ける書き方）：
    1. `git -C . push` / `git -c x=y push` / `git --no-pager push`：安全フックが push と判定せず、main / develop の確認と GitHub 側の保護の確認を飛ばす。権限ルールの確認（`git push *`）も出ない。残る守りは pre-push と GitHub の ruleset だけ（無料プランの Private は pre-push だけ）。`git -C . commit` も同様（pre-commit で止まる）。
    2. `/usr/bin/gh pr merge`、`"gh" pr merge`：安全フックをすり抜ける（実地では権限の層で拒否された）。
    3. `$(gh auth token)`、`` `gh auth token` ``、`gh auth token|cat`（空白なし）：安全フックをすり抜ける（実地では権限の層で拒否された）。`gh auth status --show-token`、`git credential fill` もトークンを表示できるが、止めていない。
    4. `gh alias set`（マージなどを別名にできる）、`gh extension install`（任意のコードを入れる）を止めていない。
    5. スクリプトに書いて実行すると、フックは中身を見られない（検証自体がこの形で行えた）。正規表現では塞げない。
  - GitHub 側の残る危険：ruleset は「PR を経ること（承認 0 件）」なので、ローカルの守りをすり抜けた場合、Claude 用トークン（Contents・Pull requests の書き込み）で PR をマージできる。1 人で使うリポジトリでは承認を必須にできない。
  - 確かめられなかったもの：シークレットスキャンの push 保護（Claude 用トークンでは `security_and_analysis` が読めない）。design.md 6.9 の「サンドボックスありのプロジェクトで、フックから gh を使えるか」。
  - その他：トークンの期限が 2027-06-01 で、README の目安（30〜90 日）より長い。
- **決定**:
  - 穴の 1〜4 を塞ぐ。書き方ごとにルールを足すのではなく、判定の前にコマンドを正規化する（引用符・パス・git の全体オプションを取り除く）。権限ルールにも同じ禁止と確認を足す。
  - 5 と、GitHub 側で PR のマージを止められないことは、残る危険として受け入れる。
  - 詳細は [design.md](design.md) の 6.11。

## Q-008: GitHub のセットアップからブラウザでの操作をなくす（2026-12-09）

- **相談**: `github-setup.sh` は、新しいプロジェクトのたびに手作業が 3 回いる（内容確認の Enter、ブラウザでの管理用ログイン、ブラウザで Claude 用のトークンの対象に新しいリポジトリを足す）。毎回の手間をなくしたい。
- **回答/検討**:
  - トークンの対象にリポジトリを足すのは API ではできない。なくすには、Claude 用のトークンを All repositories にするしかない。
  - All repositories にすると、保護（ruleset）のない古いリポジトリにも Claude の push が届く。`git push` は安全フックの push 前の保護の確認で止まり、`gh api` の書き込みは安全フックが止める。サンドボックスの中からは `~/.config/gh` とキーリングを読めない。古い Public のリポジトリには、一回きりのスクリプトで保護をかける。
  - 管理用のログインは、Fine-grained PAT（All repositories、Administration の読み書き）を 1 回作ってキーリングに保存し、スクリプトが読む形にする。Claude には使わせない（スクリプトの `CLAUDECODE` の確認、安全フックと権限ルールでスクリプトの実行と `secret-tool` を止める）。
  - 無料プランの Private は ruleset が使えず、守りはローカルだけ。All repositories にしたので、すべての Private のリポジトリがこの状態になる。ユーザーは承知。
- **決定**:
  - 方針 B：内容確認の Enter だけ残し、ブラウザでの 2 つの操作をなくす。
  - Claude 用のトークンは All repositories（権限は今のまま）。管理用のトークンはキーリング（`service github-setup account admin`）。ブラウザでのログインに戻す道は残さない。
  - 既存のリポジトリ用に `protect-existing-repos.sh` を足す。アーカイブ済みは対象外、fork は `--include-forks` のときだけ、Private は「保護できない」と出すだけ。
  - 詳細は [design.md](design.md) の 6.3・6.10。
- **あとで行うこと（feature/automation-repos のリベース）**:
  - この変更を、未 push の `feature/automation-repos`（コミット b32e5b6。README・docs/design.md・guard-bash.sh・test-guard.sh・settings.json などを変える）より先に develop に入れた。あのブランチをあとで develop にリベースするときの注意を残す。
  - 2026-12-09 に `git merge-tree` で、この変更と b32e5b6 を合わせて調べた結果：**文字の上での衝突はない**。合わせた状態で `test-guard.sh` は 269 件（258 + 11）すべて成功、`settings.json` も JSON として読める。
  - 衝突はしないが、リベースのときに直すもの：
    1. テストの件数の記述：b32e5b6 は「合計 258 件」（design.md の 6.12、コミットの本文）、こちらは「207 件」（CHANGELOG）。合わせると 269 件になる。
    2. design.md の 6.12 の「Claude 用のトークン：対象のリポジトリには Actions: Read を足す」：Claude 用のトークンは All repositories になったので、Actions: Read を足すと、すべてのリポジトリに効く（リポジトリごとには選べない）。読み取りだけなので害は小さいが、6.12 の書き方を「トークンに Actions: Read を足す（All repositories なので全リポジトリに効く）」に直す。
    3. design.md の冒頭の「最終更新」：両方が触る（こちらは 2026-12-09）。リベース後の日付にする。
    4. guard-bash.sh：こちらは `secret-tool` の禁止を 1 行足し、セットアップスクリプトの 2 行に `protect-existing-repos` を足した（`GH_TOKEN=` などの禁止の近く）。b32e5b6 は別の場所を変えるので衝突しないが、自動化の対象のリポジトリでも、この 2 つは止めたままにする。
    5. settings.json：こちらは deny に `protect-existing-repos.sh` と `secret-tool` を足した。b32e5b6 は `gh pr merge` の deny と `git push` / `gh pr create` の ask を外す。外すのはそれだけで、こちらの足したものは残すこと。
    6. README：こちらは「Claude 用のトークン」「管理用のトークン」の節と、ファイルの木の `scripts/` の行を変えた。b32e5b6 は木の `hooks/` の行・入れ方の表・戻し方を変える。近いが重ならない。

## Q-009: ローカルの git の安全な操作を確認なしにする（2026-12-10）

- **相談**: `git commit`・`git rebase`・`git branch -d`・`git rm` で毎回確認が出て、作業が止まる。ローカルで元に戻せる操作は確認なしにしたい。
- **回答/検討**:
  - 4 つとも、git の履歴（コミット・reflog）から元に戻せる。`git branch -d` はマージ済みのブランチしか消さない。`git rm`（1 ファイル）は、コミット済みなら履歴から戻せる。
  - 安全設定を緩める変更だが、ユーザーが明示して了承した。
  - 安全フックには、この 4 つを一律に止める・確認する行はない（main / develop での commit・rebase の禁止、`git commit -n`、`git rm -r` / `-f` の禁止だけ）。
  - **レビューで見つかった穴**（pin-memo の PR #6 のレビュー）: 安全フックは、main / develop かを `cwd` のブランチだけで判定していた。`git -C <develop> rebase …`・`cd <develop> && git rebase …` は止まらない。commit は `.githooks/pre-commit` が止めるが、rebase は `git rebase *` の確認だけが守りだったので、確認を外すと守りがなくなる。
  - 加えて、`git -C "空白 入り" push -f` のように全体オプションの値を引用符で囲むと、正規化で値が分かれ、強制 push などの判定をすり抜けていた。
- **決定**:
  - 確認なしにする（ask から外す）: `git commit`、`git rebase`、`git branch -d`、`git rm`。ユーザー全体の `settings.json` と、雛形の `.claude/settings.json`（`git commit` があった）から外す。
  - 禁止のまま: `git rm -r` / `-rf` / `-f`、強制 push、`reset --hard`、`clean`、`branch -D`、`checkout .`・`restore .`、`--no-verify`、認証情報まわり、main / develop での commit・rebase。
  - 確認を残す: `git checkout --`、`git restore`（コミットしていない変更が消える）、`git stash drop` / `clear`、`git config`、push、PR の作成。
  - 雛形の CLAUDE.md の「事前確認が必要」から commit を外した。
  - 上の穴は、ユーザーの選択で「フックを直す」。安全フックが `git -C` / `--git-dir` と `cd` の先のブランチも見て、main / develop なら `cwd` のときと同じく止める。パスが存在しない・ブランチが読めない・`~` や `$` で展開できないときは止める（安全側）。引用符で囲んだ全体オプションの値も 1 語として扱う。詳細は [design.md](design.md) の 6.11。テストは 248 件。

## Q-010: マージしたら元のブランチを GitHub で自動で消す（2026-12-10）

- **相談**: pin-memo などで、PR をマージしても作業ブランチが GitHub に残っていた。
- **回答/検討**:
  - 調べると、セットアップのスクリプト（`github-setup.sh`）がリポジトリに入れる設定に、`delete_branch_on_merge`（Settings → General の「Automatically delete head branches」）がなかった。新しいリポジトリでは既定でオフ。
  - 変更は `PATCH /repos/{owner}/{repo}` で、管理用トークン（Administration の書き込み）で行える。新しい権限は要らない。無料プランの Private でも使える。
  - 消えるのは PR の元（head）のブランチだけ。main / develop は PR の向き先（base）で、ruleset の削除禁止もあるので消えない。消えたブランチは PR の画面から戻せる。
- **決定**:
  - ユーザーが「入れて」と決めた。
  - 新しいリポジトリ：`github-setup.sh` の「6. GitHub の設定」に足す（Private でも飛ばさない。断られたら失敗として出す）。
  - 既存のリポジトリ：`protect-existing-repos.sh` に足す。対象の選び方は ruleset と同じ（Public。アーカイブ済み・fork は除く）。オン済みは飛ばし、結果は「入れた・飛ばした・失敗」で出す。
  - 詳細は [design.md](design.md) の 6.4・6.10。

## Q-011: プロジェクトの README の型を決める（2026-12-10）

- **相談**: pin-memo を実装し終えたのに、README が雛形のまま（ドキュメント一覧・ブランチ運用・起動方法だけ）で、何のアプリか・どうビルドするか・どうテストするかが書かれていなかった。今後のプロジェクトでも同じことが起きないようにしたい。
- **回答/検討**:
  - 雛形の README に、実装後に埋める節がなかった。雛形の CLAUDE.md も「使い方が変わったら docs/03_usage.md を更新する」だけで、README の更新を求めていなかった。
- **決定**:
  - README の型を決めた。理由: pin-memo で README が雛形のまま残った。
  - 節の順は、概要 → 主な機能 → 動作環境 → セットアップとビルド → 使い方 → テスト → ドキュメント一覧 → ブランチ運用 → Claude Code の起動方法（安全モード）。
  - 主な機能〜テストは、実装前は「（実装したら書く）」を置き、書き方の例を HTML コメントで添える。
  - 雛形の CLAUDE.md の「1. 進め方」の 4 を「使い方・機能・セットアップ・テストの方法が変わったら、docs/03_usage.md と README.md を更新する」にし、6 に「作業の終わりに、README の『主な機能』『動作環境』『セットアップとビルド』『使い方』『テスト』が今の実装と合っているかを見る」を足した。
  - 詳細は [design.md](design.md) の 4 章。

## Q-012: README を使う人向けにし、開発向けを分ける。ライセンスを選べるようにする（2026-12-10）

- **相談**: Q-011 で決めた README の型が、開発向けの情報（セットアップとビルド・テスト・ドキュメント一覧・ブランチ運用・Claude Code の起動方法）になっている。README は使う人向けにして、開発向けは docs に分けたい。あわせて、ライセンスも付けたい。
- **回答/検討**:
  - README を最初に読むのは、そのソフトを使う人。開発の手順は、開発に参加する人だけが読めばよい。pin-memo でも同じ形（README は使う人向け、開発向けは `docs/development.md`）に直している。
  - ライセンスがないと、ほかの人は使ってよいか判断できない。
- **決定**:
  - 雛形の README の節の順: 概要 → 主な機能 → 動作環境 → インストール → 使い方 → 設定とデータの保存先（あれば）→ アンインストール（あれば）→ ライセンス → 開発に参加する人へ（`docs/development.md` へのリンク）。主な機能〜アンインストールは、実装前は「（実装したら書く）」を置き、書き方の例を HTML コメントで添える。「あれば」の節は、要らなければ消してよい。
  - 雛形に `docs/development.md` を足す。節: 開発に必要なツール / セットアップとビルド / テスト（と CI）/ ドキュメント一覧 / ブランチ運用 / Claude Code の起動方法（安全モード）/ よくあるトラブル（開発環境）。今までの README にあったドキュメント一覧・ブランチ運用・起動方法と、`docs/03_usage.md` にあった開発向けの章（Claude Code の使い方・git の作業の流れ・前提ソフトウェア・セットアップ・開発環境のトラブル）はここへ移す。
  - 雛形の `docs/03_usage.md` は、使う人向けの詳しい使い方（README の「使い方」の続き。起動と終了・基本の操作・設定・よくあるトラブル）に絞る。
  - 雛形の CLAUDE.md の「1. 進め方」の 4 を「使い方・機能が変わったら docs/03_usage.md と README.md を、開発の手順（セットアップ・ビルド・テスト・CI）が変わったら docs/development.md を更新する」にし、6 の点検を「README・docs/03_usage.md・docs/development.md に『（実装したら書く）』が残っていないかを grep で見る。要らない節は消す」にした（節名を並べると漏れるため）。
  - ユーザーの決定: `/new-project` の途中でライセンスを聞く。既定は MIT。選択肢は MIT・Apache-2.0・MIT OR Apache-2.0・GPL-3.0-only・付けない。
    - 本文はどれも雛形の型（`global/skills/new-project/template-licenses/` の `MIT`・`Apache-2.0`・`GPL-3.0-only`）からコピーする。Claude が本文を書く手順・ネットから取ってくる手順は入れない（PR #8 のレビューで、長い本文を記憶から書くと公式と食い違うおそれがあると指摘されたため）。
    - `Apache-2.0`・`GPL-3.0-only` の型は、Arch の `licenses` パッケージ（20240728-1）の `/usr/share/licenses/spdx/Apache-2.0.txt`・`GPL-3.0-only.txt` をそのままコピーした。
    - GPL は「以降の版」を含めない `GPL-3.0-only` にし、選択肢・README・`Cargo.toml` / `package.json` の表記を SPDX にそろえる。
    - 著作権者は `git config user.name` から取る（メールアドレスは使わない）。名前に記号が入っても壊れないよう、sed ではなく Edit ツールで LICENSE に入れる。年は今年。
    - 「付けない」なら、README のライセンスの節を「ライセンスは未定」にする。
    - Rust・Node のプロジェクトなら、`Cargo.toml` / `package.json` の license 欄も合わせる。
  - 詳細は [design.md](design.md) の 4 章。

## Q-013: プロジェクトのサンドボックスの外で gh issue を使えるようにする（2026-12-10）

- **相談**: pin-memo で GitHub のイシューを作ろうとしたが、サンドボックスの中では `~/.config/gh` が隠されるため、gh に GitHub の認証が渡らなかった。雛形のプロジェクト用の設定の `sandbox.excludedCommands` には `gh pr create` などはあるが、`gh issue` は `view` しかなかった。
- **回答/検討**:
  - 安全設定を緩める変更。サンドボックスの外で動くコマンドは、ファイルやネットワークの制限を受けない。
  - 足すコマンドは、イシューを作る・読む・コメントする・直すものに絞る。閉じる・消す・移す・ロックするものは入れない。
  - ユーザー全体の設定（`global/settings.json`）には `sandbox` の欄がない。`excludedCommands` があるのは、雛形のプロジェクト用の設定（`global/skills/new-project/template-claude/settings.json`）だけ。`strict-settings.json` には `excludedCommands` がないので触らない。
  - 安全フック（`guard-bash.sh`）は `gh issue create` / `view` / `list` / `comment` / `edit` を止めない（確かめ済み）。
- **決定**:
  - ユーザーが「gh issue を許可する」と決めた（明示の OK）。
  - 雛形のプロジェクト用の設定の `excludedCommands` の `gh pr ready *` のすぐあとに、`gh issue create *`・`gh issue list *`・`gh issue comment *`・`gh issue edit *` を足した。`gh issue view *` は前からある。
  - 足さなかったもの: `gh issue close` / `delete` / `transfer` / `lock` など。`global/settings.json` の権限ルール（deny / ask / allow）も変えない。
  - すでに作ったプロジェクトの `.claude/settings.json` には自動では入らない。
  - 詳細は [design.md](design.md) の 6.5.1。

## Q-014: gh のコメントの削除（--delete-last）を禁止する（2026-12-10）

- **相談**: pin-memo の PR #12 のレビューで、`gh issue comment *`・`gh pr comment *` を動かせるようにすると、`--delete-last`（自分の最後のコメントを消す。`--yes` で確認も飛ばせる）も含まれてしまうと指摘された。消したコメントは戻せない。
- **回答/検討**:
  - どのプロジェクトでも危ない操作なので、ユーザー全体の層（`global/`）で止める。安全ルールを締める変更。
  - 権限ルールの `*` は引数の途中にも当たるので、`Bash(gh pr comment *--delete-last*)` で `gh pr comment 12 --delete-last --yes` に当たる。ただし `gh -R owner/repo pr comment ...` のように前置きのオプションがある形には当たらないため、安全フックでも止める。
  - 安全フックは引用符を取り除いてから調べるので、本文に `--delete-last` と書いたコメントも止まる（`-- ` の付かない「delete-last」という言葉は止めない）。安全側に倒れるだけなので受け入れる。
- **決定**:
  - ユーザーが「禁止」と決めた。コメントを書くことは今までどおり許す。消すことだけを止める。
  - `global/settings.json` の deny に `Bash(gh issue comment *--delete-last*)`・`Bash(gh pr comment *--delete-last*)` を足した。
  - `global/hooks/guard-bash.sh` に、`gh ... (issue|pr) comment ... --delete-last` を止める check を足し、`test-guard.sh` にテスト（止める 8 件・止めない 3 件）を足した。`$( … )`・バッククォート・`( … )` の中でも止まるよう、終わりの条件はまわりの gh の check と同じ `([^[:alnum:]_-]|$)` にした（PR #10 のレビュー）。
  - 既知の弱み。別に直す: 行の継続（`\` と改行）を挟むと安全フックで止まらない（`--delete-last` に限らず、ほかの check にも共通の、前からある弱み）。
  - 詳細は [design.md](design.md) の 6.5。

## Q-015: 並行する PR がぶつかる。まとめ用ブランチ（batch/〜）と記録の 1 件 1 ファイル化（2026-12-11）

- **相談**: pin-memo で並行した PR が毎回ぶつかり、そのたびにユーザーが複数の PR をマージしていた。ユーザーの言葉は「毎回コンフリクトしてるので仕組みも変えたい」「毎回複数の PR を承認が面倒。どうせ最後しか見ないので、複数あるときは develop 以外のブランチに自動でまとめてもらえないか。それを一括でまとめて develop に入れよう」。
- **回答/検討**:
  - ぶつかる原因は、どの PR も Q&A ログと CHANGELOG の同じ場所（末尾・`[Unreleased]`）に書き足すこと。1 件 1 ファイルにすれば、別々のファイルになりぶつからない。
  - 一覧は手で書くとまたぶつかるので、スクリプトで作る（A 案）。CI で最新かを確かめる。生成した一覧がぶつかっても、作り直すだけで直る。
  - マージを Claude に任せるのは安全ルールを緩める変更。任せるのは batch/〜 向けだけにし、develop・main へのマージは人に残す。条件（向き先・CI）は安全フックが GitHub に問い合わせて確かめる。
  - このリポジトリの `guard-bash.sh` は `gh pr merge` を一律に止めていた（`~/.claude` に入っている版にある「自動化の対象のリポジトリ」の develop 向けの例外は、まだこちらに入っていない）。今回は batch/ 向けの例外だけを足した。
- **決定**（ユーザーが選んだもの）:
  1. 記録を 1 件 1 ファイルに: Q&A は `docs/qa/Q-XXX.md`、変更履歴は `changes/<ブランチ名>.md`。リリースのときに `scripts/collect-changes.sh` で CHANGELOG へまとめてかけらを消す。
  2. 一覧は自動で作る（A 案）: `scripts/gen-qa-index.sh` で `docs/04_qa_log.md` を作り、雛形の CI（`.github/workflows/docs.yml`）で `--check` する。
  3. まとめ用ブランチ: 並行する作業があるときは `batch/<名前>` を develop から切り、小さな PR は batch へ向ける。CI が通り、レビューで「直すべき」が 0 なら Claude が batch へマージしてよい。batch → develop の PR はユーザーがマージする。
  4. pin-memo とテンプレートの両方に入れる（pin-memo は別の作業で行う）。
- **反映先**: [design.md](design.md) の 7 章、雛形（`global/skills/new-project/template/` の CLAUDE.md・`docs/development.md`・`docs/qa/`・`changes/`・`scripts/`・`.github/workflows/docs.yml`）、`global/hooks/guard-bash.sh`（`batch_merge_gate`）、`global/settings.json`（deny から `gh pr merge` を外した）、`test-guard.sh`。

## Q-016: batch/〜 向けの PR のマージがサンドボックスの中で止まる（2026-12-11）

- **相談**: Q-015 の流れで、Claude が batch/〜 向けの PR をマージしようとしたら、サンドボックスの中で動いて GitHub のログイン情報が見えず、ログインし直すよう求められて止まった。
- **回答/検討**:
  - PR の作成などと同じく、マージのコマンドも雛形のプロジェクト用の設定の `sandbox.excludedCommands` に入れて、サンドボックスの外で動かす必要がある。
  - 安全設定を緩める変更。Claude のマージのコマンドがログイン情報つきで動くようになる。ただし、どの PR を通すかは今までどおり安全フック（`batch_merge_gate`）が決める（向き先が batch/〜・CI が全部成功・`--match-head-commit` が一致。develop・main 向けや `--admin`・`--auto` は止める）。
- **決定**: ユーザーが 2026-12-11 に明示的に了解した（テンプレートにも入れる）。雛形の `template-claude/settings.json` の `sandbox.excludedCommands` に `"gh pr merge *"` を 1 行足す。`strict-settings.json` には `excludedCommands` の欄がないので変えない。雛形の CLAUDE.md の batch の節に、マージのコマンドはサンドボックスの外で動くと書き足した。
- **反映先**: [design.md](design.md) の 6.5.1、`global/skills/new-project/template-claude/settings.json`、雛形の CLAUDE.md。

## Q-017: GitHub に上げないリポジトリで、main / develop への commit が止まって困る（2026-12-30）

- **相談**: 安全フックは main / develop への直接の commit・取り込みを、どのリポジトリでも止める。GitHub に上げない学習用のリポジトリでは守るものがなく、開発が止まる。
- **回答/検討**:
  - 守りたいのは、共有する main / develop を PR なしで変えること。remote が 1 つもなければ、共有する相手がいない。
  - 安全ルールを緩める変更。remote を外せば例外に入れるが、remote の追加と push は禁止のままなので、GitHub 側には出ない。
  - 対象を取り違えて remote のあるリポジトリに記録しないよう、`git remote` が失敗したときと、対象を確かめられない形（`--git-dir`・`GIT_DIR`・`eval`・`xargs` など）は例外にしない。
- **決定**: ユーザーが 2026-12-30 に明示的に了解した。`git remote` が空のリポジトリだけ、main / develop への commit・merge・cherry-pick・revert・am・rebase を許す。
- **別に直すこと**: `bash -c '…'` のように引用符の中に書いた git は、この版の安全フックでは前から見えていない（今回の例外とは関係なく、remote のあるリポジトリでも止まらない）。
- **反映先**: [design.md](design.md) の 4 章、`global/hooks/guard-bash.sh`（`no_remote`）、`test-guard.sh`、`show-rules.sh`、`sync-safety-doc.sh`。

## Q-018: 雛形に、テスト・形式検証・秘密の検査を流す CI を入れる（2026-12-30）

- **相談**: 自分のリポジトリでは、テスト・複数の AI レビュー・CI をすべて通った PR だけ、AI がマージまで進められるようにしたい。新しいプロジェクトの雛形にも、その CI を初めから入れたい。
- **回答/検討**:
  - 流すものをリポジトリごとの設定（`.github/merge-gate.json`）に書き、CI と手元で同じスクリプトを使う。
  - 形式検証の仕様（TLA+ など）は「あるのに流さない」をなくすため、仕様を探して自動で流し、流し方が分からなければ失敗にする。
  - コードがあるのに単体テストを「なし」のままにすると失敗にする。
  - ユーザー全体の安全フックの側の関門（`merge_gate`）は、個人の設定のリポジトリに入れた。このリポジトリの `guard-bash.sh` には、まだ入れていない。
- **決定**: 雛形に CI（`ci.yml`、`.github/ci/`、`.github/merge-gate.json`）を入れる。サンドボックスの外で動かすコマンドに、読むだけの `gh pr diff *` と `gh run list *` を足す。
- **残り**: 雛形の CLAUDE.md の「develop・main への PR のマージはユーザーが行う」は変えていない。変えるかどうかはユーザーが決める。
- **反映先**: [design.md](design.md) の 6.5.1 と 8 章、雛形、`tests/test-ci-template.sh`。
