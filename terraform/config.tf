terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # S3 バックエンドを使う場合はコメントを外して設定する
  # backend "s3" {
  #   bucket = "YOUR_BUCKET"
  #   key    = "pr-preview/terraform.tfstate"
  #   region = "ap-northeast-1"
  # }
}

provider "aws" {
  region = var.aws_region
}
