# Lab 00: Fundamentos (S3 + IAM)

## Objetivo
Crear mi primer bucket y probarlo para dos cosas:
- **Utilidad 1:** guardar un archivo dentro del bucket
- **Utilidad 2:** proteger ese archivo para que solo un usuario concreto pueda leerlo
  - Creo dos usuarios, los dos con credenciales **válidas**.
  - Solo a uno le doy **permiso** de lectura (con una bucket policy).
  - Pruebo a leer el archivo con cada uno para ver cómo responde AWS.

Todo en local con **LocalStack** (emula AWS en Docker)

## Qué crea (7 recursos)
| Recurso | Nombre en el código | Para qué sirve |
|---|---|---|
| `aws_s3_bucket` | `lab` | El bucket (el "contenedor" de archivos) |
| `aws_s3_object` | `secreto` | El archivo `secreto.txt` dentro del bucket |
| `aws_iam_user` | `con_permiso` | Usuario que SÍ podrá leer el archivo |
| `aws_iam_user` | `sin_permiso` | Usuario que NO podrá leer el archivo |
| `aws_iam_access_key` | `con_permiso` | Credenciales del usuario con permiso |
| `aws_iam_access_key` | `sin_permiso` | Credenciales del usuario sin permiso |
| `aws_s3_bucket_policy` | `politica_lectura` | La regla que dice: "solo `con_permiso` puede leer" |

Además:
- Un `data "aws_caller_identity"` → pregunta "¿con qué cuenta estoy conectado?"
- Outputs (en `outputs.tf`) → muestran las claves de los usuarios para poder probar

## Conceptos aprendidos

### Bloques de Terraform
- `provider`: plugin que conecta Terraform con un servicio (en este caso AWS → LocalStack).
- `resource`: algo que Terraform **crea**, modifica o destruye.
- `data` (data source): solo **lee** información que ya existe, no crea nada.
- `output`: muestra un valor al final del `apply` (como el `return` de una función).
- `terraform { required_providers }`: fija qué provider y qué versión se usa.
  - `version = "~> 6.0"` → cualquier 6.x

### Referencias y dependencias
- Para usar un dato de otro recurso: **`TIPO.NOMBRE.atributo`** → `aws_s3_bucket.lab.id`
  - Es como un **puntero**: apunta al recurso en vez de copiar el valor a mano
  - Lo que tiene que ser único es `TIPO.NOMBRE`, no solo el nombre
- **Dependencia implícita**: al usar una referencia, Terraform sabe qué va primero
  - Crea en orden (bucket → archivo) y destruye al revés (archivo → bucket)
  - Lo que no depende entre sí lo hace **en paralelo**
- **Dependencia explícita**: `depends_on = [...]`, solo si la relación no se ve en el código
- **Interpolación**: meter una referencia dentro de un texto → `"${aws_s3_bucket.lab.arn}/*"`
- **`jsonencode()`**: convierte código de Terraform en JSON (para escribir policies)

### Cómo decide Terraform qué hacer
- Terraform es **declarativo**: describo cómo quiero que quede, y él calcula qué hacer
- Compara 3 cosas: mi código (`.tf`) ↔ el state (`.tfstate`) ↔ la infraestructura real
- Solo aplica **la diferencia**. Si no cambio nada, no hace nada → **idempotencia**
- Símbolos del plan:
  - `+` crear · `~` modificar · `-` destruir · `-/+` reemplazar (`# forces replacement`)
- **`(known after apply)`**: valores que no existen hasta que se crea el recurso (ej. un `id`)
- **Drift**: cuando la infraestructura real no coincide con el state (ej. alguien borra algo a mano) (esto es peligroso ⚠️)

### State
- `terraform.tfstate` = la "memoria" de Terraform: qué recursos creó y cómo están
- ⚠️ Guarda los secretos **en texto plano** → nunca subirlo a Git
- En empresas se guarda en un **backend remoto** (S3, HCP Terraform) con **bloqueo** (locking)

### AWS: IAM y S3
- **Autenticación (AuthN)** = ¿quién eres? → las **credenciales** (access key + secret key)
- **Autorización (AuthZ)** = ¿qué puedes hacer? → las **policies**
  - En mi lab, los dos usuarios pasan la autenticación; solo uno pasa la autorización
- **Implicit deny**: en AWS, todo lo que no está permitido está **denegado por defecto**
- **ARN**: el "DNI" único de un recurso en AWS → `arn:aws:iam::000000000000:user/usuario-con-permiso`
  - En `Principal` de una policy hay que usar el **ARN** (`.arn`), no el nombre (`.name`)
- **Bucket policy**: documento JSON pegado al bucket. Campos: `Effect`, `Principal`, `Action`, `Resource`
- **ARN del bucket vs de los objetos**:
  - `arn:aws:s3:::bucket` → el bucket (el "edificio") → acciones como `s3:ListBucket`
  - `arn:aws:s3:::bucket/*` → los archivos (los "pisos") → acciones como `s3:GetObject`
- **S3 no tiene carpetas de verdad**: `fotos/playa.jpg` es un solo objeto con ese nombre (prefijo)
- **`sensitive = true`**: oculta el valor en pantalla, pero sigue estando en el state.

## Comandos importantes

### Terraform
| Comando | Qué hace |
|---|---|
| `terraform init` | Prepara la carpeta y descarga el provider |
| `terraform init -upgrade` | Actualiza el provider a la versión que pide el código |
| `terraform fmt` | Ordena y alinea el código (si imprime un archivo, es que lo cambió) |
| `terraform validate` | Comprueba que la sintaxis es correcta |
| `terraform plan` | Muestra qué va a hacer, sin hacerlo |
| `terraform plan -out=plan.tfplan` | Guarda el plan en un archivo |
| `terraform apply plan.tfplan` | Aplica exactamente ese plan|
| `terraform apply` | Crea/modifica la infraestructura |
| `terraform destroy` | Borra todo lo que gestiona Terraform |
| `terraform output` | Muestra los outputs (los sensibles salen como `<sensitive>`) |
| `terraform output -raw NOMBRE` | Muestra un output concreto, sin comillas (aunque sea sensible) |
| `terraform state list` | Lista los recursos que hay en el state |
| `terraform graph` | Muestra el grafo de dependencias |

### AWS CLI contra LocalStack
```bash
# Leer el archivo (el "-" final = mostrarlo en pantalla)
awslocal s3 cp s3://bucket-de-prueba/secreto.txt -

# Ver la policy del bucket bien formateada
awslocal s3api get-bucket-policy --bucket bucket-de-prueba --query Policy --output text | python3 -m json.tool

# Listar usuarios IAM
awslocal iam list-users --query 'Users[].UserName'
```

### Actuar como otro usuario
```bash
export AWS_ACCESS_KEY_ID=$(terraform output -raw con_permiso_access_key)
export AWS_SECRET_ACCESS_KEY=$(terraform output -raw con_permiso_secret_key)
export AWS_DEFAULT_REGION=us-east-1

aws --endpoint-url http://localhost:4566 sts get-caller-identity   # ¿quién soy?
aws --endpoint-url http://localhost:4566 s3 cp s3://bucket-de-prueba/secreto.txt -

unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_DEFAULT_REGION   # volver a ser "yo"
```
- Uso `aws --endpoint-url` y no `awslocal`, porque `awslocal` pone sus propias credenciales.

### LocalStack
```bash
localstack stop
localstack start -d -e ENFORCE_IAM=1     # arrancar aplicando permisos IAM (requiere licencia)
docker logs localstack-main 2>&1 | grep -i "iam-enforcement"   # ¿se aplican los permisos?
```

## Errores que tuve y cómo los resolví
| Error | Causa | Solución |
|---|---|---|
| `InvalidClientTokenId` (403) en STS | Faltaba `sts` en `endpoints` → la llamada se iba a AWS real con claves falsas | Añadir `sts = "http://localhost:4566"` |
| `BucketNotEmpty` (409) al destruir | El bucket tenía un archivo que subí a mano (Terraform no lo conocía) | Vaciar el bucket o usar `force_destroy = true` |
| Endpoints con `https://` | LocalStack en local va por `http` | Cambiar a `http://localhost:4566` |
| `string required` en `bucket` | Puse `aws_s3_bucket.lab` (el recurso entero) | Añadir el atributo: `aws_s3_bucket.lab.id` |
| Versión del provider no coincide | El código pedía 6.17.0 y el lock file tenía 6.73.0 | Usar `version = "~> 6.0"` o `terraform init -upgrade` |
| `Self-referential block` | La access key se apuntaba a sí misma (`aws_iam_access_key...`) | Apuntar al usuario: `aws_iam_user.con_permiso.name` → **leer primero el TIPO** |
| `Principal` con `.name` | La policy necesita el ARN, no el nombre | Usar `aws_iam_user.con_permiso.arn` |
| `--query` devolvía `[]` | Errata: `UserNane` en vez de `UserName` (JMESPath no da error) | Escribir bien el campo |
| `Partial credentials found` | Errata: `AWS_SECRET_KEY_ID` en vez de `AWS_SECRET_ACCESS_KEY` | Usar el nombre exacto de la variable |
| `NoRegion` en STS | STS es regional y no había región configurada (S3 sí funcionaba porque usa `us-east-1` por defecto) | `export AWS_DEFAULT_REGION=us-east-1` |
| El usuario sin permiso SÍ podía leer | Mi licencia de LocalStack no incluye `iam-enforcement` | Pendiente: probar con el plan Student |

## Pendiente
- [ ] Ver el `AccessDenied` con el plan Student de LocalStack (beneficios de GitHub Student disponibles a partir del ~21/11/2026)
  1. Activar el plan en https://www.localstack.cloud/localstack-for-students
  2. `localstack start -d -e ENFORCE_IAM=1`
  3. Comprobar los logs (no debe salir "not part of the active license agreement")
  4. `terraform apply` y repetir la prueba con los dos usuarios
  5. `terraform destroy`
