# {{PROJECT_NAME}}

{{SUMMARY}}

<!-- 何をするものかを 1〜3 行で書く。実装が進んで説明が変わったら、ここも直す。 -->

## 主な機能

（実装したら書く。予定は [docs/01_requirements.md](docs/01_requirements.md) を参照）

<!-- 書き方の例:
- メモを書いて、画面の端に貼り付けておける
- 貼ったメモは次に起動したときも残る
-->

## 動作環境

（実装したら書く）

<!-- 書き方の例:
- OS: Arch Linux（Wayland / Hyprland）
- 必要なツール: Node.js 22 以上、pnpm 9 以上
-->

## セットアップとビルド

（実装したら書く）

<!-- 書き方の例:
開発に必要なものを入れる:

```bash
pnpm install
```

ビルドと起動:

```bash
pnpm build
pnpm start
```
-->

## 使い方

（実装したら書く）

<!-- 要点だけを書き、詳しくは docs/03_usage.md へつなぐ。
書き方の例:
1. 起動すると、画面の右下にアイコンが出る。
2. アイコンをクリックすると、新しいメモが開く。

詳しくは [docs/03_usage.md](docs/03_usage.md) を参照。
-->

## テスト

（実装したら書く）

<!-- テストの種類ごとに、流し方のコマンドを書く。CI があれば、いつ何が流れるかも書く。
書き方の例:
| 種類 | コマンド | 内容 |
|---|---|---|
| 単体テスト | `pnpm test` | 関数ごとの動き |
| E2E テスト | `pnpm test:e2e` | 画面の操作の流れ |

CI: PR を作ると、GitHub Actions で単体テストと E2E テストが流れる。
-->

## ドキュメント一覧

| ドキュメント | 内容 |
|---|---|
| [docs/01_requirements.md](docs/01_requirements.md) | 要件定義（何を作るか・なぜ作るか） |
| [docs/02_design/basic_design.md](docs/02_design/basic_design.md) | 基本設計（全体構成・技術選定） |
| [docs/02_design/detailed_design.md](docs/02_design/detailed_design.md) | 詳細設計（モジュール・データ・処理の流れ） |
| [docs/03_usage.md](docs/03_usage.md) | 使い方（セットアップ・起動・運用） |
| [docs/04_qa_log.md](docs/04_qa_log.md) | Q&A ログ（相談内容と決定事項） |
| [docs/05_safety.md](docs/05_safety.md) | 安全ルールとサンドボックス |
| [CHANGELOG.md](CHANGELOG.md) | 変更履歴 |
| [CLAUDE.md](CLAUDE.md) | Claude Code 向けの作業ルール |

## ブランチ運用

`main` と `develop` には直接変更せず、`develop` から作業ブランチ（`feature/〜`、`fix/〜`、`docs/〜`）を切って、`develop` への PR で取り込む。

## Claude Code の起動方法（安全モード）

```bash
./scripts/claude-safe.sh
```

詳しくは [docs/05_safety.md](docs/05_safety.md) を参照。
