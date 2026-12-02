terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
provider "aws" {
  region     = var.region
  access_key = "test"
  secret_key = "test"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    s3  = "http://localhost:4566"
    sts = "http://localhost:4566"
    iam = "http://localhost:4566"
  }
}

#Prueba de conexión: Preguntamos "Quien soy?"
data "aws_caller_identity" "yo" {}

output "cuenta" {
  value = data.aws_caller_identity.yo.account_id
}

resource "aws_s3_bucket" "lab" {
  bucket        = var.nombre_bucket
  force_destroy = true
  tags          = var.etiquetas
}

resource "aws_s3_object" "secreto" {
  bucket  = aws_s3_bucket.lab.id
  key     = "secreto.txt"
  content = var.contenido-secreto
}

resource "aws_s3_object" "secreto-no-default" {
  bucket  = aws_s3_bucket.lab.id
  key     = "secreto_no_default.txt"
  content = var.contenido_secreto_no_default
}

resource "aws_iam_user" "con_permiso" {
  name = var.usuarios[0]
}

resource "aws_iam_user" "sin_permiso" {
  name = var.usuarios[1]
}

resource "aws_iam_access_key" "con_permiso" {
  user = aws_iam_user.con_permiso.name
}

resource "aws_iam_access_key" "sin_permiso" {
  user = aws_iam_user.sin_permiso.name
}

resource "aws_s3_bucket_policy" "politica_lectura" {
  bucket = aws_s3_bucket.lab.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PermitirLectura"
        Effect    = "Allow"
        Principal = { AWS = aws_iam_user.con_permiso.arn }
        Action    = ["s3:GetObject"]
        Resource  = "${aws_s3_bucket.lab.arn}/*"
      }
    ]
  })
}