# ==========================================
# Discord 通知用 AWS Lambda（Go）と SNS サブスクリプション
# CloudWatch Alarm の発火・復旧通知を SNS 経由で受け取り、Discord へ送信する
# ==========================================

# 1. SSM Parameter Store から Discord Webhook URL を取得
# ※ 既存 SSM パラメータ名に合わせるため、ここだけ /tsumiquest/DISCORD_WEBHOOK_URL を使用
data "aws_ssm_parameter" "discord_webhook_url" {
  name            = "/${local.project_name}/DISCORD_WEBHOOK_URL"
  with_decryption = true
}

# 2. ビルド済み Go バイナリをデプロイ用 ZIP にアーカイブ
data "archive_file" "discord_notifier" {
  type        = "zip"
  source_file = "${path.module}/lambda/discord_notifier/bootstrap"
  output_path = "${path.module}/lambda/discord_notifier/discord_notifier.zip"
}

# 3. Discord 通知用 Lambda 関数本体
resource "aws_lambda_function" "discord_notifier" {
  function_name = "${local.project_name}-discord-notifier"
  role          = aws_iam_role.lambda_discord_notifier.arn
  handler       = "bootstrap"
  runtime       = "provided.al2023"
  architectures = ["x86_64"]

  filename         = data.archive_file.discord_notifier.output_path
  source_code_hash = data.archive_file.discord_notifier.output_base64sha256

  memory_size = 128
  timeout     = 10

  environment {
    variables = {
      DISCORD_WEBHOOK_URL = data.aws_ssm_parameter.discord_webhook_url.value
    }
  }

  tags = {
    Name = "${local.project_name}-discord-notifier"
  }
}

# 4. SNS トピックから Lambda 関数への転送サブスクリプション
resource "aws_sns_topic_subscription" "discord_notifier" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.discord_notifier.arn
}

# 5. SNS がこの Lambda 関数を呼び出すことを許可するリソースベースポリシー
resource "aws_lambda_permission" "allow_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.discord_notifier.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.alerts.arn
}
