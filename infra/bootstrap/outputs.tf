output "github_variables" {
  description = "Variables à créer dans chaque dépôt GitHub (Settings > Secrets and variables > Actions > Variables)"
  value = {
    GCP_PROJECT_ID   = var.project_id
    GCP_REGION       = var.region
    GCP_WIF_PROVIDER = google_iam_workload_identity_pool_provider.github.name
    GCP_DEPLOYER_SA  = google_service_account.deployer.email
    GCP_RUNTIME_SA   = google_service_account.runtime.email
    TF_STATE_BUCKET  = google_storage_bucket.tfstate.name
  }
}

output "registry_url" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.catalogue.repository_id}"
}
