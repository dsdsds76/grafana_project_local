# =============================================================================
# Grafana Observability Stack — Local Minikube Deployment
# Creates its own cluster, then deploys the full LGTM stack
# =============================================================================

# ---- Minikube Cluster ----
resource "minikube_cluster" "this" {
  cluster_name    = var.cluster_name
  driver          = var.minikube_driver
  cpus            = var.minikube_cpus
  memory          = var.minikube_memory

  # Enable addons useful for observability
  addons = [
    "default-storageclass",
    "storage-provisioner",
    "metrics-server",
  ]
}

# ---- Namespace ----
module "namespace" {
  source = "./modules/namespace"
  name   = var.namespace

  depends_on = [minikube_cluster.this]
}

# ---- Container 3: PostgreSQL (Grafana metadata store) ----
module "postgresql" {
  source    = "./modules/postgresql"
  namespace = module.namespace.name
  password  = var.postgresql_password
}

# ---- Container 2: Loki (Logs) ----
module "loki" {
  source    = "./modules/loki"
  namespace = module.namespace.name

  depends_on = [module.namespace]
}

# ---- Container 2: Mimir (Metrics) ----
module "mimir" {
  source    = "./modules/mimir"
  namespace = module.namespace.name

  depends_on = [module.namespace]
}

# ---- Container 2: Tempo (Traces) ----
module "tempo" {
  source    = "./modules/tempo"
  namespace = module.namespace.name

  depends_on = [module.namespace]
}

# ---- Container 2: Grafana (Dashboard & Visualization) ----
module "grafana" {
  source = "./modules/grafana"

  namespace           = module.namespace.name
  admin_password      = var.grafana_admin_password
  postgresql_host     = module.postgresql.host
  postgresql_port     = module.postgresql.port
  postgresql_database = module.postgresql.database
  postgresql_user     = module.postgresql.username
  postgresql_password = var.postgresql_password

  depends_on = [
    module.postgresql,
    module.loki,
    module.mimir,
    module.tempo,
  ]
}

# ---- Grafana Alloy (Unified Collector) ----
module "alloy" {
  source    = "./modules/alloy"
  namespace = module.namespace.name

  depends_on = [
    module.loki,
    module.mimir,
    module.tempo,
  ]
}

# ---- Container 1: Python Log Generator App ----
module "python_app" {
  source    = "./modules/python-app"
  namespace = module.namespace.name
  image     = var.python_app_image

  depends_on = [module.alloy]
}
