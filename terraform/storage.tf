# ==========================================
# S3 バケット定義（ゲーム画像保存用 + React フロントエンド配信用）
# どちらのバケットもパブリックアクセスを完全遮断し、CloudFront（OAC）経由のみ許可する
# ==========================================

# ------------------------------------------
# 1. ゲーム画像保存用 S3 バケット（Active Storage）
# ※ 既存リソース保護のため論理名 app_storage を維持
# ------------------------------------------
resource "aws_s3_bucket" "app_storage" {
  bucket = "${local.project_name}-image-bucket"

  tags = {
    Name = "${local.project_name}-image-bucket"
  }
}

resource "aws_s3_bucket_public_access_block" "app_storage" {
  bucket                  = aws_s3_bucket.app_storage.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 画像配信用 CloudFront（s3_distribution）からの読み取りのみ許可
resource "aws_s3_bucket_policy" "app_storage_policy" {
  bucket = aws_s3_bucket.app_storage.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.app_storage.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.s3_distribution.arn
          }
        }
      }
    ]
  })
}

# ------------------------------------------
# 2. React フロントエンド配信用 S3 バケット（frontend/dist/ 配置先）
# ------------------------------------------
resource "aws_s3_bucket" "frontend" {
  bucket = "${local.project_name}-frontend-bucket"

  tags = {
    Name = "${local.project_name}-frontend-bucket"
  }
}

resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket                  = aws_s3_bucket.frontend.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# アプリ配信用 CloudFront（app）からの読み取りのみ許可
resource "aws_s3_bucket_policy" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.frontend.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.app.arn
          }
        }
      }
    ]
  })
}
