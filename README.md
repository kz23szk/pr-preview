# pr-preview

mirage-ecs を使った PR プレビュー環境。
Pull Request 上でスラッシュコマンドを実行すると ECR イメージと ECS タスク定義が作成され、mirage-ecs の Web UI または API でプレビュー環境を起動できる。

---

## アーキテクチャ

```
Route53 (*.dev.kz23szk.click)
        ↓ ワイルドカード A レコード
    ALB (HTTPS / ACM 証明書)
        │
        ├── /          → mirage-ecs ECS Service
        │                  ├── 管理 Web UI（タスクの起動・停止）
        │                  └── リバースプロキシ（サブドメイン → ECS タスク）
        │
        └── {name}.dev.kz23szk.click
                       → mirage-ecs が起動した ECS タスク（プレビューコンテナ）
```

### AWS リソース一覧

| リソース | 内容 |
|---|---|
| VPC / Subnet / SG | ネットワーク基盤 |
| ACM | `*.dev.kz23szk.click` のワイルドカード証明書 |
| ALB | HTTPS 終端・ルーティング |
| Route53 | `*.dev.kz23szk.click` → ALB |
| ECS Cluster | mirage-ecs 本体 + プレビューコンテナの実行基盤 |
| ECR リポジトリ | プレビュー用 Web サーバーのイメージ置き場 |
| ECS Service | mirage-ecs（常時起動） |
| ECS Task Definition | プレビューコンテナのテンプレート（PR ごとに新リビジョン登録） |
| IAM Role | mirage-ecs が RunTask 等を呼ぶための権限、タスク実行ロール |
| CloudWatch Logs | mirage-ecs・プレビューコンテナのログ |
| S3 | mirage-ecs の設定ファイル置き場 |

---

## ディレクトリ構成

```
/
├── README.md
├── terraform/                  # AWS インフラ定義
│   ├── config.tf               # provider / backend 設定
│   ├── variables.tf            # 変数定義
│   ├── vpc.tf                  # VPC, Subnet, Internet Gateway
│   ├── sg.tf                   # Security Group
│   ├── acm.tf                  # ACM 証明書 (*.dev.kz23szk.click)
│   ├── alb.tf                  # ALB, Listener, Target Group
│   ├── route53.tf              # DNS レコード
│   ├── ecr.tf                  # ECR リポジトリ
│   ├── iam.tf                  # IAM Role / Policy
│   ├── logs.tf                 # CloudWatch Log Group
│   ├── s3.tf                   # S3 バケット（mirage-ecs 設定用）
│   ├── ecs.tf                  # ECS Cluster / Service / Task Definition
│   └── mirage-ecs-config.yaml  # mirage-ecs 設定ファイル（S3 にアップロード）
│
├── app/                        # プレビュー用 Web サーバー
│   ├── Dockerfile
│   └── html/
│       └── index.html
│
└── .github/
    └── workflows/
        └── preview.yml         # PR スラッシュコマンド対応 GitHub Actions
```

---

## PR プレビューのフロー

### 1. PR 上でコマンドを実行

PR のコメントに以下を投稿する：

```
/preview
```

### 2. GitHub Actions が自動実行

```
issue_comment イベント検知 (/preview コマンド)
  ↓
PR 番号・ブランチ名を取得
  ↓
AWS 認証（OIDC）
  ↓
Docker ビルド & ECR プッシュ
  イメージタグ: pr-{PR番号}
  (例) 123456789012.dkr.ecr.ap-northeast-1.amazonaws.com/pr-preview-web:pr-42
  ↓
ECS タスク定義を登録
  family: pr-preview-pr{PR番号}
  ↓
PR にコメントで完了通知（起動方法を案内）
```

### 3. mirage-ecs でプレビューを起動

**Web UI から起動する場合：**

`https://mirage.dev.kz23szk.click` にアクセスし、
タスク定義 `pr-preview-pr{PR番号}` を選択して起動する。

**curl で API を叩く場合：**

```bash
# タスクを起動（name はサブドメインになる）
curl -X POST https://mirage.dev.kz23szk.click/api/launch \
  -H "Authorization: Bearer ${MIRAGE_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "subdomain": "pr-42",
    "taskdef": "pr-preview-pr42"
  }'

# プレビュー URL にアクセス
# https://pr-42.dev.kz23szk.click

# タスクを停止
curl -X POST https://mirage.dev.kz23szk.click/api/terminate \
  -H "Authorization: Bearer ${MIRAGE_TOKEN}" \
  -d 'subdomain=pr-42'
```

---

## セットアップ手順

### 前提条件

- AWS CLI が設定済みであること
- Terraform >= 1.6 がインストール済みであること
- Route53 で `kz23szk.click` を管理していること
- GitHub リポジトリで Actions が有効であること

### Step 1: Terraform でインフラ構築

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### Step 2: mirage-ecs 設定ファイルを S3 にアップロード

Terraform apply 時に自動でアップロードされる。
手動でアップロードする場合：

```bash
aws s3 cp terraform/mirage-ecs-config.yaml s3://{バケット名}/config.yaml
```

### Step 3: GitHub Actions シークレットを設定

リポジトリの Settings → Secrets and variables → Actions に以下を設定：

| シークレット名 | 内容 |
|---|---|
| `AWS_ROLE_ARN` | GitHub Actions 用 IAM Role の ARN |
| `AWS_REGION` | `ap-northeast-1` |
| `ECR_REPOSITORY` | ECR リポジトリ URI |
| `ECS_TASK_DEFINITION_FAMILY` | ベースとなるタスク定義のファミリー名 |

### Step 4: 動作確認

1. テスト PR を作成する
2. PR に `/preview` とコメントする
3. Actions が完了したら mirage-ecs Web UI または curl でタスクを起動する
4. `https://pr-{番号}.dev.kz23szk.click` にアクセスしてプレビューを確認する

---

## 開発メモ

- mirage-ecs: https://github.com/acidlemon/mirage-ecs
- プレビューコンテナは Fargate で起動（コスト削減のため SPOT も検討可）
- ECS タスクは mirage-ecs の設定で自動パージ（一定時間後に停止）が可能
- ALB のリスナールールで mirage-ecs の管理 UI は Basic 認証または OIDC で保護する
