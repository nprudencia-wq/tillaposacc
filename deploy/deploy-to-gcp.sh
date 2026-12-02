#!/usr/bin/env bash
# Deploys Tilla POS to Google Cloud Run. Usage:
#   GCP_PROJECT=my-project ./deploy/deploy-to-gcp.sh
# Needs: gcloud CLI signed in. The shop database stays where it is today.
set -euo pipefail
: "${GCP_PROJECT:?Set GCP_PROJECT}"
REGION="${GCP_REGION:-africa-south1}"
SERVICE="${SERVICE:-tilla-pos}"
REPO="${AR_REPO:-tilla}"
IMAGE="$REGION-docker.pkg.dev/$GCP_PROJECT/$REPO/$SERVICE:$(date +%Y%m%d%H%M%S)"

# Public browser keys from .env (safe to ship to browsers).
set -a; [ -f .env ] && . ./.env; set +a
: "${VITE_SUPABASE_URL:?missing}"; : "${VITE_SUPABASE_PUBLISHABLE_KEY:?missing}"

gcloud config set project "$GCP_PROJECT"
gcloud services enable run.googleapis.com artifactregistry.googleapis.com cloudbuild.googleapis.com
gcloud artifacts repositories describe "$REPO" --location "$REGION" >/dev/null 2>&1 || \
  gcloud artifacts repositories create "$REPO" --repository-format=docker --location "$REGION"

gcloud builds submit --config - . <<YAML
steps:
- name: gcr.io/cloud-builders/docker
  args: [build, -t, "$IMAGE",
    --build-arg, "VITE_SUPABASE_URL=$VITE_SUPABASE_URL",
    --build-arg, "VITE_SUPABASE_PUBLISHABLE_KEY=$VITE_SUPABASE_PUBLISHABLE_KEY",
    --build-arg, "VITE_SUPABASE_PROJECT_ID=${VITE_SUPABASE_PROJECT_ID:-}", .]
images: ["$IMAGE"]
YAML

# Server-only secrets (e.g. SUPABASE_SERVICE_ROLE_KEY for PIN login) must exist in Secret Manager.
SECRET_FLAGS=""
if gcloud secrets describe SUPABASE_SERVICE_ROLE_KEY >/dev/null 2>&1; then
  SECRET_FLAGS="--set-secrets=SUPABASE_SERVICE_ROLE_KEY=SUPABASE_SERVICE_ROLE_KEY:latest"
else
  echo "WARNING: SUPABASE_SERVICE_ROLE_KEY secret not found - PIN login and staff creation will fail."
fi

gcloud run deploy "$SERVICE" --image "$IMAGE" --region "$REGION" --allow-unauthenticated \
  --port 8080 --memory 512Mi --min-instances 0 --max-instances 5 \
  --set-env-vars "SUPABASE_URL=$VITE_SUPABASE_URL,SUPABASE_PUBLISHABLE_KEY=$VITE_SUPABASE_PUBLISHABLE_KEY" \
  $SECRET_FLAGS

gcloud run services describe "$SERVICE" --region "$REGION" --format 'value(status.url)'
