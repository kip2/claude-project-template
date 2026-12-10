# 開発に参加する人へ

| 項目 | 内容 |
|---|---|
| 最終更新 | {{DATE}} |

{{PROJECT_NAME}} を開発するための入口。使う人向けの説明は [README.md](../README.md) にある。

## 開発に必要なツール

（実装したら書く）

<!-- 書き方の例:
- Node.js 22 以上
- pnpm 9 以上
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
| [01_requirements.md](01_requirements.md) | 要件定義（何を作るか・なぜ作るか） |
| [02_design/basic_design.md](02_design/basic_design.md) | 基本設計（全体構成・技術選定） |
| [02_design/detailed_design.md](02_design/detailed_design.md) | 詳細設計（モジュール・データ・処理の流れ） |
| [03_usage.md](03_usage.md) | 使い方（セットアップ・起動・運用） |
| [04_qa_log.md](04_qa_log.md) | Q&A ログ（相談内容と決定事項） |
| [05_safety.md](05_safety.md) | 安全ルールとサンドボックス |
| [development.md](development.md) | 開発に参加する人へ（このファイル） |
| [../CHANGELOG.md](../CHANGELOG.md) | 変更履歴 |
| [../CLAUDE.md](../CLAUDE.md) | Claude Code 向けの作業ルール |

## ブランチ運用

`main` と `develop` には直接変更せず、`develop` から作業ブランチ（`feature/〜`、`fix/〜`、`docs/〜`）を切って、`develop` への PR で取り込む。PR のマージは人が行う。

## Claude Code の起動方法（安全モード）

```bash
./scripts/claude-safe.sh
```

詳しくは [05_safety.md](05_safety.md) を参照。
