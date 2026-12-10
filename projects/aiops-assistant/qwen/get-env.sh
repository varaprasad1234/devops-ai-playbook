#!/bin/bash
set -euo pipefail

# Actual project locations
QWEN_DIR="/home/vara/Assignment-g42/qwen"
TF_DIR="/home/vara/Assignment-g42/EKS-Newmodule-21-sep-2026-"

AWS_REGION="us-east-1"
IMAGE_TAG="v1"

echo "Reading Terraform outputs..."

export ECR_URI=$(terraform -chdir="$TF_DIR" output -raw qwen_ecr_repository_url)
export BUCKET=$(terraform -chdir="$TF_DIR" output -raw qwen_s3_bucket)
export MODEL_S3_URI="s3://${BUCKET}/Qwen2.5-0.5B-Instruct/"
export APP_URL=$(terraform -chdir="$TF_DIR" output -raw app_url)
export APP_HOST="${APP_URL#https://}"
export APP_HOST="${APP_HOST%%/*}"

echo
echo "========== QWEN ENVIRONMENT =========="
echo "Qwen directory : $QWEN_DIR"
echo "Terraform      : $TF_DIR"
echo "AWS Region     : $AWS_REGION"
echo "ECR            : $ECR_URI"
echo "Image Tag      : $IMAGE_TAG"
echo "S3 Bucket      : $BUCKET"
echo "Model S3 URI   : $MODEL_S3_URI"
echo "Application URL: $APP_URL"
echo "Application Host: $APP_HOST"
echo "======================================"
