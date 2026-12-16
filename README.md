# Guess Game — Kubernetes (k3d)

Reimplementação da **Unidade I (Docker Compose)** em **Kubernetes**, usando **k3d**.

Stack: **NGINX + React (estático)** → **Flask (backend)** → **Postgres 16**, com **HPA** no backend.

> Após o deploy: front em **http://localhost:8080** (mapeamento NodePort do k3d).

## Pré-requisitos

- Docker Desktop (ou Engine) rodando
- [k3d](https://k3d.io/) e `kubectl`
- Conta no [Docker Hub](https://hub.docker.com/) **com as imagens já publicadas** (o corretor **não** precisa dar `docker build`)

### Como ver seu username no Docker Hub

1. Abra https://hub.docker.com/ e faça login  
2. No canto superior direito, clique no avatar  
3. O **username** aparece abaixo do nome (ex.: `seuusuario`) — é o que vai nas imagens `seuusuario/guess-game-backend:1.0.0`  
4. Alternativa: https://hub.docker.com/settings/general → **Username**

## Componentes instalados

| Componente | Objeto K8s | Função |
|------------|------------|--------|
| Namespace `guess-game` | Namespace | Isolamento |
| Postgres | Deployment + PVC + Service + Secret | Banco do jogo |
| Backend Flask | Deployment + Service | API `/health`, `/create`, `/guess/...` |
| **HPA backend** | HorizontalPodAutoscaler | Escala 2→6 pods por CPU |
| Frontend | Deployment + Service **NodePort 30080** | React + NGINX (proxy para `backend`) |

Imagens oficiais: `postgres:16-alpine`.  
Imagens do aluno (Docker Hub): `DOCKERHUB_USER/guess-game-backend:1.0.0` e `.../guess-game-frontend:1.0.0`.

## 1) Publicar imagens (aluno — uma vez)

```powershell
cd guess-game-k8s
$env:DOCKERHUB_USER = "SEU_USERNAME_DOCKERHUB"   # ex. adnanchristian
.\scripts\build-and-push.ps1
```

Isso gera e envia:

- `SEU_USERNAME/guess-game-backend:1.0.0`
- `SEU_USERNAME/guess-game-frontend:1.0.0`

## 2) Subir o cluster k3d

```powershell
# Cluster com porta do host 8080 → NodePort 30080 do frontend
k3d cluster create guess-game `
  --agents 1 `
  -p "8080:30080@server:0"

# Windows: se kubectl falhar com host.docker.internal, use 127.0.0.1
k3d kubeconfig merge guess-game --kubeconfig-switch-context
# (se necessário) edite o server do kubeconfig para https://127.0.0.1:<porta>

kubectl cluster-info
```

> k3d/k3s já traz **metrics-server** na maioria das versões (necessário para HPA). Confira: `kubectl -n kube-system get deploy metrics-server`.

## 3) Deploy

### Opção A — Helm (recomendado / bônus)

```powershell
helm upgrade --install guess-game .\k8s\charts\guess-game `
  --set dockerHubUser=SEU_USERNAME_DOCKERHUB `
  --wait --timeout 5m
```

### Opção B — Manifests puros

```powershell
.\scripts\apply-manifests.ps1 -DockerHubUser SEU_USERNAME_DOCKERHUB
# ou: edite YOUR_DOCKERHUB_USER em k8s/manifests/*.yaml e
# kubectl apply -f k8s/manifests/
```

Aguarde os pods:

```powershell
kubectl -n guess-game get pods -w
```

## 4) Acessar o front

- Navegador: **http://localhost:8080**
- Health da API (via NGINX do front): `curl http://localhost:8080/health`

### Alternativa sem NodePort (port-forward)

```powershell
kubectl -n guess-game port-forward svc/frontend 8080:80
# abra http://localhost:8080
```

## 5) Demonstrar o HPA

```powershell
kubectl -n guess-game get hpa
kubectl -n guess-game get deploy backend

# Gere carga no /health (ajuste se necessário)
kubectl -n guess-game run load --rm -it --restart=Never --image=busybox:1.36 -- /bin/sh -c `
  "while true; do wget -q -O- http://backend:5000/health >/dev/null; done"

# Em outro terminal:
kubectl -n guess-game get hpa backend -w
kubectl -n guess-game get pods -l app=backend -w
```

Quando a CPU média passar do alvo (50%), o HPA sobe réplicas (até 6).

## Parar / limpar

```powershell
helm uninstall guess-game   # se usou Helm
# ou: kubectl delete namespace guess-game

k3d cluster delete guess-game
```

## Estrutura

```
guess-game-k8s/
├── README.md
├── backend/                 # Flask (Dockerfile da Unidade I)
├── frontend/
│   ├── Dockerfile.k8s       # React build + NGINX (proxy → backend)
│   └── nginx-k8s.conf
├── k8s/
│   ├── manifests/           # YAML puros
│   └── charts/guess-game/   # Helm Chart (bônus)
└── scripts/
    ├── build-and-push.ps1
    └── apply-manifests.ps1
```

## Notas

- Credenciais Postgres (`secretpass`) são de **laboratório** — não use em produção.
- Não é necessário Ingress Controller.
- Correção deve funcionar **só com este README** + imagens já no Docker Hub.
