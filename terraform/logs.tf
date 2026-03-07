resource "aws_cloudwatch_log_group" "mirage_ecs" {
  name              = "/ecs/mirage-ecs"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "preview_web" {
  name              = "/ecs/${var.project}-web"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "preview_api" {
  name              = "/ecs/${var.project}-api"
  retention_in_days = 7
}
