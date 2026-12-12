# ==========================================
# CDN・HTTPS 配信設定（Amazon CloudFront）
# 1. 画像配信用（s3_distribution）: ゲーム画像用 S3 を CDN 配信
# 2. アプリ配信用（app）: tsumiquest.com を受け、パスに応じて React(S3) と Rails API(ECS) へ振り分け
# ==========================================

# ------------------------------------------
# 共通: AWS マネージドキャッシュ／オリジンリクエストポリシー
# ------------------------------------------
# API リクエスト向け（キャッシュを無効化し、毎回 ECS へ転送）
data "aws_cloudfront_cache_policy" "caching_disabled" {
  name = "Managed-CachingDisabled"
}

# 静的ファイル（React ビルド成果物・画像）向け（最適なキャッシュ設定）
data "aws_cloudfront_cache_policy" "caching_optimized" {
  name = "Managed-CachingOptimized"
}

# API リクエストの Authorization ヘッダーやクエリ文字列・Cookie をそのまま ECS へ転送
data "aws_cloudfront_origin_request_policy" "all_viewer" {
  name = "Managed-AllViewer"
}

# ------------------------------------------
# 1. ゲーム画像配信用 CloudFront（Active Storage S3）
# ※ 既存リソース保護のため論理名 main / s3_distribution を維持
# ------------------------------------------
resource "aws_cloudfront_origin_access_control" "main" {
  name                              = "${local.project_name}-s3-oac"
  description                       = "OAC for TsumiQuest image S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "s3_distribution" {
  origin {
    domain_name              = aws_s3_bucket.app_storage.bucket_regional_domain_name
    origin_id                = "S3-tsumiquest-image-bucket"
    origin_access_control_id = aws_cloudfront_origin_access_control.main.id
  }

  enabled         = true
  is_ipv6_enabled = true
  comment         = "CDN for TsumiQuest game images (S3)"

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-tsumiquest-image-bucket"
    viewer_protocol_policy = "redirect-to-https"
    cache_policy_id        = data.aws_cloudfront_cache_policy.caching_optimized.id
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

# ------------------------------------------
# 2. アプリ配信用 CloudFront（tsumiquest.com）
#    - /api/*, /rails/active_storage/*, /up -> ECS Fargate（Rails API）
#    - その他すべて（Default）               -> S3（React SPA）
# ------------------------------------------
# フロントエンド用 S3 へのアクセス制御（OAC）
resource "aws_cloudfront_origin_access_control" "frontend" {
  name                              = "${local.project_name}-frontend-oac"
  description                       = "OAC for TsumiQuest React frontend S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# React Router のクライアントサイドルーティング対応（例: /games/1 の直アクセス・リロード）
# custom_error_response ではなく default_cache_behavior 専用の CloudFront Function を使うことで、
# /api/* が返す 404/403 JSON を /index.html で誤って上書きしないようにする
resource "aws_cloudfront_function" "frontend_spa_rewrite" {
  name    = "${local.project_name}-frontend-spa-rewrite"
  runtime = "cloudfront-js-2.0"
  comment = "拡張子のないSPAルートを /index.html へ書き換える"
  publish = true

  code = <<-EOF
    function handler(event) {
      var request = event.request;
      var uri = request.uri;

      // 末尾が "/" または拡張子を含まないパス（例: /games, /games/123）は SPA の index.html を返す
      if (uri.endsWith("/") || !uri.includes(".")) {
        request.uri = "/index.html";
      }

      return request;
    }
  EOF
}

resource "aws_cloudfront_distribution" "app" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "CDN for TsumiQuest Web App (React SPA + Rails API)"
  aliases             = [var.domain_name]
  default_root_object = "index.html"

  # Origin 1: React フロントエンド用 S3 バケット
  origin {
    domain_name              = aws_s3_bucket.frontend.bucket_regional_domain_name
    origin_id                = "S3-tsumiquest-frontend-bucket"
    origin_access_control_id = aws_cloudfront_origin_access_control.frontend.id
  }

  # Origin 2: Rails JSON API（ECS Fargate）
  origin {
    domain_name = local.origin_domain_name
    origin_id   = "ecs-app-origin"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # パス振り分け 1: JSON API（/api/*）をキャッシュなしで ECS へ転送
  ordered_cache_behavior {
    path_pattern             = "/api/*"
    target_origin_id         = "ecs-app-origin"
    viewer_protocol_policy   = "redirect-to-https"
    allowed_methods          = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods           = ["GET", "HEAD"]
    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer.id
  }

  # パス振り分け 2: Active Storage の画像リダイレクト／配信エンドポイントを ECS へ転送
  ordered_cache_behavior {
    path_pattern             = "/rails/active_storage/*"
    target_origin_id         = "ecs-app-origin"
    viewer_protocol_policy   = "redirect-to-https"
    allowed_methods          = ["GET", "HEAD", "OPTIONS"]
    cached_methods           = ["GET", "HEAD"]
    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer.id
  }

  # パス振り分け 3: Rails のヘルスチェックエンドポイント（/up）を ECS へ転送
  ordered_cache_behavior {
    path_pattern             = "/up"
    target_origin_id         = "ecs-app-origin"
    viewer_protocol_policy   = "redirect-to-https"
    allowed_methods          = ["GET", "HEAD"]
    cached_methods           = ["GET", "HEAD"]
    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer.id
  }

  # デフォルト: React SPA（HTML / JS / CSS / 静的画像）をフロント用 S3 から配信
  default_cache_behavior {
    target_origin_id       = "S3-tsumiquest-frontend-bucket"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = data.aws_cloudfront_cache_policy.caching_optimized.id

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.frontend_spa_rewrite.arn
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.app.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name = "${local.project_name}-app-cdn"
  }
}
