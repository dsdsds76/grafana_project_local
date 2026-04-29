variable "namespace" {
  type = string
}
variable "admin_password" {
  type      = string
  sensitive = true
}
variable "postgresql_host" {
  type = string
}
variable "postgresql_port" {
  type    = number
  default = 5432
}
variable "postgresql_database" {
  type    = string
  default = "grafana"
}
variable "postgresql_user" {
  type    = string
  default = "postgres"
}
variable "postgresql_password" {
  type      = string
  sensitive = true
}
