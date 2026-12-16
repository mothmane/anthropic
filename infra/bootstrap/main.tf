# =============================================================================
# SOCLE "PLATEFORME" - géré par le formateur (en entreprise : l'équipe plateforme)
# Tout ce que les pipelines des binômes utilisent, mais n'ont pas le droit de créer.
# =============================================================================

# --- APIs GCP nécessaires ----------------------------------------------------

locals {
  services = [
    "artifactregistry.googleapis.com",
    "run.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ]
}

resource "google_project_service" "apis" {
  for_each           = toset(local.services)
  service            = each.value
  disable_on_destroy = false
}

# --- Artifact Registry : où le pipeline publie les images Docker ------------

resource "google_artifact_registry_repository" "catalogue" {
  repository_id = "catalogue"
  location      = var.region
  format        = "DOCKER"
  description   = "Images de l'API catalogue (une image par binôme)"

  # Hygiène : on ne garde que les 10 versions les plus récentes de chaque image
  cleanup_policies {
    id     = "garder-10-dernieres"
    action = "KEEP"
    most_recent_versions {
      keep_count = 10
    }
  }
  cleanup_policies {
    id     = "supprimer-le-reste"
    action = "DELETE"
    condition {
      older_than = "0s"
    }
  }

  depends_on = [google_project_service.apis]
}

# --- Bucket des states Terraform de la couche "app" --------------------------

resource "google_storage_bucket" "tfstate" {
  name                        = "${var.project_id}-tfstate"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true # formation uniquement : facilite le nettoyage

  versioning {
    enabled = true # permet de récupérer un state corrompu
  }
}

# --- Comptes de service -------------------------------------------------------

# Identité utilisée par GitHub Actions (build, push, terraform, déploiement)
resource "google_service_account" "deployer" {
  account_id   = "github-deployer"
  display_name = "GitHub Actions - déploiement"
}

# Identité avec laquelle l'application tourne sur Cloud Run (aucun droit : moindre privilège)
resource "google_service_account" "runtime" {
  account_id   = "catalogue-runtime"
  display_name = "Cloud Run - API catalogue"
}

# --- Workload Identity Federation : GitHub -> GCP sans clé JSON ---------------
# GitHub émet un jeton OIDC signé pour chaque run ; GCP l'échange contre un
# jeton court du compte de service. Aucun secret longue durée à stocker.

resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "github-pool"
  display_name              = "GitHub Actions"
  depends_on                = [google_project_service.apis]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-provider"
  display_name                       = "GitHub OIDC"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }

  # Seuls les dépôts listés peuvent obtenir un jeton
  attribute_condition = "assertion.repository in ${jsonencode(var.github_repositories)}"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# Chaque dépôt autorisé peut "devenir" le compte de service deployer
resource "google_service_account_iam_member" "deployer_wif" {
  for_each           = toset(var.github_repositories)
  service_account_id = google_service_account.deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${each.value}"
}

# --- Droits du deployer (au plus juste) ---------------------------------------

# Publier des images, uniquement dans ce repository
resource "google_artifact_registry_repository_iam_member" "deployer_writer" {
  location   = google_artifact_registry_repository.catalogue.location
  repository = google_artifact_registry_repository.catalogue.name
  role       = "roles/artifactregistry.writer"
  member     = google_service_account.deployer.member
}

# Créer et mettre à jour des services Cloud Run (y compris les rendre publics)
resource "google_project_iam_member" "deployer_run_admin" {
  project = var.project_id
  role    = "roles/run.admin"
  member  = google_service_account.deployer.member
}

# Déployer un service qui tourne avec le compte "runtime"
resource "google_service_account_iam_member" "deployer_acts_as_runtime" {
  service_account_id = google_service_account.runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = google_service_account.deployer.member
}

# Lire et écrire les states Terraform de la couche "app"
resource "google_storage_bucket_iam_member" "deployer_tfstate" {
  bucket = google_storage_bucket.tfstate.name
  role   = "roles/storage.objectAdmin"
  member = google_service_account.deployer.member
}
