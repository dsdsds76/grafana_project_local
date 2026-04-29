<#
.SYNOPSIS
    Deploy the Grafana Observability Stack locally using Minikube + Terraform.

.DESCRIPTION
    This script:
    1. Verifies prerequisites (minikube, terraform, docker)
    2. Runs terraform init + apply (which creates the Minikube cluster)
    3. Builds the Python app image inside Minikube's Docker daemon
    4. Triggers a rollout restart so the pod picks up the local image
    5. Prints access instructions

.EXAMPLE
    .\deploy.ps1
    .\deploy.ps1 -Destroy
#>

param(
    [switch]$Destroy,
    [int]$Cpus = 4,
    [string]$Memory = "8192",
    [string]$Driver = "docker"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot
$TerraformDir = Join-Path $ProjectRoot "terraform"
$PythonAppDir = Join-Path $ProjectRoot "python-app"

# ------ Helpers ------
function Write-Step($msg) {
    Write-Host "`n=== $msg ===" -ForegroundColor Cyan
}

function Test-Command($cmd) {
    return [bool](Get-Command $cmd -ErrorAction SilentlyContinue)
}

# ------ Prerequisites ------
Write-Step "Checking prerequisites"

$missing = @()
if (-not (Test-Command "minikube")) { $missing += "minikube" }
if (-not (Test-Command "terraform")) { $missing += "terraform" }
if (-not (Test-Command "docker")) { $missing += "docker" }
if (-not (Test-Command "kubectl")) { $missing += "kubectl" }

if ($missing.Count -gt 0) {
    Write-Host "Missing required tools: $($missing -join ', ')" -ForegroundColor Red
    Write-Host "Please install them before running this script." -ForegroundColor Red
    exit 1
}

Write-Host "All prerequisites found." -ForegroundColor Green

# ------ Destroy mode ------
if ($Destroy) {
    Write-Step "Destroying the stack"
    Push-Location $TerraformDir
    terraform destroy -auto-approve
    Pop-Location
    Write-Host "Stack destroyed." -ForegroundColor Green
    exit 0
}

# ------ Terraform Init + Apply (creates Minikube cluster + deploys stack) ------
Write-Step "Initialising Terraform"
Push-Location $TerraformDir
terraform init

Write-Step "Deploying Minikube cluster and observability stack"
terraform apply -auto-approve `
    -var="minikube_cpus=$Cpus" `
    -var="minikube_memory=$Memory" `
    -var="minikube_driver=$Driver"
Pop-Location

# ------ Build Python app image inside Minikube's Docker ------
Write-Step "Building Python app image inside Minikube"

# Point Docker CLI to Minikube's Docker daemon
$env:DOCKER_TLS_VERIFY = ""
$env:DOCKER_HOST = ""
$env:DOCKER_CERT_PATH = ""
$env:MINIKUBE_ACTIVE_DOCKERD = ""

# Get Minikube Docker env and set it
$dockerEnv = minikube -p grafana-observability docker-env --shell powershell | Out-String
Invoke-Expression $dockerEnv

# Build the image
Push-Location $PythonAppDir
docker build -t python-log-generator:latest .
Pop-Location

# ------ Restart the Python app pod to pick up the image ------
Write-Step "Restarting Python app deployment"
kubectl rollout restart deployment/python-log-generator -n observability

# ------ Wait for pods ------
Write-Step "Waiting for all pods to be ready"
kubectl wait --for=condition=ready pod --all -n observability --timeout=300s 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Some pods may still be starting. Check with: kubectl get pods -n observability" -ForegroundColor Yellow
}

# ------ Print status ------
Write-Step "Deployment complete!"
kubectl get pods -n observability

Write-Host ""
Write-Host "ACCESS GRAFANA:" -ForegroundColor Green
Write-Host "  1. Run:  kubectl port-forward -n observability svc/grafana 3000:80" -ForegroundColor White
Write-Host "  2. Open: http://localhost:3000" -ForegroundColor White
Write-Host "  3. Login: admin / admin" -ForegroundColor White
Write-Host ""
Write-Host "EXPLORE DATA:" -ForegroundColor Green
Write-Host "  Logs:    Explore -> Loki    -> {app='python-log-generator'}" -ForegroundColor White
Write-Host "  Metrics: Explore -> Mimir   -> app_requests_total" -ForegroundColor White
Write-Host "  Traces:  Explore -> Tempo   -> python-log-generator" -ForegroundColor White
Write-Host ""
Write-Host "TEARDOWN:" -ForegroundColor Yellow
Write-Host "  .\deploy.ps1 -Destroy" -ForegroundColor White
