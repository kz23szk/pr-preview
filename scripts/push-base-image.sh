#!/bin/bash
set -euo pipefail

REGION="ap-northeast-1"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Terraform output から ECR リポジトリ URL を取得
echo "==> Getting ECR repository URL from Terraform..."
ECR_REPO_URL=$(cd "${REPO_ROOT}/terraform" && terraform output -raw ecr_repository_url)
echo "    ECR: ${ECR_REPO_URL}"

ACCOUNT_ID=$(echo "${ECR_REPO_URL}" | cut -d'.' -f1)

# ECR へログイン
echo "==> Logging in to ECR..."
aws ecr get-login-password --region "${REGION}" \
  | docker login --username AWS --password-stdin "${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"

# ビルド（Fargate は x86_64 のため --platform 指定）
echo "==> Building image..."
docker build \
  --platform linux/amd64 \
  -t "${ECR_REPO_URL}:latest" \
  "${REPO_ROOT}/app"

# push
echo "==> Pushing image..."
docker push "${ECR_REPO_URL}:latest"

echo ""
echo "Done! Image pushed: ${ECR_REPO_URL}:latest"
