<#
Script interactivo para levantar la infraestructura (VPC + ECR + EKS) con
Terraform usando credenciales temporales de AWS Academy Learner Lab.

Uso (desde una terminal normal, PowerShell, NO desde el asistente):
    cd infra/terraform
    .\run-terraform.ps1

Las credenciales solo se guardan como variables de entorno del proceso
actual (nunca se escriben a disco). Los demas valores (region, nombre del
cluster, nombres de los roles IAM) se guardan en terraform.tfvars, que esta
en .gitignore y no se sube al repositorio.
#>
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

Write-Host "== Credenciales de AWS Academy Learner Lab ==" -ForegroundColor Cyan
Write-Host "Se obtienen en el panel del laboratorio: boton 'AWS Details' -> 'Show'." -ForegroundColor DarkGray

$accessKey = Read-Host "AWS_ACCESS_KEY_ID"
$secretKeySecure = Read-Host "AWS_SECRET_ACCESS_KEY" -AsSecureString
$sessionTokenSecure = Read-Host "AWS_SESSION_TOKEN" -AsSecureString

function ConvertFrom-SecureStringPlain($secure) {
    $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { return [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr) }
    finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

$env:AWS_ACCESS_KEY_ID     = $accessKey
$env:AWS_SECRET_ACCESS_KEY = ConvertFrom-SecureStringPlain $secretKeySecure
$env:AWS_SESSION_TOKEN     = ConvertFrom-SecureStringPlain $sessionTokenSecure

Write-Host ""
Write-Host "== Datos de la infraestructura ==" -ForegroundColor Cyan
$region      = Read-Host "Region de AWS [us-east-1]"
if ([string]::IsNullOrWhiteSpace($region)) { $region = "us-east-1" }

$clusterName = Read-Host "Nombre del cluster EKS [inventario-eks]"
if ([string]::IsNullOrWhiteSpace($clusterName)) { $clusterName = "inventario-eks" }

Write-Host ""
Write-Host "Copiar los nombres de rol desde: consola AWS > IAM > Roles" -ForegroundColor DarkGray
$clusterRole = Read-Host "Nombre del rol IAM del cluster EKS (ej. ...LabEksClusterRole-XXXX)"
$nodeRole    = Read-Host "Nombre del rol IAM del node group EKS (ej. ...LabEksNodeRole-XXXX)"

if ([string]::IsNullOrWhiteSpace($clusterRole) -or [string]::IsNullOrWhiteSpace($nodeRole)) {
    throw "Los nombres de los roles IAM son obligatorios. Revisa la consola AWS > IAM > Roles."
}

@"
aws_region             = "$region"
cluster_name           = "$clusterName"
eks_cluster_role_name  = "$clusterRole"
eks_node_role_name     = "$nodeRole"
"@ | Set-Content -Path "terraform.tfvars" -Encoding utf8

Write-Host ""
Write-Host "== terraform init ==" -ForegroundColor Cyan
terraform init

Write-Host ""
Write-Host "== terraform plan ==" -ForegroundColor Cyan
terraform plan -out=tfplan

Write-Host ""
$confirm = Read-Host "Revisar el plan de arriba. Escribir 'si' para aplicar (crea recursos reales en AWS)"
if ($confirm -ne "si") {
    Write-Host "Cancelado. No se aplico ningun cambio." -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "== terraform apply (10-15 minutos aprox.) ==" -ForegroundColor Cyan
terraform apply tfplan

Write-Host ""
Write-Host "== Outputs ==" -ForegroundColor Cyan
terraform output

Write-Host ""
Write-Host "Siguiente paso: copiar estos valores en GitHub Secrets del repositorio" -ForegroundColor Green
Write-Host "(Settings > Secrets and variables > Actions) para que el pipeline de" -ForegroundColor Green
Write-Host "CI/CD (.github/workflows/ci-cd.yml) pueda construir y desplegar la app." -ForegroundColor Green
