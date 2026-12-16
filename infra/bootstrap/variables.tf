variable "project_id" {
  description = "Projet GCP partagé par la formation"
  type        = string
}

variable "region" {
  description = "Région GCP du registry et des services Cloud Run"
  type        = string
  default     = "europe-west1"
}

variable "github_repositories" {
  description = "Dépôts GitHub autorisés à déployer, au format \"owner/repo\" (un par binôme)"
  type        = list(string)
}
