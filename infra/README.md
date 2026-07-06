# Infraestructura como código (Terraform)

`terraform/` crea, en un solo `apply`:

- **VPC** `10.0.0.0/16` con 2 zonas de disponibilidad.
- **2 subredes públicas** (una por AZ) con ruta a un Internet Gateway.
- **4 subredes privadas** (dos por AZ) con salida a Internet vía NAT Gateway,
  donde corren los nodos de EKS.
- **2 repositorios ECR** (`inventario-backend`, `inventario-frontend`) con
  escaneo de vulnerabilidades al hacer push y política de retención (10
  imágenes más recientes).
- **Clúster EKS** con logging habilitado y **node group administrado** (2-4
  nodos `t3.medium`) en subredes privadas.
- **Addons**: `vpc-cni`, `coredns`, `kube-proxy`, `eks-pod-identity-agent` y
  `amazon-cloudwatch-observability` (logs y métricas en CloudWatch Container
  Insights).

## Por qué los roles IAM son un dato de entrada

AWS Academy Learner Lab **no permite crear roles IAM nuevos**. El laboratorio
ya trae pre-creados un rol para el clúster EKS y otro para el node group,
con nombre aleatorio distinto en cada cuenta. Por eso `eks_cluster_role_name`
y `eks_node_role_name` son variables obligatorias: se copian manualmente
desde la consola, en **IAM → Roles**, antes de ejecutar Terraform.

## Opción 1 (recomendada): ejecutar en tu máquina

Requisitos: Terraform >= 1.5 instalado (`terraform version`).

```powershell
cd infra/terraform
.\run-terraform.ps1
```

El script pide de forma interactiva:
1. Las credenciales temporales de AWS Academy (Access Key, Secret Key,
   Session Token) — se usan solo como variables de entorno del proceso,
   nunca se escriben a disco.
2. Región, nombre del clúster y los dos nombres de rol IAM — se guardan en
   `terraform.tfvars` (en `.gitignore`, no se sube al repositorio).

Luego ejecuta `terraform init`, `terraform plan` (te lo muestra para
revisar) y, si confirmas escribiendo `si`, `terraform apply`. Tarda entre
10 y 15 minutos. Al finalizar imprime los outputs (URLs de ECR, nombre y
endpoint del clúster) que debes copiar a los **GitHub Secrets** del
repositorio para que el pipeline de CI/CD pueda usarlos.

Para eliminar todo al terminar de trabajar (evita agotar las horas del
laboratorio):

```powershell
.\destroy-terraform.ps1
```

El estado de Terraform (`terraform.tfstate`) queda en tu máquina, en
`infra/terraform/`, y es lo que permite que `plan`/`destroy` sepan qué existe.
**No se versiona en git** (ver `.gitignore`) porque puede contener datos
sensibles y porque cada estudiante gestiona su propia infraestructura.

## Opción 2: ejecutar como GitHub Action manual

`.github/workflows/infra.yml` (`workflow_dispatch`, con acción `plan` /
`apply` / `destroy`) permite disparar Terraform desde GitHub, usando los
secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`,
`AWS_REGION`, `EKS_CLUSTER_NAME`, `EKS_CLUSTER_ROLE_NAME` y
`EKS_NODE_ROLE_NAME`.

**Limitación importante:** ese workflow no persiste el `terraform.tfstate`
entre ejecuciones (no hay backend remoto configurado), por lo que solo es
confiable para un `apply` inicial desde cero. Para actualizaciones o
`destroy` posteriores, la Opción 1 (ejecutar localmente, donde el estado sí
persiste en disco) es la forma recomendada. Un backend remoto (S3 +
DynamoDB) resolvería esto, pero se dejó fuera a propósito por ser una cuenta
de laboratorio que se resetea entre sesiones.
