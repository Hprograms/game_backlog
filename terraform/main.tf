# ==========================================
# Terraform 本体設定・AWS プロバイダ・共通データソース
# ==========================================

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# メインリージョン（東京リージョン）
provider "aws" {
  region = local.aws_region
}

# CloudFront に紐づける ACM SSL 証明書はバージニア北部（us-east-1）必須のため別プロバイダを定義
provider "aws" {
  alias  = "virginia"
  region = "us-east-1"
}

# 現在の AWS アカウント ID を取得（IAM ポリシーや SSM ARN の組み立てに使用）
data "aws_caller_identity" "current" {}

# 現在の AWS リージョン名を取得
data "aws_region" "current" {}
