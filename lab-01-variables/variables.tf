variable "region" {
  type        = string
  description = "AWS region where resources will be created"
  default     = "us-east-1"

  validation {
    condition     = contains(["us-east-1", "eu-west-1"], var.region)
    error_message = "Region must be us-east-1 or eu-west-1"
  }
}

variable "nombre_bucket" {
  type        = string
  description = "Name of the S3 bucket (must be globally unique)"
  default     = "bucket-lab-01"

  validation {
    condition     = length(var.nombre_bucket) >= 3 && length(var.nombre_bucket) <= 63
    error_message = "Bucket name must have between 3 and 63 characters"
  }
}

variable "contenido-secreto" {
  type        = string
  description = "The secret message in the variable"
  default     = "Piña 🥑🥑🥑 \n"
}

variable "contenido_secreto_no_default" {
  type        = string
  description = "The secret message in another variable without default message"
  sensitive = true
}

variable "etiquetas" {
  type        = map(string) # un map cuyos valores son strings
  description = "Tags to apply to resources"
  default = {
    Proyecto = "lab-01"
    Entorno  = "dev"
    Author   = "Cristian"
  }
}

variable "usuarios" {
  type        = list(string)
  description = "String type List of Users name"
  default     = ["usuario-con-permiso", "usuario-sin-permiso"]
}