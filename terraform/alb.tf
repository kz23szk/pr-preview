resource "aws_alb" "main" {
  name            = var.project
  internal        = false
  security_groups = [aws_security_group.alb.id]
  subnets         = aws_subnet.public[*].id

  tags = { Name = var.project }
}

# mirage-ecs へのターゲットグループ（全サブドメインのトラフィックを受ける）
resource "aws_alb_target_group" "mirage_ecs" {
  name        = "${var.project}-mirage"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    path = "/api/list"
    # 未認証リクエストは 401 を返す場合があるため両方を許容
    matcher             = "200,401"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# HTTP → HTTPS リダイレクト
resource "aws_alb_listener" "http" {
  load_balancer_arn = aws_alb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

# HTTPS リスナー: 全サブドメインを mirage-ecs にフォワード
resource "aws_alb_listener" "https" {
  load_balancer_arn = aws_alb.main.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = aws_acm_certificate_validation.wildcard.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_alb_target_group.mirage_ecs.arn
  }
}

# ── Internal ALB (API 用) ────────────────────────────────────────────────────

resource "aws_alb" "internal" {
  name            = "${var.project}-internal"
  internal        = true
  security_groups = [aws_security_group.alb_internal.id]
  subnets         = aws_subnet.public[*].id

  tags = { Name = "${var.project}-internal" }
}

# HTTP リスナー: デフォルトは 404 固定（GHA がPRごとにホストルールを追加）
resource "aws_alb_listener" "internal_http" {
  load_balancer_arn = aws_alb.internal.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "Not Found"
      status_code  = "404"
    }
  }
}
