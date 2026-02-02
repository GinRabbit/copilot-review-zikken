# Claude Code GitHub Actions - 仕様書

## 📋 システム概要

### 基本情報
- **バージョン**: v1.0
- **認証方式**: `CLAUDE_CODE_OAUTH_TOKEN`
- **使用モデル**: Claude Sonnet 4.5 (`claude-sonnet-4-5-20250929`) で統一
- **アクション**: `anthropics/claude-code-action@v1`

### 提供機能
1. イシュー・PRコメントでの対話的な応答（`@claude`）
2. PR作成時の自動コードレビュー
3. 詳細なコードレビュー（`@claude review`、日本語）

---

## 📁 ワークフローファイル仕様

### 1. claude-interactive.yml

**概要**: 基本インタラクティブワークフロー

**トリガー**:
```yaml
on:
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]
  issues:
    types: [opened, assigned]
  pull_request_review:
    types: [submitted]
```

**実行条件**:
```yaml
if: |
  (github.event_name == 'issue_comment' && contains(github.event.comment.body, '@claude')) ||
  (github.event_name == 'pull_request_review_comment' && contains(github.event.comment.body, '@claude')) ||
  (github.event_name == 'pull_request_review' && contains(github.event.review.body, '@claude')) ||
  (github.event_name == 'issues' && (contains(github.event.issue.body, '@claude') || contains(github.event.issue.title, '@claude')))
```

**権限**:
```yaml
permissions:
  contents: read       # 読み取り専用（コード変更なし）
  issues: write
  pull-requests: write
  id-token: write
```

**注記**: このワークフローは**レビュー/応答のみ**を目的としており、コードを直接変更することはありません。

**パラメータ**:
```yaml
claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
claude_args: "--model claude-sonnet-4-5-20250929"
```

**設定値**:
- **max-turns**: 10（デフォルト）
- **trigger_phrase**: `@claude`（デフォルト）
- **fetch-depth**: 1

---

### 2. claude-auto-review.yml

**概要**: PR自動コードレビュー

**トリガー**:
```yaml
on:
  pull_request:
    types: [opened, synchronize]
```

**権限**:
```yaml
permissions:
  contents: read
  pull-requests: write
  issues: read
  actions: read
```

**パラメータ**:
```yaml
claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
prompt: |
  Please review this pull request and provide feedback on:
  - Code quality and best practices
  - Potential bugs or issues
  - Performance considerations
  - Security concerns
  - Test coverage

  Be constructive and helpful in your feedback.
claude_args: |
  --model claude-sonnet-4-5-20250929
  --max-turns 5
```

**設定値**:
- **max-turns**: 5
- **fetch-depth**: 0（全履歴）

**オプション設定**:
```yaml
# 特定のファイルのみ対象
paths:
  - "src/**/*.ts"
  - "src/**/*.tsx"

# 条件付き実行
if: |
  !contains(github.event.pull_request.title, '[skip-review]') &&
  !contains(github.event.pull_request.title, '[WIP]')
```

---

### 3. claude-detailed-review.yml

**概要**: 詳細コードレビュー（日本語）

**トリガー**:
```yaml
on:
  pull_request:
    types: [opened, synchronize, reopened]
  workflow_dispatch:
```

**権限**:
```yaml
permissions:
  contents: read       # 読み取り専用（レビューのみ）
  pull-requests: write
  issues: read
  actions: read
```

**注記**: このワークフローは**読み取り専用のレビュー**のみを行い、コードを直接変更することはありません。

**パラメータ**:
```yaml
claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
prompt: |
  （詳細な日本語レビュー指示）
claude_args: |
  --model claude-sonnet-4-5-20250929
  --max-turns 10
  --allowedTools "Bash(npm run test),Bash(npm run lint),Bash(npm run typecheck),Bash(pnpm run test),Bash(pnpm run lint),Bash(pnpm run typecheck)"
```

**設定値**:
- **max-turns**: 10
- **fetch-depth**: 0（全履歴）

**レビュー分類**:

#### セキュリティ
- **High**: SQLインジェクション、ハードコードされた認証情報、XSS等
- **Medium**: 不適切なエラーハンドリング、セッション管理の不備等
- **Low**: HTTPSではなくHTTPの使用（開発環境）等

#### 機能・データ整合性
- **High**: システム停止、データ破損、未実装のTODO等
- **Medium**: エッジケースのエラー処理不足、並行処理の競合等
- **Low**: UIの表示崩れ、軽微な計算誤差等

#### 品質・保守性
- **High**: アーキテクチャの重大な違反、テストカバレッジの完全な欠如等
- **Medium**: 単一責任原則の違反、不適切な命名規則等
- **Low**: コメント不足、未使用のインポート等

**出力形式**:
```
🔴 重大な問題 (High)
🟡 中程度の問題 (Medium)
🔵 軽微な問題 (Low)
✅ 良い実装
📊 テストカバレッジ評価
💡 改善提案
```

---

## ⚙️ パラメータ仕様

### 必須パラメータ

| パラメータ                     | 型     | 説明                                         |
|---------------------------|--------|----------------------------------------------|
| `claude_code_oauth_token` | Secret | Claude Code OAuth Token（GitHub Secretsに保存） |

### オプションパラメータ

| パラメータ            | 型     | デフォルト          | 説明                      |
|------------------|--------|----------------|---------------------------|
| `prompt`         | String | なし             | 自動実行モードでの指示内容     |
| `trigger_phrase` | String | `@claude`      | トリガーフレーズ                  |
| `claude_args`    | String | なし             | Claude Code CLIへの追加引数 |
| `github_token`   | Secret | `GITHUB_TOKEN` | GitHub API用トークン          |

### claude_args オプション

| オプション               | 型      | デフォルト                        | 説明                |
|---------------------|---------|------------------------------|---------------------|
| `--model`           | String  | `claude-sonnet-4-5-20250929` | 使用するモデル           |
| `--max-turns`       | Number  | 10                           | 最大ターン数           |
| `--system-prompt`   | String  | なし                           | システムプロンプト           |
| `--allowedTools`    | String  | なし                           | 許可するツール（カンマ区切り） |
| `--disallowedTools` | String  | なし                           | 禁止するツール（カンマ区切り） |
| `--mcp-config`      | String  | なし                           | MCP設定ファイルのパス      |
| `--debug`           | Boolean | false                        | デバッグ出力の有効化     |

---

## 🔧 環境変数

### GitHub Actions標準

| 変数                | 説明                       |
|---------------------|----------------------------|
| `GITHUB_TOKEN`      | GitHub API認証用（自動設定） |
| `GITHUB_SHA`        | コミットSHA                    |
| `GITHUB_REF`        | ブランチ参照                   |
| `GITHUB_REPOSITORY` | リポジトリ名                    |

---

## 📊 モデル仕様

### Claude Sonnet 4.5

**モデルID**: `claude-sonnet-4-5-20250929`

**特徴**:
- 高速な応答時間
- 高精度なコード理解・生成
- コスト効率に優れる
- コードレビュー・実装・デバッグに最適

**制限**:
- トークン数制限あり
- レート制限あり（GitHub Actionsランナーから実行）

---

## 🔒 セキュリティ仕様

### 認証

**方式**: OAuth Token（GitHub Secrets経由）

**設定場所**: `Settings` → `Secrets and variables` → `Actions`

**Secret名**: `CLAUDE_CODE_OAUTH_TOKEN`

### 権限

#### 最小権限（読み取りのみ）
```yaml
permissions:
  contents: read
  pull-requests: read
  issues: read
  actions: read
```

#### 標準権限（コード変更あり）
```yaml
permissions:
  contents: write
  pull-requests: write
  issues: write
  actions: read
  id-token: write
```

### セキュリティベストプラクティス

1. **OAuth Tokenの保護**:
   - GitHub Secretsに保存
   - ワークフローファイルに直接記載しない
   - ログに出力されないよう注意

2. **最小権限の原則**:
   - 必要な権限のみ付与
   - 読み取り専用で可能な場合は`read`権限のみ

3. **レビューの実施**:
   - Claudeの提案を盲目的に受け入れない
   - マージ前に必ず人間がレビュー

---

## 📈 リソース制限

### GitHub Actions

| リソース           | 制限          |
|----------------|---------------|
| ジョブ実行時間    | 360分（デフォルト）  |
| ワークフロー実行時間 | 72時間        |
| 並行実行数     | プランによる        |
| ログサイズ          | 各ジョブ最大64KB |

### 推奨設定

```yaml
jobs:
  claude:
    timeout-minutes: 30  # タイムアウトを設定

# 並行実行の制限
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
```

---

## 🔄 ワークフロー実行フロー

### 1. claude-interactive.yml（インタラクティブモード）

```
ユーザーがコメントで@claudeをメンション
  ↓
トリガー条件をチェック
  ↓
リポジトリをチェックアウト（fetch-depth: 1）
  ↓
Claude Code Action実行
  ↓
Claudeがコメント内容を分析
  ↓
必要なファイルを読み取り・変更
  ↓
PRまたはコメントとして結果を返す
```

### 2. claude-auto-review.yml（自動モード）

```
PRが作成またはpush
  ↓
トリガー条件をチェック
  ↓
リポジトリをチェックアウト（fetch-depth: 0）
  ↓
Claude Code Action実行（promptパラメータあり）
  ↓
Claudeが変更内容を分析
  ↓
レビューコメントを生成
  ↓
PRにコメントとして投稿
```

### 3. claude-detailed-review.yml（詳細レビュー）

```
ユーザーがPRコメントで@claude reviewと入力
  ↓
トリガー条件をチェック（PRコメントまたはworkflow_dispatch）
  ↓
リポジトリをチェックアウト（fetch-depth: 0）
  ↓
ベースブランチを取得
  ↓
Claude Code Action実行（日本語レビュー指示）
  ↓
変更内容を詳細に分析（セキュリティ、機能、品質）
  ↓
危険度分類付きのレビューコメントをPRに投稿
```

---

## 🛠️ トラブルシューティング仕様

### エラーコード

| コード | 説明       | 対処方法                       |
|-----|------------|--------------------------------|
| 401 | 認証エラー    | `CLAUDE_CODE_OAUTH_TOKEN`を確認 |
| 403 | 権限エラー    | `permissions`セクションを確認        |
| 404 | リソース未検出 | トリガー条件を確認                  |
| 500 | サーバーエラー    | リトライまたはサポートに連絡               |

### ログの確認方法

1. リポジトリの `Actions` タブを開く
2. 該当のワークフロー実行を選択
3. ジョブの詳細ログを確認
4. エラーメッセージを特定

---

## 📝 バージョン履歴

### v1.0（現在）
- Claude Code Action v1.0に対応
- Claude Sonnet 4.5に統一
- OAuth Token認証
- プロジェクト固有レビューの追加

### Beta版（非推奨）
- Claude Code Action Betaを使用
- `claude_code_oauth_token`または`anthropic_api_key`
- Claude Sonnet 3.5

---

## 🔗 関連リンク

- **公式ドキュメント**: https://docs.claude.com/en/docs/claude-code/github-actions
- **GitHub Actions**: https://docs.github.com/en/actions
- **Claude Code Action**: https://github.com/anthropics/claude-code-action
- **セキュリティガイド**: https://github.com/anthropics/claude-code-action/blob/main/docs/security.md

---

**バージョン**: 1.0.0
**最終更新**: 2025-10-20
**モデル**: Claude Sonnet 4.5 (統一)
**認証**: CLAUDE_CODE_OAUTH_TOKEN