# ==========================================
# アプリケーション実行基盤（Amazon ECS Fargate）
# Rails JSON API（backend/）コンテナを実行するクラスター・タスク定義・サービスを管理する
# ==========================================

# ECS クラスター
resource "aws_ecs_cluster" "main" {
  name = "${local.project_name}-ecs"
}

# Rails コンテナの標準出力ログを集約する CloudWatch Logs グループ（30日保持）
resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${local.project_name}-ecs"
  retention_in_days = 30
}

# Rails API コンテナのタスク定義（0.25 vCPU / 512MB メモリ）
resource "aws_ecs_task_definition" "app" {
  family                   = "${local.project_name}-ecs-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn

  container_definitions = jsonencode([
    {
      name      = "rails"
      image     = "${aws_ecr_repository.rails.repository_url}:latest"
      essential = true
      # 起動時にマイグレーションとトロフィー等の初期データ投入を行ってから Puma を起動
      command = ["bash", "-c", "bundle exec rails db:migrate && bundle exec rails db:seed && rm -f tmp/pids/server.pid && bundle exec rails s -p 80 -b '0.0.0.0'"]
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
          protocol      = "tcp"
        }
      ]
      environment = [
        { name = "RAILS_ENV", value = "production" },
        { name = "RAILS_LOG_TO_STDOUT", value = "true" },
        { name = "DATABASE_URL", value = "postgres://postgres:${urlencode(data.aws_ssm_parameter.db_password.value)}@${aws_db_instance.main.endpoint}/${local.project_name}_production" },
        { name = "REDIS_URL", value = "redis://${aws_elasticache_cluster.main.cache_nodes[0].address}:6379/0" },
        { name = "AWS_BUCKET", value = aws_s3_bucket.app_storage.bucket },
        { name = "AWS_REGION", value = local.aws_region },
        # Active Storage の画像配信用 CloudFront ドメイン（backend/config/environments/production.rb で参照）
        { name = "CLOUDFRONT_DOMAIN", value = aws_cloudfront_distribution.s3_distribution.domain_name },
        # CORS 許可オリジン（backend/config/initializers/cors.rb で参照）
        { name = "FRONTEND_ORIGINS", value = local.frontend_origin_url }
      ]
      # 機密情報はすべて SSM Parameter Store（SecureString）から起動時に注入する
      secrets = [
        { name = "AWS_ACCESS_KEY_ID", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/aws_access_key_id" },
        { name = "AWS_SECRET_ACCESS_KEY", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/aws_secret_access_key" },
        { name = "RAILS_MASTER_KEY", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/rails_master_key" },
        { name = "IGDB_CLIENT_ID", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/igdb_client_id" },
        { name = "IGDB_CLIENT_SECRET", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/igdb_client_secret" },
        { name = "CLERK_PUBLISHABLE_KEY", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/clerk_publishable_key" },
        { name = "CLERK_SECRET_KEY", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/clerk_secret_key" },
        { name = "DEEPL_API_KEY", valueFrom = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/production/deepl_api_key" }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = local.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}

# ECS サービス（パブリックサブネットで Fargate タスクを1台常時稼働）
resource "aws_ecs_service" "app" {
  name            = "${local.project_name}-ecs-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = [aws_subnet.public_1a.id, aws_subnet.public_1c.id]
    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = true
  }
}
