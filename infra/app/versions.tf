terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }

  # State partagé dans le bucket créé par le socle.
  # bucket et prefix sont passés par le pipeline : -backend-config=...
  backend "gcs" {}
}

provider "google" {
  project = var.project_id
  region  = var.region
}
