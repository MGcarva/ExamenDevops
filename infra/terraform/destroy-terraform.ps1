<#
Destruye toda la infraestructura creada por Terraform (VPC + ECR + EKS).
Ejecutar al terminar de trabajar, para no agotar las horas de la sesion de
AWS Academy Learner Lab ni dejar recursos facturables corriendo.

Uso:
    cd infra/terraform
    .\destroy-terraform.ps1
#>
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

Write-Host "== Credenciales de AWS Academy Learner Lab ==" -ForegroundColor Cyan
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

if (-not (Test-Path "terraform.tfvars")) {
    throw "No se encontro terraform.tfvars. Ejecuta primero run-terraform.ps1 o crea el archivo manualmente."
}

terraform plan -destroy -out=tfdestroy

$confirm = Read-Host "Esto ELIMINARA el cluster EKS, la VPC y los repositorios ECR. Escribir 'si' para continuar"
if ($confirm -ne "si") {
    Write-Host "Cancelado." -ForegroundColor Yellow
    exit 0
}

terraform apply tfdestroy
