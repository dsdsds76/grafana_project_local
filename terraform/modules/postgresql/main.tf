# PostgreSQL — Bitnami Helm chart (Minikube-optimised)

resource "helm_release" "postgresql" {
  name       = "postgresql"
  repository = "https://charts.bitnami.com/bitnami"
  chart      = "postgresql"
  version    = "16.4.1"
  namespace  = var.namespace

  set {
    name  = "auth.postgresPassword"
    value = var.password
  }

  set {
    name  = "auth.database"
    value = "grafana"
  }

  # Reduced storage for local deployment
  set {
    name  = "primary.persistence.size"
    value = "2Gi"
  }

  # Reduced resources for Minikube
  set {
    name  = "primary.resources.requests.memory"
    value = "128Mi"
  }

  set {
    name  = "primary.resources.requests.cpu"
    value = "50m"
  }

  set {
    name  = "primary.resources.limits.memory"
    value = "256Mi"
  }

  set {
    name  = "metrics.enabled"
    value = "true"
  }

  set {
    name  = "metrics.serviceMonitor.enabled"
    value = "false"
  }

  set {
    name  = "primary.podAnnotations.prometheus\\.io/scrape"
    value = "true"
  }

  set {
    name  = "primary.podAnnotations.prometheus\\.io/port"
    value = "9187"
  }

  timeout = 900
  wait    = true
}
