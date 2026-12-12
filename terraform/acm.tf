# ==========================================
# SSL 証明書（ACM）と DNS 検証レコード
# CloudFront で独自ドメイン HTTPS を有効にするため、us-east-1 で発行する
# ==========================================

# CloudFront 用 SSL 証明書（バージニア北部リージョン必須）
resource "aws_acm_certificate" "app" {
  provider          = aws.virginia
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${local.project_name}-acm"
  }
}

# ACM が発行するドメイン所有権確認用の CNAME レコードを Route 53 に自動登録
resource "aws_route53_record" "acm_validation" {
  for_each = {
    for dvo in aws_acm_certificate.app.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

# DNS 検証が完了して証明書が ISSUED になるまで待機するリソース
resource "aws_acm_certificate_validation" "app" {
  provider                = aws.virginia
  certificate_arn         = aws_acm_certificate.app.arn
  validation_record_fqdns = [for record in aws_route53_record.acm_validation : record.fqdn]
}
