# Minikube provider — creates the local cluster
provider "minikube" {
  kubernetes_version = var.kubernetes_version
}

# Kubernetes provider — uses the minikube cluster
provider "kubernetes" {
  host                   = minikube_cluster.this.host
  client_certificate     = minikube_cluster.this.client_certificate
  client_key             = minikube_cluster.this.client_key
  cluster_ca_certificate = minikube_cluster.this.cluster_ca_certificate
}

# Helm provider — uses the minikube cluster
provider "helm" {
  kubernetes {
    host                   = minikube_cluster.this.host
    client_certificate     = minikube_cluster.this.client_certificate
    client_key             = minikube_cluster.this.client_key
    cluster_ca_certificate = minikube_cluster.this.cluster_ca_certificate
  }
}
