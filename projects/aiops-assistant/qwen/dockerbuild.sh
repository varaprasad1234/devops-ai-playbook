export AWS_REGION=us-east-1
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export ECR_REPO=enterprise-ai/qwen-api
export ECR_URI=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO
export IMAGE_TAG=v1

# Login to ECR
aws ecr get-login-password --region $AWS_REGION | \
docker login --username AWS --password-stdin \
$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build image
docker build -t $ECR_URI:$IMAGE_TAG .

# Also tag latest
docker tag $ECR_URI:$IMAGE_TAG $ECR_URI:latest

# Push both tags
docker push $ECR_URI:$IMAGE_TAG
docker push $ECR_URI:latest

echo "Image pushed: $ECR_URI:$IMAGE_TAG"
