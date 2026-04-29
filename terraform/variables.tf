variable "cluster_name" {
  description = "Name of the Minikube cluster"
  type        = string
  default     = "grafana-observability"
}

variable "kubernetes_version" {
  description = "Kubernetes version for Minikube"
  type        = string
  default     = "v1.30.0"
}

variable "minikube_cpus" {
  description = "Number of CPUs to allocate to Minikube"
  type        = number
  default     = 4
}

variable "minikube_memory" {
  description = "Memory (MB) to allocate to Minikube"
  type        = string
  default     = "8192"
}

variable "minikube_driver" {
  description = "Minikube driver (docker, hyperv, virtualbox)"
  type        = string
  default     = "docker"
}

variable "namespace" {
  description = "Kubernetes namespace for the observability stack"
  type        = string
  default     = "observability"
}

variable "grafana_admin_password" {
  description = "Admin password for Grafana"
  type        = string
  default     = "admin"
  sensitive   = true
}

variable "postgresql_password" {
  description = "Password for the PostgreSQL database"
  type        = string
  default     = "grafana-pg-pass"
  sensitive   = true
}

variable "python_app_image" {
  description = "Docker image for the Python log generator app"
  type        = string
  default     = "python-log-generator:latest"
}
