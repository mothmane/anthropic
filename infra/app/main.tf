# =============================================================================
# COUCHE "APP" - gérée par l'équipe (le binôme), modifiée par Merge Request
# Terraform gère l'INFRASTRUCTURE du service ; le pipeline CD gère sa VERSION.
# =============================================================================

resource "google_cloud_run_v2_service" "catalogue" {
  name                = "catalogue-${var.binome}"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false # formation uniquement

  template {
    service_account = var.runtime_service_account

    scaling {
      min_instance_count = var.min_instances
      max_instance_count = var.max_instances
    }

    containers {
      # Image de démarrage : le pipeline CD la remplace par la vraie image de l'API.
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = "1"
          memory = var.memory
        }
        cpu_idle          = true # CPU facturé seulement pendant les requêtes
        startup_cpu_boost = true # démarrage plus rapide de la JVM
      }
    }
  }

  lifecycle {
    # Le pipeline CD déploie de nouvelles images (et pose ses labels) :
    # sans ces lignes, chaque "terraform apply" reviendrait à l'image de démarrage.
    ignore_changes = [
      template[0].containers[0].image,
      template[0].labels,
      template[0].revision,
      labels,
      client,
      client_version,
    ]
  }
}

# API publique : n'importe qui peut l'appeler (pratique pour la démo au PO)
resource "google_cloud_run_v2_service_iam_member" "public" {
  name     = google_cloud_run_v2_service.catalogue.name
  location = google_cloud_run_v2_service.catalogue.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}
