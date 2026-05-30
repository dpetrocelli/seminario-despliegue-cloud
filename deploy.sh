#!/bin/bash
# ════════════════════════════════════════════════════════════════════════
# Deploy "a mano" del MVP a Cloud Run con gcloud CLI.
#
# Este script es el BASELINE del seminario. Funciona, pero es frágil:
# está hecho de pasos imperativos que vos tenés que correr en orden,
# en la cuenta correcta, con las variables correctas.
#
# Es lo que vinimos haciendo en las clases anteriores.
# El ejercicio es migrarlo a IaC (Terraform / OpenTofu).
# ════════════════════════════════════════════════════════════════════════
set -euo pipefail

# ── Configuración (editar antes de correr) ─────────────────────────────
PROJECT_ID="${PROJECT_ID:-mi-proyecto-integrador}"
REGION="${REGION:-us-central1}"
AR_REPO="${AR_REPO:-seminario-cloud}"
SERVICE_NAME="${SERVICE_NAME:-seminario-api}"
IMAGE_TAG="${IMAGE_TAG:-v1}"

IMAGE_URI="${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/${SERVICE_NAME}:${IMAGE_TAG}"

echo "═══════════════════════════════════════"
echo "  Deploy manual con gcloud CLI"
echo "  Proyecto : ${PROJECT_ID}"
echo "  Región   : ${REGION}"
echo "  Imagen   : ${IMAGE_URI}"
echo "═══════════════════════════════════════"

# ── 1. Setear proyecto activo ──────────────────────────────────────────
gcloud config set project "${PROJECT_ID}"

# ── 2. Habilitar APIs necesarias ───────────────────────────────────────
# Si la cuenta es nueva, esto es obligatorio.
echo "▶ Habilitando APIs..."
gcloud services enable \
    artifactregistry.googleapis.com \
    run.googleapis.com \
    cloudbuild.googleapis.com

# ── 3. Crear repo de Artifact Registry (si no existe) ──────────────────
# `|| true` porque gcloud explota si ya existe.
echo "▶ Creando Artifact Registry repo..."
gcloud artifacts repositories create "${AR_REPO}" \
    --repository-format=docker \
    --location="${REGION}" \
    --description="Seminario cloud deploy" 2>/dev/null || true

# ── 4. Autenticar docker contra Artifact Registry ──────────────────────
gcloud auth configure-docker "${REGION}-docker.pkg.dev" --quiet

# ── 5. Build de la imagen ──────────────────────────────────────────────
echo "▶ Building imagen..."
docker build -t "${IMAGE_URI}" .

# ── 6. Push al registry ────────────────────────────────────────────────
echo "▶ Push a Artifact Registry..."
docker push "${IMAGE_URI}"

# ── 7. Deploy a Cloud Run ──────────────────────────────────────────────
echo "▶ Deploy a Cloud Run..."
gcloud run deploy "${SERVICE_NAME}" \
    --image "${IMAGE_URI}" \
    --platform managed \
    --region "${REGION}" \
    --allow-unauthenticated \
    --port 8080 \
    --memory 256Mi \
    --set-env-vars "GCP_PROJECT=${PROJECT_ID},GCP_REGION=${REGION}"

# ── 8. Mostrar la URL del servicio ─────────────────────────────────────
URL=$(gcloud run services describe "${SERVICE_NAME}" \
    --region "${REGION}" \
    --format 'value(status.url)')

echo ""
echo "═══════════════════════════════════════"
echo "  Desplegado en:"
echo "  ${URL}"
echo "═══════════════════════════════════════"
echo ""
echo "Probar:"
echo "  curl ${URL}/health"
echo "  curl ${URL}/whoami"
