data "aws_route53_zone" "main" {
  name = var.domain
}

# *.dev.kz23szk.click → 外部 ALB (alias)
resource "aws_route53_record" "wildcard" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "*.${var.subdomain_prefix}.${var.domain}"
  type    = "A"

  alias {
    name                   = aws_alb.main.dns_name
    zone_id                = aws_alb.main.zone_id
    evaluate_target_health = true
  }
}

# *.internal.dev.kz23szk.click → 内部 ALB (alias)
resource "aws_route53_record" "wildcard_internal" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "*.internal.${var.subdomain_prefix}.${var.domain}"
  type    = "A"

  alias {
    name                   = aws_alb.internal.dns_name
    zone_id                = aws_alb.internal.zone_id
    evaluate_target_health = true
  }
}
