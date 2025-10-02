# GCP AI Chat Bot Application with Terraform

Google Cloud Platform の Vertex AI (Gemini) を使用したサーバーレスチャットボットアプリケーションです。Terraform でインフラを管理し、GitHub Actions で CI/CD を実現しています。

## 🤖 プロジェクト概要

- **AI Chat Bot**: Google Gemini API を使用したインテリジェントなチャットボット
- **モデル選択**: 複数の Gemini モデルから選択可能
- **サーバーレスアーキテクチャ**: Cloud Run による完全マネージドな実行環境
- **Ruby/Sinatra**: シンプルで強力な Web フレームワーク
- **CI/CD**: GitHub Actions による自動デプロイメント

## 🏗️ アーキテクチャ

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   GitHub Repo   │───▶│  GitHub Actions  │───▶│   Cloud Run     │
│                 │    │                  │    │   (Ruby App)    │
│ - Terraform     │    │ - terraform fmt  │    │                 │
│ - Ruby App      │    │ - terraform val  │    │ ┌─────────────┐ │
│ - Dockerfile    │    │ - Docker build   │    │ │  Sinatra    │ │
└─────────────────┘    │ - Deploy         │    │ │  Web App    │ │
                       └──────────────────┘    │ └─────────────┘ │
                                               │        ↓        │
                                               │ ┌─────────────┐ │
                                               │ │ Vertex AI   │ │
                                               │ │  Gemini API │ │
                                               │ └─────────────┘ │
                                               └─────────────────┘
                                                       ↓
                                               ┌─────────────────┐
                                               │ Artifact        │
                                               │ Registry        │
                                               └─────────────────┘
```

## 📁 プロジェクト構造

```
gcp-chat-app-terraform/
├── terraform/
│   ├── main.tf                  # メインのTerraform設定
│   ├── variables.tf             # 変数定義
│   ├── outputs.tf               # 出力値定義
│   └── terraform.tfvars.example # 設定例ファイル
├── .github/
│   └── workflows/
│       └── terraform.yml        # CI/CDワークフロー
├── app/
│   ├── app.rb                   # Sinatraアプリケーション
│   ├── Gemfile                  # Ruby依存関係
│   ├── config.ru                # Rackアップファイル
│   ├── Dockerfile               # Dockerイメージ定義
│   ├── .dockerignore            # Docker除外設定
│   └── views/
│       └── index.erb            # フロントエンドUI
└── README.md                    # このファイル
```

## 🚀 セットアップ手順

### 1. 前提条件

- Google Cloud Platform アカウント
- GitHub アカウント
- Terraform >= 1.5.0
- gcloud CLI
- Docker (ローカル開発の場合)
- Ruby 3.2+ (ローカル開発の場合)

### 2. GCP プロジェクトの準備

```bash
# GCP プロジェクトを作成
gcloud projects create YOUR_PROJECT_ID

# プロジェクトを選択
gcloud config set project YOUR_PROJECT_ID

# 請求アカウントを有効化（必須）
gcloud billing projects link YOUR_PROJECT_ID \
  --billing-account=YOUR_BILLING_ACCOUNT_ID

# 必要なAPIを有効化
gcloud services enable aiplatform.googleapis.com
gcloud services enable run.googleapis.com
gcloud services enable storage.googleapis.com
gcloud services enable artifactregistry.googleapis.com
gcloud services enable cloudbuild.googleapis.com

# サービスアカウントを作成
gcloud iam service-accounts create terraform-sa \
    --display-name="Terraform Service Account"

# 必要な権限を付与
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
    --member="serviceAccount:terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
    --role="roles/editor"

# サービスアカウントキーを作成
gcloud iam service-accounts keys create terraform-key.json \
    --iam-account=terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com
```

### 3. Terraform State Bucket の作成

```bash
# Terraform state 用のバケットを作成
gsutil mb -l asia-northeast1 gs://YOUR_PROJECT_ID-terraform-state

# バケットのバージョニングを有効化
gsutil versioning set on gs://YOUR_PROJECT_ID-terraform-state
```

### 4. Terraform 設定

```bash
# terraform ディレクトリに移動
cd terraform/

# terraform.tfvars ファイルを作成
cp terraform.tfvars.example terraform.tfvars

# terraform.tfvars を編集
vim terraform.tfvars
```

`terraform.tfvars` の内容例:
```hcl
project_id  = "your-gcp-project-id"
region      = "asia-northeast1"
environment = "dev"
```

### 5. main.tf の backend 設定を更新

`terraform/main.tf` の backend ブロックを更新:
```hcl
backend "gcs" {
  bucket = "your-project-id-terraform-state"
  prefix = "terraform/state"
}
```

### 6. Terraform の実行

```bash
# 初期化
terraform init

# プランの確認
terraform plan

# 適用
terraform apply
```

### 7. GitHub Secrets の設定

GitHub リポジトリの **Settings > Secrets and variables > Actions** で以下のシークレットを設定:

- `GOOGLE_CREDENTIALS`: サービスアカウントキーの JSON 内容全体
- `GCP_PROJECT_ID`: GCP プロジェクト ID
- `GCP_REGION`: GCP リージョン (例: asia-northeast1)

### 8. 初回デプロイ

```bash
# アプリケーションディレクトリに移動
cd ../app/

# Docker イメージをビルド
docker build -t asia-northeast1-docker.pkg.dev/YOUR_PROJECT_ID/chat-app-repo/chat-app:latest .

# Artifact Registry に認証
gcloud auth configure-docker asia-northeast1-docker.pkg.dev

# イメージをプッシュ
docker push asia-northeast1-docker.pkg.dev/YOUR_PROJECT_ID/chat-app-repo/chat-app:latest

# Cloud Run にデプロイ
gcloud run deploy chat-app \
  --image asia-northeast1-docker.pkg.dev/YOUR_PROJECT_ID/chat-app-repo/chat-app:latest \
  --region asia-northeast1 \
  --platform managed \
  --allow-unauthenticated
```

## 🎯 GitHub Actions ワークフロー

### トリガー条件

- **Pull Request**: `main` ブランチへの PR 作成時
  - `terraform fmt` チェック
  - `terraform validate` チェック
  - `terraform plan` 実行とコメント

- **Push to main**: `main` ブランチへのプッシュ時
  - Terraform チェック
  - `terraform apply` 実行
  - Docker イメージのビルドとプッシュ
  - Cloud Run へのデプロイ

### ワークフロージョブ

1. **terraform-check**: フォーマットと検証
2. **terraform-plan**: プランの作成（PR時のみ）
3. **terraform-apply**: インフラストラクチャの適用（main ブランチのみ）
4. **build-and-deploy**: アプリケーションのビルドとデプロイ

## 🤖 アプリケーション機能

### 主な機能

✅ **リアルタイムチャット**: Google Gemini との対話
✅ **モデル選択**: 3つの Gemini モデルから選択
  - Gemini Pro: バランスの取れた高性能モデル
  - Gemini 1.5 Pro: 最新の高性能モデル
  - Gemini 1.5 Flash: 高速レスポンスモデル
✅ **レスポンシブデザイン**: モバイル対応
✅ **ローディング表示**: AI処理中の視覚的フィードバック
✅ **エラーハンドリング**: 適切なエラーメッセージ表示

### API エンドポイント

- `GET /`: チャット UI
- `POST /chat`: メッセージ送信と AI レスポンス取得
- `GET /models`: 利用可能なモデル一覧
- `GET /health`: ヘルスチェック

### リクエスト例

```bash
# チャットメッセージを送信
curl -X POST https://YOUR_CLOUD_RUN_URL/chat \
  -H "Content-Type: application/json" \
  -d '{
    "message": "こんにちは！",
    "model": "gemini-pro"
  }'
```

## 💻 ローカル開発

### Ruby アプリケーションをローカルで実行

```bash
cd app/

# 依存関係をインストール
bundle install

# 環境変数を設定
export GCP_PROJECT_ID=your-project-id
export GCP_REGION=asia-northeast1

# アプリケーションを起動
ruby app.rb

# ブラウザで http://localhost:4567 にアクセス
```

### Docker でローカル実行

```bash
cd app/

# イメージをビルド
docker build -t chat-app .

# コンテナを実行
docker run -p 4567:4567 \
  -e GCP_PROJECT_ID=your-project-id \
  -e GCP_REGION=asia-northeast1 \
  -v ~/.config/gcloud:/root/.config/gcloud \
  chat-app

# ブラウザで http://localhost:4567 にアクセス
```

## 🔧 開発とメンテナンス

### Terraform のフォーマット

```bash
cd terraform/
terraform fmt -recursive
```

### Terraform の検証

```bash
cd terraform/
terraform validate
```

### ログの確認

```bash
# Cloud Run のログを表示
gcloud run logs read chat-app --region=asia-northeast1 --limit=50
```

### リソースの削除

```bash
cd terraform/
terraform destroy
```

## 📊 作成される GCP リソース

### 主要リソース

- **Cloud Run Service**: Ruby アプリケーション実行環境
- **Artifact Registry**: Docker イメージリポジトリ
- **Cloud Storage**: Terraform state 保存とログ保存
- **Service Account**: アプリケーション用サービスアカウント
- **IAM Bindings**: 必要な権限設定

### 有効化される API

- AI Platform API
- Cloud Run API
- Artifact Registry API
- Cloud Storage API
- Cloud Build API

## 🔒 セキュリティ考慮事項

1. **サービスアカウント**: 最小権限の原則に従った権限設定
2. **認証**: Vertex AI API へのアクセスはサービスアカウント経由
3. **シークレット管理**: GitHub Secrets で機密情報を管理
4. **バージョニング**: Terraform state のバージョニング有効化

## 💰 コスト最適化

- **Cloud Run**: リクエストベースの課金、アイドル時は0にスケール
- **Artifact Registry**: 使用量ベースの課金
- **Vertex AI**: API呼び出し数に応じた従量課金
- **Storage**: ライフサイクル管理でログを自動削除

## 🛠️ トラブルシューティング

### よくある問題

1. **Vertex AI API エラー**
   ```bash
   # APIが有効化されているか確認
   gcloud services list --enabled | grep aiplatform
   
   # 有効化
   gcloud services enable aiplatform.googleapis.com
   ```

2. **権限エラー**
   ```bash
   # サービスアカウントの権限を確認
   gcloud projects get-iam-policy YOUR_PROJECT_ID \
     --flatten="bindings[].members" \
     --filter="bindings.members:serviceAccount:terraform-sa@*"
   ```

3. **Docker プッシュエラー**
   ```bash
   # Artifact Registry の認証を再設定
   gcloud auth configure-docker asia-northeast1-docker.pkg.dev
   ```

4. **Terraform format エラー**
   ```bash
   # 自動フォーマット
   terraform fmt -recursive
   ```

## 📈 今後の拡張案

- [ ] チャット履歴の永続化（Firestore）
- [ ] ユーザー認証（Firebase Auth / Identity Platform）
- [ ] マルチモーダル対応（画像入力）
- [ ] ストリーミングレスポンス
- [ ] カスタムプロンプトテンプレート
- [ ] APIレート制限
- [ ] モニタリングとアラート（Cloud Monitoring）

## 📝 ライセンス

このプロジェクトは MIT ライセンスの下で公開されています。

## 🤝 コントリビューション

1. このリポジトリをフォーク
2. フィーチャーブランチを作成 (`git checkout -b feature/amazing-feature`)
3. 変更をコミット (`git commit -m 'Add some amazing feature'`)
4. ブランチにプッシュ (`git push origin feature/amazing-feature`)
5. Pull Request を作成

## 📞 サポート

問題や質問がある場合は、GitHub Issues を使用してください。

## 🔗 参考リンク

- [Google Cloud Vertex AI Documentation](https://cloud.google.com/vertex-ai/docs)
- [Gemini API Documentation](https://ai.google.dev/docs)
- [Cloud Run Documentation](https://cloud.google.com/run/docs)
- [Terraform Google Provider](https://registry.terraform.io/providers/hashicorp/google/latest/docs)
- [Sinatra Documentation](http://sinatrarb.com/)

---

**Powered by Google Cloud Platform, Vertex AI & Terraform** 🚀
