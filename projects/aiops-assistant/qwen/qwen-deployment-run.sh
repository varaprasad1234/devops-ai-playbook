cd /home/vara/Assignment-g42/qwen

TF_DIR="/home/vara/Assignment-g42/EKS-Newmodule-21-sep-2026-"

BUCKET=$(terraform -chdir="$TF_DIR" output -raw qwen_s3_bucket)
ECR_URI=$(terraform -chdir="$TF_DIR" output -raw qwen_ecr_repository_url)

export MODEL_S3_URI="s3://${BUCKET}/Qwen2.5-0.5B-Instruct/"
export ECR_IMAGE="${ECR_URI}:v1"

echo "Model: $MODEL_S3_URI"
echo "Image: $ECR_IMAGE"

sed \
  -e "s|REPLACE_MODEL_S3_URI|${MODEL_S3_URI}|g" \
  -e "s|REPLACE_ECR_IMAGE|${ECR_IMAGE}|g" \
  qwen-deployment.yaml > qwen-deployment-rendered.yaml

kubectl apply -f qwen-deployment-rendered.yaml
