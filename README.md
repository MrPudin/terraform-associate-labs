# Terraform Associate (004) – Labs

Laboratorios prácticos para preparar la certificación **HashiCorp Certified: Terraform Associate (004)**

Todo se ejecuta **en local** con [LocalStack](https://www.localstack.cloud/), que emula AWS en Docker, así que no hay costes de nube

## Labs

| Lab| Tema | Conceptos |
|--------------------------------------|-----------------------|-----------------------------------------------------------------------------------------------------------------------------------|
| [lab-00](lab-00-fundamentos-s3-iam/) | Fundamentos: S3 + IAM | Providers, `resource` vs `data`, referencias y dependencias, outputs, `sensitive`, bucket policies, permisos IAM (`AccessDenied`) |
| [lab-01](lab-01-variables/) | Variables | `variable`, `.tfvars`, precedencia, validaciones, `map`, `list`, `sensitive` y secretos en el state |

Cada lab tiene su propio `README.md` con lo que aprendí, los comandos usados y los errores que tuve y cómo los resolví.

## Entorno

- Terraform 1.x + provider `hashicorp/aws` ~> 6.0
- LocalStack (con IAM enforcement activado: `ENFORCE_IAM=1`)
- WSL2 (Ubuntu) + Docker Desktop

## Cómo ejecutar un lab

```bash
localstack start -d -e ENFORCE_IAM=1
cd lab-XX-...
terraform init
terraform plan
terraform apply
terraform destroy
```