#!/usr/bin/env bash
# =============================================================================
# Déploie une image de l'API sur Cloud Run, puis vérifie qu'elle répond.
# Au premier appel, gcloud CRÉE le service ; ensuite il le MET À JOUR.
#
# Appelé par le pipeline CD. Utilisable aussi en local après `gcloud auth login`.
# Usage : scripts/deploy.sh <image>
# Variables : GCP_PROJECT_ID, GCP_REGION, BINOME, GCP_RUNTIME_SA
# =============================================================================
set -euo pipefail

IMAGE="${1:?Usage : $0 <image>}"
: "${GCP_PROJECT_ID:?variable GCP_PROJECT_ID manquante}"
: "${GCP_REGION:?variable GCP_REGION manquante}"
: "${BINOME:?variable BINOME manquante}"
: "${GCP_RUNTIME_SA:?variable GCP_RUNTIME_SA manquante}"

# --- Réglages du service ------------------------------------------------------
# Ils vivent dans Git : on les change par Merge Request, comme le code.
MIN_INSTANCES=0      # 0 = scale to zero : pas de coût au repos, démarrage à froid possible
MAX_INSTANCES=2      # plafond : protège la facture
MEMORY=512Mi
CPU=1
# -----------------------------------------------------------------------------

SERVICE="catalogue-${BINOME}"

echo "==> Déploiement de ${IMAGE} sur ${SERVICE}"
gcloud run deploy "$SERVICE" \
  --project "$GCP_PROJECT_ID" \
  --region "$GCP_REGION" \
  --image "$IMAGE" \
  --service-account "$GCP_RUNTIME_SA" \
  --port 8080 \
  --cpu "$CPU" \
  --memory "$MEMORY" \
  --min-instances "$MIN_INSTANCES" \
  --max-instances "$MAX_INSTANCES" \
  --cpu-boost \
  --allow-unauthenticated \
  --quiet

URL="$(gcloud run services describe "$SERVICE" --project "$GCP_PROJECT_ID" --region "$GCP_REGION" \
  --format 'value(status.url)')"

echo "==> Smoke test : ${URL}/actuator/health"
for attempt in 1 2 3 4 5 6; do
  if curl -fsS "${URL}/actuator/health"; then
    echo
    echo "==> OK : ${URL}"
    # Dans GitHub Actions : exposer l'URL au workflow
    if [ -n "${GITHUB_OUTPUT:-}" ]; then
      echo "url=${URL}" >> "$GITHUB_OUTPUT"
    fi
    exit 0
  fi
  echo "   pas encore prêt (essai ${attempt}/6), nouvel essai dans 5 s"
  sleep 5
done

echo "==> ÉCHEC : ${URL}/actuator/health ne répond pas" >&2
exit 1
