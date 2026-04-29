output "cluster_name" {
  description = "Minikube cluster name"
  value       = minikube_cluster.this.cluster_name
}

output "cluster_host" {
  description = "Kubernetes API server URL"
  value       = minikube_cluster.this.host
  sensitive   = true
}

output "namespace" {
  description = "Namespace where the stack is deployed"
  value       = var.namespace
}

output "grafana_admin_password" {
  description = "Grafana admin password"
  value       = var.grafana_admin_password
  sensitive   = true
}

output "grafana_port_forward" {
  description = "Command to port-forward Grafana"
  value       = "kubectl port-forward -n ${var.namespace} svc/grafana 3000:80"
}

output "python_app_port_forward" {
  description = "Command to port-forward the Python app"
  value       = "kubectl port-forward -n ${var.namespace} svc/python-log-generator 8000:8000"
}

output "access_instructions" {
  description = "How to access the stack"
  value       = <<-EOT
    1. Run: kubectl port-forward -n ${var.namespace} svc/grafana 3000:80
    2. Open: http://localhost:3000
    3. Login: admin / ${var.grafana_admin_password}
    4. Explore → Loki (logs), Mimir (metrics), Tempo (traces)
  EOT
  sensitive = true
}
