resource "aws_s3_bucket" "reports" {
  count = var.enable_serverless ? 1 : 0

  bucket = "shopops-reports-${data.aws_caller_identity.current.account_id}"

  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "reports" {
  count = var.enable_serverless ? 1 : 0

  bucket = aws_s3_bucket.reports[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_sns_topic" "alerts" {
  count = var.enable_serverless ? 1 : 0

  name = "shopops-alerts"
}

data "archive_file" "lambda" {
  count = var.enable_serverless ? 1 : 0

  type        = "zip"
  source_file = "${path.module}/../serverless/lambda_function.py"
  output_path = "${path.module}/lambda.zip"
}

resource "aws_lambda_function" "remediation" {
  count = var.enable_serverless ? 1 : 0

  function_name = "shopops-remediation"

  role    = data.aws_iam_role.lab.arn
  runtime = "python3.12"
  handler = "lambda_function.lambda_handler"

  filename         = data.archive_file.lambda[0].output_path
  source_code_hash = data.archive_file.lambda[0].output_base64sha256

  timeout     = 30
  memory_size = 128

  environment {
    variables = {
      INCIDENT_TABLE = aws_dynamodb_table.incidents.name
      REPORT_BUCKET  = aws_s3_bucket.reports[0].bucket
    }
  }
}

resource "aws_lambda_permission" "sns" {
  count = var.enable_serverless ? 1 : 0

  statement_id  = "AllowSNSInvocation"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.remediation[0].function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.alerts[0].arn
}

resource "aws_sns_topic_subscription" "lambda" {
  count = var.enable_serverless ? 1 : 0

  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.remediation[0].arn

  depends_on = [
    aws_lambda_permission.sns
  ]
}

resource "aws_cloudwatch_log_group" "lambda" {
  count = var.enable_serverless ? 1 : 0

  name              = "/aws/lambda/shopops-remediation"
  retention_in_days = 1
}

resource "aws_cloudwatch_metric_alarm" "cpu" {
  count = var.enable_serverless ? 1 : 0

  alarm_name          = "ShopOps-High-CPU"
  alarm_description   = "EKS workers average CPU above 75 percent"
  comparison_operator = "GreaterThanThreshold"

  evaluation_periods = 1
  threshold          = 75
  period             = 300
  statistic          = "Average"

  namespace   = "AWS/EC2"
  metric_name = "CPUUtilization"

  dimensions = {
    AutoScalingGroupName = (
      aws_eks_node_group.workers.resources[0].autoscaling_groups[0].name
    )
  }

  alarm_actions = [
    aws_sns_topic.alerts[0].arn
  ]

  treat_missing_data = "notBreaching"
}