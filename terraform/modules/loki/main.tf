resource "helm_release" "loki" {
  name       = "loki"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "loki"
  version    = "6.16.0"
  namespace  = var.namespace

  values = [file("${path.module}/values.yaml")]

  timeout = 900
  wait    = true
}
