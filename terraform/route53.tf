# ==========================================
# DNS 設定（Amazon Route 53）
# 公開ドメイン（tsumiquest.com）を CloudFront へ、オリジンドメインを ECS へ紐づける
# ==========================================

# ツミクエストのホストゾーン（誤削除防止のため prevent_destroy を有効化）
resource "aws_route53_zone" "main" {
  name = var.domain_name

  lifecycle {
    prevent_destroy = true
  }
}

# 公開ドメイン（tsumiquest.com）→ アプリ配信用 CloudFront への ALIAS レコード
resource "aws_route53_record" "app" {
  zone_id = aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.app.domain_name
    zone_id                = aws_cloudfront_distribution.app.hosted_zone_id
    evaluate_target_health = false
  }
}

# CloudFront → ECS Fargate 用のオリジン A レコード（origin.tsumiquest.com）
# Fargate タスク起動ごとにパブリック IP が変わるため、GitHub Actions が最新 IP で UPSERT する
# Terraform 適用時に GitHub Actions が更新した IP を上書きしないよう ignore_changes を設定
resource "aws_route53_record" "origin" {
  zone_id = aws_route53_zone.main.zone_id
  name    = local.origin_domain_name
  type    = "A"
  ttl     = 60
  records = ["127.0.0.1"]

  lifecycle {
    ignore_changes = [records]
  }
}
