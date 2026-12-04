#!/bin/bash

set -euo pipefail

# AWS configuration
AWS_REGION="${AWS_REGION:-us-east-1}"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "=========================================="
echo " AWS ECR Image Update"
echo "=========================================="
echo "AWS Account : ${AWS_ACCOUNT_ID}"
echo "AWS Region  : ${AWS_REGION}"
echo "ECR Registry: ${ECR_REGISTRY}"
echo

# Repository-to-Kubernetes-manifest mapping
declare -A IMAGES=(
    ["auth"]="k8s/backend/auth.yml"
    ["order-service"]="k8s/backend/order-service.yml"
    ["orders"]="k8s/backend/orders.yml"
    ["gateway"]="k8s/backend/gateway.yml"
    ["frontend"]="k8s/frontend/deployment.yml"
    ["user-service"]="k8s/backend/user-service.yml"
    ["product-service"]="k8s/backend/product-service.yml"
)

declare -A IMAGE_URIS

echo "Step 1: Retrieving latest ECR image tags"
echo

# Fetch and validate all images before modifying files
for REPO in "${!IMAGES[@]}"; do

    FILE="${IMAGES[$REPO]}"

    if [[ ! -f "$FILE" ]]; then
        echo "ERROR: Manifest not found: $FILE"
        exit 1
    fi

    TAG=$(aws ecr describe-images \
        --repository-name "$REPO" \
        --region "$AWS_REGION" \
        --query 'sort_by(imageDetails[?imageTags!=null], &imagePushedAt)[-1].imageTags[0]' \
        --output text)

    if [[ -z "$TAG" || "$TAG" == "None" ]]; then
        echo "ERROR: No tagged image found for repository: $REPO"
        exit 1
    fi

    IMAGE_URI="${ECR_REGISTRY}/${REPO}:${TAG}"

    IMAGE_URIS["$REPO"]="$IMAGE_URI"

    echo "$REPO -> $IMAGE_URI"

done

echo
echo "Step 2: Validating Kubernetes manifests"
echo

# Ensure each manifest has exactly one image line.
for REPO in "${!IMAGES[@]}"; do

    FILE="${IMAGES[$REPO]}"

    IMAGE_COUNT=$(grep -cE '^[[:space:]]*image:[[:space:]]*' "$FILE" || true)

    if [[ "$IMAGE_COUNT" -ne 1 ]]; then
        echo "ERROR: Expected exactly one image line in $FILE"
        echo "Found: $IMAGE_COUNT"
        echo "No manifests have been modified."
        exit 1
    fi

done

echo "All seven manifests passed validation."

echo
echo "Step 3: Updating Kubernetes manifests"
echo

for REPO in "${!IMAGES[@]}"; do

    FILE="${IMAGES[$REPO]}"
    IMAGE_URI="${IMAGE_URIS[$REPO]}"

    # Keep a backup before modifying the manifest.
    cp "$FILE" "${FILE}.bak"

    # Replace the existing image reference.
    IMAGE_URI="$IMAGE_URI" python3 - "$FILE" <<'PY'
import os
import re
import sys

file_path = sys.argv[1]
image_uri = os.environ["IMAGE_URI"]

with open(file_path, "r") as file:
    content = file.read()

updated, count = re.subn(
    r"^(\s*image:\s*).+$",
    lambda match: match.group(1) + image_uri,
    content,
    count=1,
    flags=re.MULTILINE
)

if count != 1:
    raise SystemExit(f"ERROR: Could not update image in {file_path}")

with open(file_path, "w") as file:
    file.write(updated)
PY

    echo "Updated: $FILE"

done

echo
echo "=========================================="
echo " ECR Image Update Completed Successfully"
echo "=========================================="

echo
echo "Updated image references:"
grep -nE '^[[:space:]]*image:[[:space:]]*' \
    k8s/backend/auth.yml \
    k8s/backend/order-service.yml \
    k8s/backend/orders.yml \
    k8s/backend/gateway.yml \
    k8s/frontend/deployment.yml \
    k8s/backend/user-service.yml \
    k8s/backend/product-service.yml

echo
echo "Backup files created with .bak extension."
