#!/bin/bash

set -e

export AWS_REGION=us-east-1

export AWS_ACCOUNT_ID=$(aws sts get-caller-identity \
    --query Account --output text)

export ECR_REPO=enterprise-ai/kira-ui

export ECR_URI=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO

export IMAGE_TAG=v1

echo "AWS Account: $AWS_ACCOUNT_ID"
echo "ECR Repository: $ECR_URI"

# Create ECR repository if it does not exist

aws ecr describe-repositories \
    --repository-names $ECR_REPO \
    --region $AWS_REGION >/dev/null 2>&1 || \
aws ecr create-repository \
    --repository-name $ECR_REPO \
    --region $AWS_REGION

# Login to ECR

aws ecr get-login-password --region $AWS_REGION | \
docker login --username AWS --password-stdin \
$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build image

docker build -t $ECR_URI:$IMAGE_TAG .

# Tag latest

docker tag $ECR_URI:$IMAGE_TAG $ECR_URI:latest

# Push images

docker push $ECR_URI:$IMAGE_TAG

docker push $ECR_URI:latest

echo "----------------------------------"
echo "KIRA image pushed successfully"
echo "$ECR_URI:$IMAGE_TAG"
echo "----------------------------------"
