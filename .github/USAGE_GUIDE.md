# Claude Code GitHub Actions - 使い方ガイド

## 🚀 クイックスタート

### 1. OAuth Tokenの設定

1. GitHubリポジトリの `Settings` → `Secrets and variables` → `Actions` に移動
2. `New repository secret` をクリック
3. 以下を設定：
   - **Name**: `CLAUDE_CODE_OAUTH_TOKEN`
   - **Secret**: 取得したOAuth Token
4. `Add secret` をクリック

### 2. ワークフローのコピー

```bash
# リポジトリのルートディレクトリで実行
cd /path/to/your/repository

# cc-reviewリポジトリからクローンまたはダウンロード
git clone https://github.com/your-org/cc-review.git /tmp/cc-review

# 基本構成（必須）
cp /tmp/cc-review/.github/workflows/claude-interactive.yml .github/workflows/
cp /tmp/cc-review/.github/workflows/claude-auto-review.yml .github/workflows/

# オプション：詳細レビュー
cp /tmp/cc-review/.github/workflows/claude-detailed-review.yml .github/workflows/

# オプション：イシューマネージャー
cp /tmp/cc-review/.github/workflows/claude-issue-manager.yml .github/workflows/

# コミット＆プッシュ
git add .github/workflows/
git commit -m "Add Claude Code GitHub Actions workflows"
git push
```

### 3. 動作確認

PRまたはイシューで `@claude` をメンションしてテスト

---

## 💡 基本的な使い方

### パターン1: 機能実装の依頼

**イシューで**:
```markdown
@claude

以下の機能を実装してください：

## 要件
- ユーザーがレストランをお気に入りに追加できる機能
- お気に入りリストの表示
- お気に入りの削除

## 技術仕様
- バックエンド: NestJSでAPIエンドポイントを作成
- フロントエンド: Reactコンポーネントを作成
- データベース: Prismaスキーマを更新

テストも含めて実装してください。
```

### パターン2: バグ修正の依頼

**イシューで**:
```markdown
@claude

以下のバグを修正してください：

## 問題
予約フォームで日付を選択した際、時刻の選択肢が表示されない

## 再現手順
1. トップページから「予約する」をクリック
2. レストランを選択
3. 日付を選択
4. → 時刻選択が表示されない

## 期待される動作
日付選択後、その日の利用可能な時刻が表示される
```

### パターン3: PRレビューの依頼

**PRコメントで**:
```markdown
@claude

このPRをレビューしてください。特に以下の点をチェックしてほしい：
- セキュリティ（認証処理を変更しているため）
- パフォーマンス（DBクエリを最適化しているため）
- エラーハンドリング
```

### パターン4: コードの説明

**PRコメントで**:
```markdown
@claude

このファイルの変更内容を説明してください：
`app/backend/src/modules/reservation/reservation.service.ts`
```

### パターン5: 即座にレビュー

**PRコメントで**:
```markdown
@claude review
```

---

## 📁 ワークフロー一覧

> **権限設定について**: すべてのワークフローは**読み取り専用（`contents: read`）**で動作し、コードを直接変更することはありません。レビュー結果はPRコメントとして投稿されます。

### 🔹 claude-interactive.yml（基本・必須）

**使い方**: イシューやPRコメントで `@claude` とメンション

**例**:
```
@claude この機能を実装してください
@claude このPRをレビューしてください
@claude このバグを修正してください
```

---

### 🔹 claude-auto-review.yml（自動レビュー・必須）

**使い方**: PRを作成すると自動的にレビューが実行される

**スキップ方法**: PRタイトルに以下を含める
- `[skip-review]`
- `[WIP]`

**レビュー内容**:
- コード品質とベストプラクティス
- 潜在的なバグ
- パフォーマンス
- セキュリティ
- テストカバレッジ

---

### 🔹 claude-detailed-review.yml（詳細レビュー・オプション）

**使い方**: PR作成時に自動実行、または手動実行

**特徴**: 日本語での詳細なレビュー

**レビュー結果**:
```
🔴 重大な問題 (High)
  - セキュリティ脆弱性
  - システム停止の可能性
  - データ破損リスク

🟡 中程度の問題 (Medium)
  - エラーハンドリング不足
  - パフォーマンス問題

🔵 軽微な問題 (Low)
  - コードスタイル
  - 命名規則

✅ 良い実装
📊 テストカバレッジ評価
💡 改善提案
```

---

### 🔹 claude-issue-manager.yml（イシューマネージャー・オプション）

**使い方**: 手動実行（workflow_dispatch）

**特徴**:
- イシューのトリアージと整理
- PR関連のイシュー管理

---

## 🎯 どのワークフローを使うべきか

### 小規模プロジェクト
```
✅ claude-interactive.yml
✅ claude-auto-review.yml
```

### 中規模〜大規模プロジェクト
```
✅ claude-interactive.yml
✅ claude-auto-review.yml
✅ claude-detailed-review.yml
```

---

## ⚙️ カスタマイズ

### トリガーフレーズを変更

`claude-interactive.yml` を編集：
```yaml
- uses: anthropics/claude-code-action@v1
  with:
    claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
    trigger_phrase: "/claude"  # @claude → /claude に変更
    claude_args: "--model claude-sonnet-4-5-20250929"
```

### ターン数を調整

```yaml
claude_args: |
  --model claude-sonnet-4-5-20250929
  --max-turns 20  # デフォルトは10
```

### システムプロンプトを追加

```yaml
claude_args: |
  --model claude-sonnet-4-5-20250929
  --system-prompt "コーディング標準に従ってください。全ての新機能にはテストを含めてください。"
  --max-turns 10
```

### 特定のファイルのみ対象

`claude-auto-review.yml` を編集：
```yaml
on:
  pull_request:
    types: [opened, synchronize]
    paths:
      - "src/**/*.ts"
      - "src/**/*.tsx"
      - "src/**/*.js"
      - "src/**/*.jsx"
```

---

## 🔧 トラブルシューティング

### ❌ Claudeが応答しない

**確認事項**:
1. `CLAUDE_CODE_OAUTH_TOKEN` がGitHub Secretsに設定されているか
2. ワークフローが有効か（リポジトリの `Actions` タブで確認）
3. `@claude` を使用しているか（`/claude` ではない）
4. トリガー条件が満たされているか

**確認方法**:
- リポジトリの `Actions` タブでワークフローのログを確認

---

### ❌ 権限エラー

**エラー**: `Resource not accessible by integration`

**解決方法**: ワークフローファイルの `permissions` を確認
```yaml
permissions:
  contents: write
  pull-requests: write
  issues: write
  actions: read
  id-token: write
```

---

### ❌ ワークフローがタイムアウト

**原因**: 複雑なタスクや大規模なPR

**解決方法**: `--max-turns` を減らす
```yaml
claude_args: |
  --model claude-sonnet-4-5-20250929
  --max-turns 5  # 10から5に減らす
```

---

## 📝 CLAUDE.mdの作成（推奨）

リポジトリルートに `CLAUDE.md` を作成してプロジェクト標準を定義：

```markdown
# Claude Code Guidelines

## コーディング標準
- TypeScriptを使用し、`any`型は避ける
- 関数は単一責任の原則に従う
- 全ての新機能にはテストを含める

## レビュー基準
- セキュリティ脆弱性をチェック
- パフォーマンスへの影響を考慮
- TypeScriptの型安全性を確保

## プロジェクト固有のルール
- NestJSのDIパターンを使用
- Prismaのトランザクションを適切に使用
- Better-Authの認証を全てのAPIエンドポイントで確認

## 優先パターン
- React Hooksを使用（クラスコンポーネントは避ける）
- async/awaitを使用（Promiseチェーンは避ける）
- 環境変数を使用（ハードコードは避ける）
```

---

## 🔒 セキュリティ注意事項

### ⚠️ 重要
- **OAuth Tokenは絶対にコミットしない**
- GitHub Secretsを必ず使用
- Claudeの提案をマージ前に必ずレビュー

### 🔐 権限設定について
すべてのワークフローは**読み取り専用（`contents: read`）**で動作します：
- コードを直接変更することはありません
- レビュー結果はPRコメントとして投稿されます
- セキュリティ上のリスクを最小限に抑えています

```yaml
permissions:
  contents: read       # 読み取り専用（コード変更なし）
  pull-requests: write  # レビューコメントの投稿のみ
  issues: read
```

### 正しい使い方
```yaml
# ✅ 正しい
claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}

# ❌ 間違い（絶対にやらない！）
claude_code_oauth_token: "token-xxxxxxxxxxxx"
```

---

## ✅ セットアップチェックリスト

- [ ] `CLAUDE_CODE_OAUTH_TOKEN` をGitHub Secretsに追加
- [ ] ワークフローファイルを `.github/workflows/` にコピー
- [ ] 変更をコミット＆プッシュ
- [ ] テストPRで動作確認
- [ ] （オプション）`CLAUDE.md` を作成
- [ ] チームメンバーに使い方を共有

---

**モデル**: Claude Sonnet 4.5
**認証**: CLAUDE_CODE_OAUTH_TOKEN
**詳細仕様**: `SPECIFICATION.md` を参照