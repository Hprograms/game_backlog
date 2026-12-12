# ==========================================
# IAM ロール・ポリシー定義
# ECS タスク実行ロール（ECR/CloudWatch/SSM）と Lambda 実行ロールを管理する
# ==========================================

# ------------------------------------------
# 1. ECS タスク実行ロール（Rails API コンテナ起動用）
# ------------------------------------------
resource "aws_iam_role" "ecs_task_execution_role" {
  name = "${local.project_name}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })
}

# ECR イメージのプルと CloudWatch Logs 出力を許可する AWS 管理ポリシー
resource "aws_iam_role_policy_attachment" "ecs_task_execution_role_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# SSM Parameter Store からツミクエスト用の機密情報のみ読み取りを許可する最小権限ポリシー
resource "aws_iam_role_policy" "ecs_ssm_policy" {
  name = "${local.project_name}-ecs-ssm-policy"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameters",
          "ssm:GetParameter"
        ]
        Resource = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${local.project_name}/*"
      }
    ]
  })
}

# ------------------------------------------
# 2. Lambda 実行ロール（Discord 通知用）
# ------------------------------------------
resource "aws_iam_role" "lambda_discord_notifier" {
  name = "${local.project_name}-lambda-discord-notifier-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# Lambda が自身の実行ログを CloudWatch Logs に出力するための AWS 管理ポリシー
resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_discord_notifier.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
