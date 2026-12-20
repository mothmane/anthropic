#!/usr/bin/env bash
# =============================================================================
# Socle GCP de la formation : à lancer UNE fois par le formateur, avant la journée.
# (En entreprise : le travail de l'équipe plateforme.)
#
# Crée : APIs, Artifact Registry, comptes de service, Workload Identity Federation.
# Ré-exécutable sans risque : ce qui existe déjà est conservé. Relancez-le avec la
# liste COMPLÈTE des dépôts pour en ajouter un.
#
# Usage : GCP_REGION=europe-west1 scripts/gcp-setup.sh <project-id> <owner/repo> [<owner/repo>...]
# =============================================================================
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "Usage : $0 <project-id> <owner/repo> [<owner/repo>...]" >&2
  exit 1
fi

PROJECT_ID="$1"
shift
REPOS=("$@")
REGION="${GCP_REGION:-europe-west1}"

REPOSITORY="catalogue"
POOL="github-pool"
PROVIDER="github-provider"
DEPLOYER="github-deployer@${PROJECT_ID}.iam.gserviceaccount.com"
RUNTIME="catalogue-runtime@${PROJECT_ID}.iam.gserviceaccount.com"

step() { echo; echo "==> $*"; }

PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"
POOL_NAME="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL}"

step "APIs"
gcloud services enable --project "$PROJECT_ID" \
  run.googleapis.com \
  artifactregistry.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  sts.googleapis.com \
  cloudresourcemanager.googleapis.com

step "Artifact Registry : dépôt Docker '${REPOSITORY}'"
if ! gcloud artifacts repositories describe "$REPOSITORY" --project "$PROJECT_ID" --location "$REGION" >/dev/null 2>&1; then
  gcloud artifacts repositories create "$REPOSITORY" --project "$PROJECT_ID" --location "$REGION" \
    --repository-format docker --description "Images de l'API catalogue (une par binôme)"
fi

step "Comptes de service"
# deployer : l'identité du pipeline GitHub Actions
# runtime  : l'identité de l'application sur Cloud Run, sans aucun droit (moindre privilège)
for sa in "github-deployer:GitHub Actions - déploiement" "catalogue-runtime:Cloud Run - API catalogue"; do
  id="${sa%%:*}"
  if ! gcloud iam service-accounts describe "${id}@${PROJECT_ID}.iam.gserviceaccount.com" --project "$PROJECT_ID" >/dev/null 2>&1; then
    gcloud iam service-accounts create "$id" --project "$PROJECT_ID" --display-name "${sa#*:}"
  fi
done

step "Workload Identity Federation : GitHub -> GCP sans clé JSON"
if ! gcloud iam workload-identity-pools describe "$POOL" --project "$PROJECT_ID" --location global >/dev/null 2>&1; then
  gcloud iam workload-identity-pools create "$POOL" --project "$PROJECT_ID" --location global \
    --display-name "GitHub Actions"
fi

# Seuls les dépôts listés peuvent obtenir un jeton : assertion.repository in ["org/a","org/b"]
CONDITION="assertion.repository in [$(printf '"%s",' "${REPOS[@]}" | sed 's/,$//')]"
if gcloud iam workload-identity-pools providers describe "$PROVIDER" --project "$PROJECT_ID" \
     --location global --workload-identity-pool "$POOL" >/dev/null 2>&1; then
  gcloud iam workload-identity-pools providers update-oidc "$PROVIDER" --project "$PROJECT_ID" \
    --location global --workload-identity-pool "$POOL" --attribute-condition "$CONDITION"
else
  gcloud iam workload-identity-pools providers create-oidc "$PROVIDER" --project "$PROJECT_ID" \
    --location global --workload-identity-pool "$POOL" --display-name "GitHub OIDC" \
    --issuer-uri "https://token.actions.githubusercontent.com" \
    --attribute-mapping "google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" \
    --attribute-condition "$CONDITION"
fi

step "Droits du deployer (au plus juste)"
# Chaque dépôt autorisé peut « devenir » le compte deployer
for repo in "${REPOS[@]}"; do
  gcloud iam service-accounts add-iam-policy-binding "$DEPLOYER" --project "$PROJECT_ID" \
    --role roles/iam.workloadIdentityUser \
    --member "principalSet://iam.googleapis.com/${POOL_NAME}/attribute.repository/${repo}" \
    --condition None --quiet >/dev/null
done
# Publier des images, uniquement dans ce dépôt
gcloud artifacts repositories add-iam-policy-binding "$REPOSITORY" --project "$PROJECT_ID" --location "$REGION" \
  --role roles/artifactregistry.writer --member "serviceAccount:${DEPLOYER}" --condition None --quiet >/dev/null
# Créer et mettre à jour les services Cloud Run (y compris les rendre publics)
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --role roles/run.admin --member "serviceAccount:${DEPLOYER}" --condition None --quiet >/dev/null
# Déployer un service qui tourne avec le compte runtime
gcloud iam service-accounts add-iam-policy-binding "$RUNTIME" --project "$PROJECT_ID" \
  --role roles/iam.serviceAccountUser --member "serviceAccount:${DEPLOYER}" --condition None --quiet >/dev/null

step "Terminé. Variables à créer dans CHAQUE dépôt GitHub"
echo "(Settings > Secrets and variables > Actions > Variables, plus BINOME=b1, b2...)"
echo
echo "  GCP_PROJECT_ID   = ${PROJECT_ID}"
echo "  GCP_REGION       = ${REGION}"
echo "  GCP_WIF_PROVIDER = ${POOL_NAME}/providers/${PROVIDER}"
echo "  GCP_DEPLOYER_SA  = ${DEPLOYER}"
echo "  GCP_RUNTIME_SA   = ${RUNTIME}"
