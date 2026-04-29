output "name" {
  description = "The created namespace name"
  value       = kubernetes_namespace.this.metadata[0].name
}
