resource "helm_release" "grafana" {
  name       = "grafana"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "grafana"
  version    = "8.8.2"
  namespace  = var.namespace

  values = [
    templatefile("${path.module}/values.yaml", {
      pg_host     = var.postgresql_host
      pg_port     = var.postgresql_port
      pg_database = var.postgresql_database
      pg_user     = var.postgresql_user
      pg_password = var.postgresql_password
      namespace   = var.namespace
    })
  ]

  set_sensitive {
    name  = "adminPassword"
    value = var.admin_password
  }

  timeout = 900
  wait    = true
}
