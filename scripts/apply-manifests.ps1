# Substitui YOUR_DOCKERHUB_USER e aplica manifests.
param(
  [Parameter(Mandatory = $true)][string]$DockerHubUser
)
$ErrorActionPreference = "Stop"
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Src = Join-Path $Root "k8s\manifests"
$Tmp = Join-Path $env:TEMP "guess-game-k8s-manifests"
if (Test-Path $Tmp) { Remove-Item $Tmp -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null

Get-ChildItem $Src -Filter "*.yaml" | ForEach-Object {
  $content = Get-Content $_.FullName -Raw
  $content = $content.Replace("YOUR_DOCKERHUB_USER", $DockerHubUser)
  Set-Content -Path (Join-Path $Tmp $_.Name) -Value $content -Encoding utf8
}

kubectl apply -f $Tmp
Write-Host "Aplicado a partir de $Tmp"
