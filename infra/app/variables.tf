# --- Fournies par le pipeline (variables GitHub -> TF_VAR_*) ---

variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "binome" {
  description = "Identifiant du binôme, utilisé dans le nom du service (ex : b1)"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,20}$", var.binome))
    error_message = "binome : minuscules, chiffres et tirets uniquement (20 caractères max)."
  }
}

variable "runtime_service_account" {
  description = "Compte de service avec lequel l'application tourne (créé par le socle)"
  type        = string
}

# --- Réglages que l'équipe fait évoluer par Merge Request ---

variable "min_instances" {
  description = "Instances toujours démarrées (0 = scale to zero, démarrage à froid possible)"
  type        = number
  default     = 0
}

variable "max_instances" {
  description = "Plafond d'instances : protège la facture"
  type        = number
  default     = 2
}

variable "memory" {
  type    = string
  default = "512Mi"
}
