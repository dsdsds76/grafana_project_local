resource "kubernetes_namespace" "this" {
  metadata {
    name = var.name
    labels = {
      "app.kubernetes.io/managed-by" = "terraform"
      "purpose"                      = "observability"
    }
  }
}
