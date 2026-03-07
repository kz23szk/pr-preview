# ── ECS Cluster ───────────────────────────────────────────────────────────────

resource "aws_ecs_cluster" "main" {
  name = var.project

  setting {
    name  = "containerInsights"
    value = "disabled"
  }
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name       = aws_ecs_cluster.main.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

# ── SSM Parameter: mirage-ecs 認証情報 ───────────────────────────────────────

resource "aws_ssm_parameter" "mirage_token" {
  name  = "/${var.project}/mirage-token"
  type  = "SecureString"
  value = var.mirage_token
}

resource "aws_ssm_parameter" "mirage_password" {
  name  = "/${var.project}/mirage-password"
  type  = "SecureString"
  value = var.mirage_password
}

resource "aws_ssm_parameter" "mirage_cookie_secret" {
  name  = "/${var.project}/mirage-cookie-secret"
  type  = "SecureString"
  value = var.mirage_cookie_secret
}

# ── Task Definition: mirage-ecs ───────────────────────────────────────────────

resource "aws_ecs_task_definition" "mirage_ecs" {
  family                   = "mirage-ecs"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  task_role_arn            = aws_iam_role.mirage_ecs_task.arn
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn

  container_definitions = jsonencode([{
    name  = "mirage-ecs"
    image = var.mirage_ecs_image

    portMappings = [{
      containerPort = 80
      protocol      = "tcp"
    }]

    environment = [
      {
        name  = "MIRAGE_CONF"
        value = "s3://${aws_s3_bucket.mirage_ecs.bucket}/config.yaml"
      },
    ]

    secrets = [
      {
        name      = "MIRAGE_TOKEN"
        valueFrom = aws_ssm_parameter.mirage_token.name
      },
      {
        name      = "MIRAGE_PASSWORD"
        valueFrom = aws_ssm_parameter.mirage_password.name
      },
      {
        name      = "MIRAGE_COOKIE_SECRET"
        valueFrom = aws_ssm_parameter.mirage_cookie_secret.name
      },
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.mirage_ecs.name
        "awslogs-region"        = var.aws_region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
}

# ── ECS Service: mirage-ecs ───────────────────────────────────────────────────

resource "aws_ecs_service" "mirage_ecs" {
  name            = "mirage-ecs"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.mirage_ecs.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = aws_subnet.public[*].id
    security_groups  = [aws_security_group.mirage_ecs.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_alb_target_group.mirage_ecs.arn
    container_name   = "mirage-ecs"
    container_port   = 80
  }

  # タスク定義更新時にサービスを強制再デプロイ
  force_new_deployment = true

  depends_on = [aws_alb_listener.https]
}

# ── Task Definition: preview web (ベーステンプレート) ─────────────────────────
# GitHub Actions が PR ごとにこのタスク定義の新リビジョンを登録する

resource "aws_ecs_task_definition" "preview_web" {
  family                   = "${var.project}-web"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  task_role_arn            = aws_iam_role.preview_task.arn
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn

  container_definitions = jsonencode([
    {
      name  = "web"
      image = "${aws_ecr_repository.web.repository_url}:latest"

      portMappings = [{
        containerPort = 80
        protocol      = "tcp"
      }]

      environment = [
        {
          name  = "API_HOST"
          value = "localhost"
        },
        {
          name  = "API_PORT"
          value = "8080"
        },
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.preview_web.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    },
  ])
}

# ── Task Definition: preview API (ベーステンプレート) ──────────────────────────
# GitHub Actions が PR ごとにこのタスク定義の新リビジョンを登録する

resource "aws_ecs_task_definition" "preview_api" {
  family                   = "${var.project}-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  task_role_arn            = aws_iam_role.preview_task.arn
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn

  container_definitions = jsonencode([
    {
      name  = "api"
      image = "${aws_ecr_repository.api.repository_url}:latest"

      portMappings = [{
        containerPort = 8080
        protocol      = "tcp"
      }]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.preview_api.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    },
  ])
}
