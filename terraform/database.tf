# ==========================================
# データベース（Amazon RDS for PostgreSQL）
# ユーザー・ゲーム・トロフィー・アクティビティ等の永続データをプライベートサブネットに配置
# ==========================================

# SSM Parameter Store から本番 DB パスワードを復号して取得
data "aws_ssm_parameter" "db_password" {
  name            = "/${local.project_name}/production/db_password"
  with_decryption = true
}

# RDS を配置するプライベートサブネットグループ（2AZ）
resource "aws_db_subnet_group" "main" {
  name       = "${local.project_name}-db-subnet-group"
  subnet_ids = [aws_subnet.private_1a.id, aws_subnet.private_1c.id]
}

# PostgreSQL インスタンス（コスト最適化のため削除時の最終スナップショットはスキップ）
resource "aws_db_instance" "main" {
  identifier             = "${local.project_name}-db"
  engine                 = "postgres"
  engine_version         = "15"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "${local.project_name}_production"
  username               = "postgres"
  password               = data.aws_ssm_parameter.db_password.value
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  skip_final_snapshot    = true
}
