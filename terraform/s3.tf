data "aws_caller_identity" "current" {}

# mirage-ecs の設定ファイル (config.yaml) を格納するバケット
resource "aws_s3_bucket" "mirage_ecs" {
  # バケット名はグローバルで一意にするためアカウント ID を付与
  bucket = "${var.project}-mirage-ecs-config-${data.aws_caller_identity.current.account_id}"

  tags = { Name = "${var.project}-mirage-ecs-config" }
}

resource "aws_s3_bucket_public_access_block" "mirage_ecs" {
  bucket = aws_s3_bucket.mirage_ecs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# テンプレートを展開した config.yaml を S3 にアップロード
resource "aws_s3_object" "mirage_config" {
  bucket = aws_s3_bucket.mirage_ecs.bucket
  key    = "config.yaml"

  content = templatefile("${path.module}/mirage-ecs-config.yaml.tpl", {
    domain           = var.domain
    subdomain_prefix = var.subdomain_prefix
    region           = var.aws_region
    cluster          = aws_ecs_cluster.main.name
    subnets          = aws_subnet.public[*].id
    security_group   = aws_security_group.preview_task.id
  })

  content_type = "text/yaml"
}
