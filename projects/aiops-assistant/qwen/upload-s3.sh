BUCKET=$(terraform -chdir=../EKS-Newmodule-21-sep-2026- output -raw qwen_s3_bucket)

aws s3 sync \
  ./Qwen2.5-0.5B-Instruct/ \
  s3://$BUCKET/Qwen2.5-0.5B-Instruct/ \
  --region us-east-1
