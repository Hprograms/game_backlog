# ==========================================
# Terraform 実行後に出力する参照値（outputs）
# GitHub Actions のデプロイ設定や動作確認時に使う値を一覧化する
# ==========================================

output "frontend_s3_bucket_name" {
  description = "React ビルド成果物（dist/）を配置する S3 バケット名"
  value       = aws_s3_bucket.frontend.bucket
}

output "app_cloudfront_distribution_id" {
  description = "アプリ配信用 CloudFront ディストリビューション ID（デプロイ後のキャッシュ無効化で使用）"
  value       = aws_cloudfront_distribution.app.id
}

output "app_cloudfront_domain_name" {
  description = "アプリ配信用 CloudFront のドメイン名"
  value       = aws_cloudfront_distribution.app.domain_name
}

output "image_cloudfront_domain_name" {
  description = "ゲーム画像配信用 CloudFront のドメイン名（Rails の CLOUDFRONT_DOMAIN に設定）"
  value       = aws_cloudfront_distribution.s3_distribution.domain_name
}

output "image_s3_bucket_name" {
  description = "Active Storage のゲーム画像を保存する S3 バケット名"
  value       = aws_s3_bucket.app_storage.bucket
}
