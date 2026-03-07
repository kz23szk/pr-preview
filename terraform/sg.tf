# ALB: インターネットからの HTTP/HTTPS を受ける
resource "aws_security_group" "alb" {
  name   = "${var.project}-alb"
  vpc_id = aws_vpc.main.id

  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-alb" }
}

# mirage-ecs: ALB からのトラフィックを受ける
resource "aws_security_group" "mirage_ecs" {
  name   = "${var.project}-mirage-ecs"
  vpc_id = aws_vpc.main.id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-mirage-ecs" }
}

# プレビュー web タスク: mirage-ecs からプロキシされたトラフィックを受ける
resource "aws_security_group" "preview_task" {
  name   = "${var.project}-preview-task"
  vpc_id = aws_vpc.main.id

  ingress {
    description     = "HTTP from mirage-ecs"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.mirage_ecs.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-preview-task" }
}

# 内部 ALB: web タスクからの API リクエストを受ける
resource "aws_security_group" "alb_internal" {
  name   = "${var.project}-alb-internal"
  vpc_id = aws_vpc.main.id

  ingress {
    description     = "HTTP from web tasks"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.preview_task.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-alb-internal" }
}

# プレビュー API タスク: 内部 ALB からのトラフィックを受ける
resource "aws_security_group" "preview_api_task" {
  name   = "${var.project}-preview-api-task"
  vpc_id = aws_vpc.main.id

  ingress {
    description     = "HTTP from internal ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_internal.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-preview-api-task" }
}
