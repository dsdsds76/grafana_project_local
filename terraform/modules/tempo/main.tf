resource "helm_release" "tempo" {
  name       = "tempo"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "tempo"
  version    = "1.10.3"
  namespace  = var.namespace

  values = [file("${path.module}/values.yaml")]

  timeout = 900
  wait    = true
}
