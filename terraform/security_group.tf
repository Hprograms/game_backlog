# ==========================================
# セキュリティグループ定義（ECS / RDS / ElastiCache）
# RDS と Redis は ECS からの特定ポート通信のみを許可する
# ==========================================

# ECS Fargate（Rails API サーバー）用セキュリティグループ
resource "aws_security_group" "ecs" {
  name        = "${local.project_name}-ecs-sg"
  description = "Security group for ECS"
  vpc_id      = aws_vpc.main.id

  # CloudFront からの HTTP（80番）リクエストを受け付ける
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # IGDB / DeepL / Clerk / S3 / RDS / Redis などへのアウトバウンド通信を許可
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.project_name}-ecs-sg"
  }
}

# RDS for PostgreSQL 用セキュリティグループ
resource "aws_security_group" "rds" {
  name        = "${local.project_name}-rds-sg"
  description = "Security group for RDS"
  vpc_id      = aws_vpc.main.id

  # ECS からの PostgreSQL（5432番）接続のみ許可
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ecs.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.project_name}-rds-sg"
  }
}

# ElastiCache for Redis 用セキュリティグループ
resource "aws_security_group" "redis" {
  name        = "${local.project_name}-redis-sg"
  description = "Security group for ElastiCache Redis"
  vpc_id      = aws_vpc.main.id

  # ECS からの Redis（6379番）接続のみ許可
  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.ecs.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.project_name}-redis-sg"
  }
}
