# Grafana Observability Stack — Local Minikube Deployment

A self-contained observability stack that creates its own Minikube Kubernetes cluster and deploys everything via Terraform.

## What's Different from the Cloud Version

| Aspect | Cloud Version | Local Version |
|--------|--------------|---------------|
| Cluster | Existing K8s cluster | Minikube (auto-created by Terraform) |
| Docker images | Registry / Kind load | Built inside Minikube's Docker daemon |
| Resources | Production-sized | Reduced for laptop (4 CPU, 8GB RAM) |
| Storage | 10Gi PVCs | 2Gi PVCs |
| Image pull | `IfNotPresent` | `Never` (local only) |
| Provider | helm + kubernetes | **minikube** + helm + kubernetes |

## Prerequisites

- [Minikube](https://minikube.sigs.k8s.io/docs/start/)
- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5.0
- [Docker](https://docs.docker.com/get-docker/)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

## Quick Start (One Command)

```powershell
.\deploy.ps1
```

This will:
1. Create a Minikube cluster (`grafana-observability`)
2. Deploy PostgreSQL, Loki, Mimir, Tempo, Grafana, and Alloy
3. Build the Python app image inside Minikube
4. Start the Python log generator

## Manual Deployment

```powershell
# 1. Deploy cluster + stack
cd terraform
terraform init
terraform apply

# 2. Build Python image inside Minikube's Docker
minikube -p grafana-observability docker-env --shell powershell | Invoke-Expression
cd ..\python-app
docker build -t python-log-generator:latest .

# 3. Restart the app pod
kubectl rollout restart deployment/python-log-generator -n observability
```

## Access Grafana

```powershell
kubectl port-forward -n observability svc/grafana 3000:80
# Open http://localhost:3000  —  admin / admin
```

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `cluster_name` | `grafana-observability` | Minikube cluster name |
| `minikube_cpus` | `4` | CPUs for the VM |
| `minikube_memory` | `8192` | Memory (MB) for the VM |
| `minikube_driver` | `docker` | Minikube driver |
| `namespace` | `observability` | K8s namespace |
| `grafana_admin_password` | `admin` | Grafana password |

## Teardown

```powershell
# Option A: Script
.\deploy.ps1 -Destroy

# Option B: Manual
cd terraform && terraform destroy
```
