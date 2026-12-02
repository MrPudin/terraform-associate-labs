output "con_permiso_access_key" {
  value = aws_iam_access_key.con_permiso.id
}

output "con_permiso_secret_key" {
  value     = aws_iam_access_key.con_permiso.secret
  sensitive = true
}

output "sin_permiso_access_key" {
  value = aws_iam_access_key.sin_permiso.id
}

output "sin_permiso_secret_key" {
  value     = aws_iam_access_key.sin_permiso.secret
  sensitive = true
}

output "mensaje_secreto" {
  value = var.contenido_secreto_no_default
  sensitive = true
}