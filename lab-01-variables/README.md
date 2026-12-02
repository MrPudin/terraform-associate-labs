# Lab 01: Variables

## Objetivo
A partir del código del lab-00, sustituir los valores escritos a mano (*hardcodeados*) por **variables**, para que el mismo código sirva con distintos valores sin tener que editarlo.

## 1. Qué es una variable

Una **variable de entrada** (*input variable*) es un **parámetro** que recibe el código de Terraform. Sirve para no hardcodear valores y poder reutilizarlos en varios sitios.

>Importante recalcar: **No es un recurso.** Un `resource` es algo que se crea en la nube (bucket, usuario...). Una variable solo es un dato de entrada.

Se parece más a **los parámetros de una función** que a las variables de un lenguaje de programación:
- El valor **viene de fuera** (`default`, `.tfvars`, `-var`...)
- **No se puede reasignar** dentro del código (no existe `var.region = "otra"`)
- Para valores calculados *dentro* del código existen los **`locals`** (lab-02)

### Cómo se declara (en `variables.tf`, por convención)
```hcl
variable "nombre_bucket" {
  type        = string                                   # qué tipo de dato acepta
  description = "Name of the S3 bucket (must be unique)" # para qué sirve (Terraform la muestra al pedir el valor)
  default     = "bucket-lab-01"                          # opcional: valor si no se da otro
  sensitive   = false                                    # opcional: true = ocultar el valor en pantalla

  validation {                                           # opcional: rechazar valores incorrectos
    condition     = length(var.nombre_bucket) >= 3 && length(var.nombre_bucket) <= 63
    error_message = "Bucket name must have between 3 and 63 characters"
  }
}
```

### Cómo se usa
Con el prefijo **`var.`**:
```hcl
resource "aws_s3_bucket" "lab" {
  bucket = var.nombre_bucket
}
```

| Prefijo | Qué es |
|---------------|-------------------------------|
| `var.` | Variable de entrada |
| `data.` | Data source (lee información) |
| `TIPO.NOMBRE` | Recurso (sin prefijo) |

## 2. Variables sin `default` (obligatorias)

Si una variable **no tiene `default`** y no recibe valor por otra vía, Terraform **lo pregunta** al ejecutar:
```
var.contenido_secreto_no_default
  The secret message in another variable without default message   ← la description
  Enter a value:
```

- **Lo pregunta en cada ejecución** (`plan`, `apply`...). Terraform **no recuerda** los valores de las variables
  - El state guarda el **resultado** (atributos de los recursos, ej. el `content` del archivo)
  - El state **no** guarda los **valores de entrada** (las variables)
  - Por eso existe `terraform.tfvars` (sección 3)
-  **Lo que tecleas se toma literalmente**: si escribes `\n`, se guardan los caracteres `\` y `n`, **no** un salto de línea
  - En un `.tf` o `.tfvars` (entre comillas), `\n` **sí** es un salto de línea

### `plan` y `apply` con valores distintos
`terraform apply` **no usa** el `plan` que hiciste antes: calcula **su propio plan** con los valores que le des en ese momento.
```
terraform plan    → escribes "Hola"   → revisas "Hola"
terraform apply   → escribes "Adiós"  → se aplica "Adiós"
```
**Solución:** guardar el plan. El archivo incluye los valores de las variables, así que se aplica exactamente lo revisado (y no vuelve a preguntar):
```bash
terraform plan -out=plan.tfplan
terraform apply plan.tfplan
```

## 3. `terraform.tfvars`

Archivo donde se dan **valores a las variables** para no tener que escribirlos en cada ejecución. Funciona como un "autorellenador": si una variable ya tiene `default`, el valor del `.tfvars` **lo sustituye** (tiene más prioridad, ver sección 4).

### Sintaxis
Solo `nombre = valor` (sin `variable`, sin `var.`, sin llaves):
```hcl
nombre_bucket                = "bucket-lab-01-tfvars"       # string
usuarios                     = ["usuario-a", "usuario-b"]   # list
etiquetas                    = { Proyecto = "lab-01", Entorno = "dev" }   # map
contenido_secreto_no_default = "Naranja 🍎🍎 \n"
```

### ¿Qué archivos carga Terraform solo?
Con los `.tf` lee **todos**; con los `.tfvars` **solo nombres concretos**:

| Archivo | ¿Se carga automáticamente? |
|---|---|
| `terraform.tfvars` | ✔️ Sí |
| `terraform.tfvars.json` | ️✔️ Sí |
| `*.auto.tfvars` (ej. `comun.auto.tfvars`) | ✔️ Sí |
| Cualquier otro (`prod.tfvars`, `dev.tfvars`...) | ❌ No → `-var-file=prod.tfvars` |

Uso típico: **un archivo por entorno** con el mismo código:
```bash
terraform apply -var-file=dev.tfvars
terraform apply -var-file=prod.tfvars
```

> El `.tfvars` puede contener secretos → **no subirlo a Git** (ver sección de `sensitive`)

> Separar valores por entorno (`dev.tfvars` / `prod.tfvars`) **no basta**: cada entorno necesita además su **propio state** (workspaces o backends separados), o podrías tocar prod desde dev

## 4. Precedencia: ¿quién gana? (posible pregunta de examen)

Si una variable recibe valor desde varios sitios, gana el de **mayor prioridad**:

```
-var / -var-file  >  *.auto.tfvars  >  terraform.tfvars  >  TF_VAR_...  >  default
   (más fuerte)                                                            (más débil)
```

Regla para recordarlo: **cuanto más "a propósito" das el valor, más gana**. Lo que escribes en el propio comando es lo más intencionado.

### Lo que comprobé en el lab
| Prueba | Resultado | Por qué |
|-------------------------------------------------------------------------------|-------------------------------|--------------------------------------------------------------|
| `nombre_bucket` con `default` + valor en `.tfvars` | Bucket `bucket-lab-01-tfvars` | `.tfvars` > `default` |
| `export TF_VAR_contenido_secreto_no_default="Desde ENV"` + valor en `.tfvars` | `No changes` |  `.tfvars` > `TF_VAR_` (¡la variable de entorno **pierde**!) |
| `-var='contenido_secreto_no_default=Desde CLI'` | `~ update` → `Desde CLI` | `-var` gana a todos |

### Variables de entorno `TF_VAR_`
```bash
export TF_VAR_nombre_variable="valor"
unset TF_VAR_nombre_variable          # quitarla al terminar
```
- Útiles para **secretos** o **pipelines de CI/CD** (sin dejar valores en archivos).
- **Bash no admite guiones** en nombres de variables de entorno:
  ```
  export TF_VAR_contenido-secreto=...  → not a valid identifier
  ```
  → Motivo práctico para usar siempre **`snake_case`** (`contenido_secreto`) en Terraform.

## 5. Cómo reacciona el plan a los cambios

### Refactorizar → `No changes`
Cambié `content = "Piña 🥑🥑🥑 \n"` por `content = var.contenido_secreto` (con el mismo valor) → **`No changes`**.
- Terraform es **declarativo**: compara el **resultado final**, no cómo está escrito el código
- **Refactorizar** = cambiar el *cómo* sin cambiar el *qué*. Si el plan dice `No changes`, no he roto nada

### Símbolos del plan
| Símbolo | Significado | Ejemplo en el lab |
|---------|-------------------------------|---------------------------------------------------|
| `+` | Crear | Recurso nuevo |
| `~` | Modificar (*update in-place*) | Cambiar el `content` de un archivo, añadir `tags` |
| `-` | Destruir | Quitar un recurso del código |
| `-/+` | Reemplazar (destruir y crear) | Cambiar el **nombre del bucket** |

El aviso **`# forces replacement`** indica **qué atributo** obliga a recrear el recurso.

### Cambiar el nombre del bucket → reemplazo en cascada
`nombre_bucket = "bucket-lab-01-tfvars"` → **`Plan: 4 to add, 0 to change, 4 to destroy`**

- **El bucket** se reemplaza porque AWS **no permite renombrar** buckets
- **La policy y los 2 archivos** también, porque **dependen** del bucket (`bucket = aws_s3_bucket.lab.id`): su `bucket` cambia y eso **fuerza su reemplazo** (un archivo no se puede "mover" a otro bucket). → **Efecto dominó** por dependencias
- **Usuarios y claves no se tocan**: no dependen del bucket

Orden: destruir dependientes → destruir bucket → crear bucket → crear dependientes (lo independiente, en paralelo).

### Por qué es peligroso en producción
1. **Pérdida de datos**: el bucket se destruye con todo su contenido (`force_destroy = true`); el nuevo se crea **vacío**
2. **Caída del servicio (*downtime*)**: entre destruir y crear, no existe ningún bucket
3. **Dependencias externas rotas**: las aplicaciones que usaban el nombre viejo ya no lo encuentran

**Protecciones:**
- **Leer siempre el plan** buscando `-/+` y `forces replacement`
- **No usar `force_destroy = true` en producción** (sin él, AWS da `BucketNotEmpty` y protege los datos)
- `lifecycle { prevent_destroy = true }` → Terraform da error si un plan intenta destruirlo
- `lifecycle { create_before_destroy = true }` → crea el nuevo **antes** de borrar el viejo

## 6. Un recurso real = un solo dueño

### El error
Creé dos `aws_s3_object` con el **mismo bucket y la misma `key`** (`secreto.txt`):
```hcl
resource "aws_s3_object" "secreto"            { key = "secreto.txt" ... }
resource "aws_s3_object" "secreto-no-default" { key = "secreto.txt" ... } # ❌
```
Para Terraform son 2 recursos; en S3 son **el mismo archivo** → uno machaca al otro en un **ciclo infinito**:
```
apply 1 → escribe "Naranja" (machaca "Piña")
apply 2 → vuelve a escribir "Piña" (machaca "Naranja")
apply 3 → vuelve a escribir "Naranja"...   → el plan nunca dice "No changes"
```
 **Terraform no avisa**: no sabe que acaban siendo el mismo objeto. Hay que detectarlo uno mismo.

**Regla:** cada cosa real debe estar gestionada por **un solo recurso** (y por **un solo state**: misma idea que no copiar el state entre labs).

### ¿Por qué no "escribir debajo"?
Los objetos de S3 son **inmutables**: no se editan por partes ni se les añade texto. Cada escritura **reemplaza el objeto entero**.

### Soluciones
- **Dos archivos** (lo que hice): `key` distintas → cada uno con su dueño.
  ```hcl
  key = "secreto.txt"              # dueño: aws_s3_object.secreto
  key = "secreto_no_default.txt"   # dueño: aws_s3_object.secreto-no-default
  ```
- **Un solo archivo con los dos textos**: un único recurso que los combine.
  ```hcl
  content = "${var.texto_1}\n${var.texto_2}"
  ```

## 7. Validaciones

**Validación de entrada** (*input validation*): comprobar los valores **antes** de usarlos y rechazar los incorrectos con un mensaje claro → **fail fast** (fallar pronto, antes de tocar AWS). En el examen: objetivo **4g "custom conditions"**.

```hcl
validation {
  condition     = ...   # expresión que debe dar true
  error_message = "..." # mensaje si da false
}
```

### Mis dos validaciones
```hcl
# Nombre del bucket: S3 exige entre 3 y 63 caracteres
validation {
  condition     = length(var.nombre_bucket) >= 3 && length(var.nombre_bucket) <= 63
  error_message = "Bucket name must have between 3 and 63 characters"
}

# Región: solo las permitidas
validation {
  condition     = contains(["us-east-1", "eu-west-1"], var.region)
  error_message = "Region must be us-east-1 or eu-west-1"
}
```
| Función / operador | Qué hace |
|--------------------------|-------------------------------------|
| `length(texto)` | Número de caracteres |
| `contains(lista, valor)` | `true` si el valor está en la lista |

Probarlas:
```bash
terraform plan -var='nombre_bucket=ab'       # Error: Invalid value for variable
terraform plan -var='region=ap-south-1'      # Error: Invalid value for variable
```

### Solo frena lo que depende de la variable
| Prueba | ¿Hubo `Refreshing state...`? | Por qué |
|---------------------|------------------------------|---------------------------------------------------------------------|
| `nombre_bucket=ab` | ✔️ Sí (usuarios y claves) | Solo el bucket usa la variable; lo independiente siguió en paralelo |
| `region=ap-south-1` | ❌ No, falló al instante | La usa el **provider**, y **todo** depende del provider |

→ La validación se evalúa **dentro del grafo de dependencias**

> Más herramientas de este tipo (para más adelante): `precondition` / `postcondition` en recursos y bloques `check`.

## 8. Tipo `map` → etiquetas (tags)

Un **`map`** guarda varias parejas **`clave = valor`**, como un diccionario. Un `string` solo guarda un valor.
```hcl
variable "etiquetas" {
  type        = map(string)   # map cuyos valores son strings (todos del mismo tipo)
  description = "Tags to apply to resources"
  default = {
    Proyecto = "lab-01"
    Entorno  = "dev"
    Author   = "Cristian"
  }
}

resource "aws_s3_bucket" "lab" {
  bucket = var.nombre_bucket
  tags   = var.etiquetas        # el argumento tags espera un map
}
```
Añadir o cambiar tags es **`~ update in-place`** (no recrea el bucket). Comprobarlo:
```bash
awslocal s3api get-bucket-tagging --bucket bucket-lab-01-tfvars
```
Si necesitara valores de **tipos distintos** en el mismo map → tipo **`object`**

### ¿Para qué sirven las etiquetas?
| Uso | Ejemplo |
|----------------------|-------------------------------------------------------|
| Organizar | "Todo lo del proyecto X" |
| Costes | Repartir la factura por etiqueta |
| Responsables | ¿De quién es esto? |
| Automatización | Apagar por la noche todo lo que tenga `Entorno = dev` |
| Seguridad (**ABAC**) | Permisos según etiquetas|

**Buena práctica: etiquetar todo lo que se pueda.**

### `tags` vs `tags_all` y `default_tags`
- `tags` → las etiquetas puestas **en ese recurso**
- `tags_all` → las del recurso **+** las de `default_tags` del provider (el resultado final)
```hcl
provider "aws" {
  default_tags {
    tags = var.etiquetas   # se aplican a TODOS los recursos de este provider que admitan tags
  }
}
```
- No todos los recursos admiten tags (ej. `aws_iam_access_key`, `aws_s3_bucket_policy`)
- Si una clave está en `default_tags` y en el recurso → **gana la del recurso** (lo más concreto gana)
- Cada bloque `provider` tiene sus propias `default_tags`

## 9. Tipo `list` → usuarios

Una **`list`** es una colección **ordenada** de valores del mismo tipo (como un array de Java)
```hcl
variable "usuarios" {
  type        = list(string)
  description = "List of user names"
  default     = ["usuario-con-permiso", "usuario-sin-permiso"]
}

resource "aws_iam_user" "con_permiso" { name = var.usuarios[0] }
resource "aws_iam_user" "sin_permiso" { name = var.usuarios[1] }
```

### Experimento: cambiar el orden de la lista
`default = ["usuario-sin-permiso", "usuario-con-permiso"]` → `Plan: 2 to add, 2 to change, 2 to destroy`

| Recurso | Qué pasó | Por qué |
|---------------------------|-----------------|-----------------------------------------------------------------------------------------------------------------------|
| `aws_iam_user` (x2) | `~` renombrados | IAM permite renombrar usuarios |
| `aws_iam_access_key` (x2) | `-/+` recreadas | Una clave pertenece a un usuario para siempre (`user` → `# forces replacement`). Las claves viejas dejan de funcionar |
| `aws_s3_bucket_policy` | **No aparece** | El ARN incluye el nombre y cambiaría, pero Terraform aún no lo sabe |

Lecciones:
- La policy apunta al **recurso** `aws_iam_user.con_permiso` (vía su `.arn`), **no a un nombre concreto**. Tras el cambio, ese recurso se llama `usuario-sin-permiso` → al final, **quien tiene acceso es el usuario llamado `usuario-sin-permiso`**: el permiso acaba en el usuario equivocado
- **El plan no siempre lo predice todo**: algunos cambios solo aparecen en el `plan` siguiente al `apply`. Tras cambios importantes, repetir `plan` y comprobar `No changes`
- **Usar posiciones (`[0]`, `[1]`) es frágil**: el significado depende del orden. → En el **lab-02**: **`for_each`**, que identifica cada elemento por su **nombre**

## 10. `sensitive` y dónde acaban los secretos

### En variables
```hcl
variable "contenido_secreto_no_default" {
  type      = string
  sensitive = true
}
```
- En el **plan**: `~ content = (sensitive value)`. En los **outputs**: `<sensitive>`
- Contrapartida: al revisar el plan **ya no se ve qué cambia**, solo que algo cambia

### En outputs: Terraform obliga a marcarlo
Sacar un valor sensible por un output **sin** `sensitive = true` da **error**:
```
Error: Output refers to sensitive values
```
- La marca de sensible **se propaga**: todo lo calculado a partir de un valor sensible también lo es
- Terraform obliga a confirmarlo **a propósito** para que no se escape un secreto por accidente:
  ```hcl
  output "mensaje_secreto" {
    value     = var.contenido_secreto_no_default
    sensitive = true
  }
  ```
- Algunos atributos ya vienen marcados por el **provider** (ej. `aws_iam_access_key.X.secret`)
- `nonsensitive()` quita la marca → usar muy poco y con cuidado

### La trampa: `sensitive` NO cifra nada
```bash
grep -o '"content": "[^"]*"' terraform.tfstate
"content": "Naranjas 🍎🍎 \n"     ← en texto plano
```
`sensitive` **solo oculta en pantalla**. El valor real queda en **texto plano** en:
- `terraform.tfstate` (también las secret keys de los usuarios IAM)
- `terraform.tfvars` (si lo escribí ahí)

### Cómo se protegen los secretos: defensa en profundidad
| Capa | Cómo |
|-----------------------------|-------------------------------------------------------------------------------------------------------------------------------|
| Cifrado en reposo | State en **backend remoto** (S3 con **SSE-KMS**, HCP Terraform) |
| Cifrado en tránsito | **TLS/HTTPS** |
| Control de acceso | IAM con **mínimo privilegio** + **policy en la clave KMS** |
| Auditoría | **CloudTrail**: quién ha leído el state |
| No exponerlos | **No subir a Git** el state ni el `.tfvars` (`.gitignore`) |
| **Que no lleguen al state** | Valores ***ephemeral*** y argumentos ***write-only*** (examen 004, objetivo 4h), **Vault**, `TF_VAR_` desde un sistema seguro |

> Cifrar no basta: quien tenga permiso para leer el state lo verá descifrado (Terraform necesita leerlo en claro). **El secreto más seguro es el que no se guarda.**

### Ephemeral
Valores que Terraform **usa durante la ejecución y olvida**: nunca se escriben en el state ni en el plan (Terraform 1.10+).

| | ¿En pantalla? | ¿En el state? |
|--------------------|---------------|-------------------|
| Valor normal | ✔️ | ✔️ |
| `sensitive = true` | ❌ | ✔️ en texto plano |
| **ephemeral** | ❌ | ❌ |

- `variable "x" { ephemeral = true }` → variable que no se guarda
- `ephemeral "TIPO" "nombre" {}` → lee un secreto (ej. Secrets Manager) en el momento
- Argumentos **write-only** (`password_wo` + `password_wo_version`) → se envían a AWS pero no se guardan. Como Terraform no puede compararlos, se sube la versión a mano para forzar el cambio

## 11. Errores que tuve y cómo los resolví

| Error | Causa | Solución |
|------------------------------------------------------|------------------------------------------------------------------------------|---------------------------------------------------------------|
| `connection refused` en `localhost:4566` | El contenedor de **LocalStack no estaba encendido**| `localstack start -d` + `localstack wait` |
| Validación con `<= 64` | Error de lógica (Terraform no lo detecta) | El límite de S3 es **63** |
| No me preguntaba el valor de la variable | Le había puesto un **`default`** (y el mismo valor que antes → `No changes`) | Quitar el `default` para que sea obligatoria |
| `export: not a valid identifier` | **Guiones** en el nombre de la variable (`contenido-secreto`) | Usar **`snake_case`** (`contenido_secreto`) |
| Dos `aws_s3_object` con la misma `key` | Dos dueños para el mismo archivo → se machacan en bucle | `key` distintas (o un solo recurso que combine los textos) |
| `\n` aparecía escrito literalmente | Lo tecleé en la pregunta interactiva (se toma literal) | Dar el valor en `.tfvars` |
| `default = "bucket-de-prueba"` (igual que el lab-00) | No podía saber si se usaba la variable | Usar **valores nuevos y reconocibles** al probar |

### Rutina al empezar cada sesión
```bash
localstack status                       # ¿está encendido?
localstack start -d -e ENFORCE_IAM=1    # si no lo está (con permisos IAM, plan Student)
localstack wait
```
LocalStack **no tiene persistencia**: al apagarse se borra todo. Hacer **`terraform destroy`** antes de apagar, o el state quedará desincronizado (*drift*)

## Comandos nuevos de este lab
| Comando | Qué hace |
|--------------------------------------------------------|--------------------------------------------------------------|
| `terraform plan -var='nombre=valor'` | Dar valor a una variable desde el comando (máxima prioridad) |
| `terraform plan -var-file=prod.tfvars` | Cargar un `.tfvars` que no se carga solo |
| `export TF_VAR_nombre="valor"` / `unset TF_VAR_nombre` | Dar / quitar valor por variable de entorno |
| `terraform state list` | Ver qué recursos gestiona Terraform |
| `awslocal s3 ls` | Ver qué buckets existen de verdad |
| `awslocal s3api get-bucket-tagging --bucket X` | Ver las etiquetas de un bucket |
| `grep -o '"content": "[^"]*"' terraform.tfstate` | Comprobar que el state guarda secretos en texto plano |

## Siguiente: lab-02
- `for_each` (identificar elementos por nombre, no por posición)
- `count`, `locals`, más funciones (`join()`...)
- `lifecycle` (`prevent_destroy`, `create_before_destroy`) y el bloque `moved` (renombrar recursos sin recrearlos)
