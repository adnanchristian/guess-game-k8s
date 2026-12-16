#!/usr/bin/env bash
# Build + push das imagens para o Docker Hub do aluno.
# Uso:
#   export DOCKERHUB_USER=seuusuario
#   ./scripts/build-and-push.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
USER_NAME="${DOCKERHUB_USER:?Defina DOCKERHUB_USER (seu username do Docker Hub)}"
TAG="${IMAGE_TAG:-1.0.0}"

echo "==> Login no Docker Hub (se ainda não estiver)"
docker login

echo "==> Build backend"
docker build -t "${USER_NAME}/guess-game-backend:${TAG}" -f "${ROOT}/backend/Dockerfile" "${ROOT}/backend"

echo "==> Build frontend (NGINX + React)"
docker build -t "${USER_NAME}/guess-game-frontend:${TAG}" -f "${ROOT}/frontend/Dockerfile.k8s" "${ROOT}/frontend"

echo "==> Push"
docker push "${USER_NAME}/guess-game-backend:${TAG}"
docker push "${USER_NAME}/guess-game-frontend:${TAG}"

echo "OK. Imagens:"
echo "  ${USER_NAME}/guess-game-backend:${TAG}"
echo "  ${USER_NAME}/guess-game-frontend:${TAG}"
