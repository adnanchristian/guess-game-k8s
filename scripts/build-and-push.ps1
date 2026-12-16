# Build + push das imagens para o Docker Hub do aluno.
# Uso:
#   $env:DOCKERHUB_USER = "seuusuario"
#   .\scripts\build-and-push.ps1
$ErrorActionPreference = "Stop"
$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -ErrorAction SilentlyContinue
if (-not $Root) { $Root = Resolve-Path (Join-Path $PSScriptRoot "..") }
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

if (-not $env:DOCKERHUB_USER) {
  throw "Defina `$env:DOCKERHUB_USER com o seu username do Docker Hub"
}
$USER = $env:DOCKERHUB_USER
$TAG = if ($env:IMAGE_TAG) { $env:IMAGE_TAG } else { "1.0.0" }

Write-Host "==> docker login"
docker login
if ($LASTEXITCODE -ne 0) { throw "docker login falhou" }

Write-Host "==> Build backend"
docker build -t "${USER}/guess-game-backend:${TAG}" -f "$Root\backend\Dockerfile" "$Root\backend"
if ($LASTEXITCODE -ne 0) { throw "backend build falhou" }

Write-Host "==> Build frontend"
docker build -t "${USER}/guess-game-frontend:${TAG}" -f "$Root\frontend\Dockerfile.k8s" "$Root\frontend"
if ($LASTEXITCODE -ne 0) { throw "frontend build falhou" }

Write-Host "==> Push"
docker push "${USER}/guess-game-backend:${TAG}"
docker push "${USER}/guess-game-frontend:${TAG}"

Write-Host "OK:"
Write-Host "  ${USER}/guess-game-backend:${TAG}"
Write-Host "  ${USER}/guess-game-frontend:${TAG}"
