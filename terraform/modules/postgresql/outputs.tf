output "host" {
  value = "postgresql.${var.namespace}.svc.cluster.local"
}

output "port" {
  value = 5432
}

output "database" {
  value = "grafana"
}

output "username" {
  value = "postgres"
}

output "connection_string" {
  value     = "postgres://postgres:${var.password}@postgresql.${var.namespace}.svc.cluster.local:5432/grafana?sslmode=disable"
  sensitive = true
}
