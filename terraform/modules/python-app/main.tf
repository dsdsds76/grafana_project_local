# Python Log Generator — K8s Deployment + Service
# Uses imagePullPolicy: Never for Minikube local images

resource "kubernetes_deployment" "python_app" {
  metadata {
    name      = "python-log-generator"
    namespace = var.namespace
    labels = {
      app                          = "python-log-generator"
      "app.kubernetes.io/name"     = "python-log-generator"
      "app.kubernetes.io/part-of"  = "observability-demo"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "python-log-generator"
      }
    }

    template {
      metadata {
        labels = {
          app                          = "python-log-generator"
          "app.kubernetes.io/name"     = "python-log-generator"
          "app.kubernetes.io/part-of"  = "observability-demo"
        }
        annotations = {
          "prometheus.io/scrape" = "true"
          "prometheus.io/port"   = "8000"
          "prometheus.io/path"   = "/metrics"
        }
      }

      spec {
        container {
          name              = "python-log-generator"
          image             = var.image
          image_pull_policy = "Never"  # Use Minikube's local Docker image

          port {
            name           = "http"
            container_port = 8000
          }

          env {
            name  = "OTEL_EXPORTER_OTLP_ENDPOINT"
            value = "http://alloy.${var.namespace}.svc.cluster.local:4317"
          }
          env {
            name  = "OTEL_SERVICE_NAME"
            value = "python-log-generator"
          }
          env {
            name  = "OTEL_PYTHON_LOG_CORRELATION"
            value = "true"
          }
          env {
            name  = "OTEL_TRACES_EXPORTER"
            value = "otlp"
          }
          env {
            name  = "OTEL_LOGS_EXPORTER"
            value = "otlp"
          }
          env {
            name  = "OTEL_METRICS_EXPORTER"
            value = "none"
          }
          env {
            name  = "OTEL_EXPORTER_OTLP_PROTOCOL"
            value = "grpc"
          }

          resources {
            requests = {
              cpu    = "25m"
              memory = "64Mi"
            }
            limits = {
              memory = "128Mi"
            }
          }

          liveness_probe {
            http_get {
              path = "/health"
              port = 8000
            }
            initial_delay_seconds = 15
            period_seconds        = 30
          }

          readiness_probe {
            http_get {
              path = "/health"
              port = 8000
            }
            initial_delay_seconds = 10
            period_seconds        = 10
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "python_app" {
  metadata {
    name      = "python-log-generator"
    namespace = var.namespace
    labels = {
      app = "python-log-generator"
    }
  }

  spec {
    selector = {
      app = "python-log-generator"
    }
    port {
      name        = "http"
      port        = 8000
      target_port = 8000
    }
    type = "ClusterIP"
  }
}
