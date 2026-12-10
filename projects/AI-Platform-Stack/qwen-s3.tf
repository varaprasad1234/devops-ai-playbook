# ==========================================================
# QWEN MODEL STORAGE - S3
# ==========================================================

data "aws_caller_identity" "qwen_current" {}

resource "random_id" "qwen_bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "qwen_model" {
  bucket = "qwen-model-${data.aws_caller_identity.qwen_current.account_id}-${var.region}-${random_id.qwen_bucket_suffix.hex}"

  tags = {
    Name        = "Qwen Model Storage"
    Environment = "POC"
    Project     = "Enterprise-AI"
  }
}

resource "aws_s3_bucket_public_access_block" "qwen_model" {
  bucket = aws_s3_bucket.qwen_model.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "qwen_model" {
  bucket = aws_s3_bucket.qwen_model.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "qwen_model" {
  bucket = aws_s3_bucket.qwen_model.id

  versioning_configuration {
    status = "Enabled"
  }
}

# ==========================================================
# IAM ROLE - EKS POD IDENTITY
# ==========================================================

resource "aws_iam_role" "qwen_pod_role" {
  name = "${var.cluster_name}-qwen-pod-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "pods.eks.amazonaws.com"
      }

      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]
    }]
  })

  tags = {
    Project = "Enterprise-AI"
  }
}

# ==========================================================
# S3 READ ACCESS FOR QWEN PODS
# ==========================================================

resource "aws_iam_role_policy" "qwen_s3_access" {
  name = "QwenModelS3ReadAccess"
  role = aws_iam_role.qwen_pod_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = aws_s3_bucket.qwen_model.arn
      },
      {
        Effect = "Allow"

        Action = [
          "s3:GetObject"
        ]

        Resource = "${aws_s3_bucket.qwen_model.arn}/*"
      }
    ]
  })
}

# ==========================================================
# EKS POD IDENTITY ASSOCIATION
# ==========================================================

resource "aws_eks_pod_identity_association" "qwen" {
  cluster_name    = module.eks.cluster_name
  namespace       = "qwen"
  service_account = "qwen-api"
  role_arn        = aws_iam_role.qwen_pod_role.arn

  depends_on = [
    module.eks,
    aws_iam_role_policy.qwen_s3_access
  ]
}

# ==========================================================
# ECR REPOSITORY
# ==========================================================

resource "aws_ecr_repository" "qwen" {
  name                 = "enterprise-ai/qwen-api"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Project = "Enterprise-AI"
  }
}
