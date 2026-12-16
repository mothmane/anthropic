terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }

  # Le socle est appliqué une seule fois, par le formateur, depuis son poste.
  # Son state reste en local (il crée lui-même le bucket qui hébergera les states
  # de la couche "app"). En entreprise, on le migrerait ensuite dans ce bucket.
}

provider "google" {
  project = var.project_id
  region  = var.region
}
