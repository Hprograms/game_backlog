# ==========================================
# アプリ全体で共有する定数（locals）
# プロジェクト名・リージョン・ドメインなどの直書きを一元管理する
# ==========================================

locals {
  project_name = "tsumiquest"
  aws_region   = "ap-northeast-1"

  # CloudFront のオリジン（ECS Fargate の最新パブリックIPを GitHub Actions が自動更新する）
  origin_domain_name = "origin.${var.domain_name}"

  # 本番環境におけるフロントエンドのオリジン URL（Rails 側の CORS 設定で使用）
  frontend_origin_url = "https://${var.domain_name}"
}
