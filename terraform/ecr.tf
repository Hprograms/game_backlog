# ==========================================
# コンテナレジストリ（Amazon ECR）
# Rails API（backend/）の Docker イメージを格納する
# ==========================================

resource "aws_ecr_repository" "rails" {
  name                 = "${local.project_name}-rails"
  image_tag_mutability = "MUTABLE"

  # イメージプッシュ時に脆弱性スキャンを自動実行する
  image_scanning_configuration {
    scan_on_push = true
  }
}
