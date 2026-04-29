resource "helm_release" "mimir" {
  name       = "mimir"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "mimir-distributed"
  version    = "5.6.0"
  namespace  = var.namespace

  values = [file("${path.module}/values.yaml")]

  timeout = 900
  wait    = true
}
