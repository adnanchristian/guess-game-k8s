# Guess Game — Kubernetes (k3d)

Aluno: **Adnan Christian**, matrícula **1693571**. GitHub e Docker Hub: `adnanchristian`.

Reimplementação da **Unidade I (Docker Compose)** em **Kubernetes**, usando **k3d** (Unidade 2).

Stack: **NGINX + React (estático)** → **Flask (backend)** → **Postgres 16**, com **HPA** no backend.

> Depois do deploy, o front fica em **http://localhost:8080** (mapeamento do NodePort **30080** no k3d).

O corretor **não precisa** fazer `docker build`. As imagens já estão públicas no Docker Hub:

| Imagem | Tag |
|--------|-----|
| `adnanchristian/guess-game-backend` | `1.0.0` |
| `adnanchristian/guess-game-frontend` | `1.0.0` |
| `postgres` | `16-alpine` |

Os manifests e o chart Helm já apontam para `adnanchristian/guess-game-backend:1.0.0` e `adnanchristian/guess-game-frontend:1.0.0`. Não é preciso editar YAML nem passar usuário na linha de comando.

## Pré-requisitos

- Docker Desktop (ou Engine) em execução
- [k3d](https://k3d.io/) e `kubectl`

Não é necessário Ingress Controller.

Helm 3 entra só na opção bônus de deploy, mais abaixo.

## Componentes instalados

| Componente | Objeto K8s | Função |
|------------|------------|--------|
| Namespace `guess-game` | Namespace | Isolamento |
| Postgres | Deployment + PVC + Service + Secret | Banco do jogo |
| Backend Flask | Deployment + Service | API `/health`, `/create`, `/guess/...` |
| **HPA backend** | HorizontalPodAutoscaler | Escala 2→6 pods por CPU (alvo 50%) |
| Frontend | Deployment + Service **NodePort 30080** | React + NGINX (proxy para `backend`) |
| metrics-server | Deployment em `kube-system` | Métricas de CPU usadas pelo HPA |
| Helm chart (bônus) | `k8s/charts/guess-game` | Mesmo stack via `helm upgrade --install` |

Detalhe extra: [`docs/componentes.md`](docs/componentes.md).

## 1) Imagens (corretor: pular)

As imagens já foram publicadas. Se quiser conferir:

```bash
docker pull adnanchristian/guess-game-backend:1.0.0
docker pull adnanchristian/guess-game-frontend:1.0.0
```

Republicar (somente o aluno, uma vez):

Bash:

```bash
cd guess-game-k8s
export DOCKERHUB_USER=adnanchristian
chmod +x scripts/build-and-push.sh
./scripts/build-and-push.sh
```

PowerShell:

```powershell
cd guess-game-k8s
$env:DOCKERHUB_USER = "adnanchristian"
.\scripts\build-and-push.ps1
```

Isso gera e envia `adnanchristian/guess-game-backend:1.0.0` e `adnanchristian/guess-game-frontend:1.0.0`.

## 2) Subir o cluster k3d

Rode na raiz do repositório. O caminho principal está em bash; o equivalente em PowerShell vem em seguida.

Bash:

```bash
k3d cluster create guess-game --agents 1 -p "8080:30080@server:0"
k3d kubeconfig merge guess-game --kubeconfig-switch-context
kubectl cluster-info
```

PowerShell:

```powershell
k3d cluster create guess-game --agents 1 -p "8080:30080@server:0"
k3d kubeconfig merge guess-game --kubeconfig-switch-context
kubectl cluster-info
```

No Windows, se o `kubectl` falhar com `host.docker.internal`, aponte o server para `127.0.0.1`:

```powershell
$server = kubectl config view --minify -o jsonpath="{.clusters[0].cluster.server}"
if ($server -match "host.docker.internal") {
  kubectl config set-cluster k3d-guess-game --server ($server -replace "host.docker.internal","127.0.0.1")
}
```

O k3d/k3s já traz o **metrics-server**, necessário para o HPA. Para conferir:

```bash
kubectl -n kube-system get deploy metrics-server
```

## 3) Deploy

O caminho principal é aplicar os manifests. Helm fica como opção bônus. Use **uma** das duas.

### Manifests (caminho principal)

```bash
kubectl apply -f k8s/manifests/
```

PowerShell: o mesmo comando.

```powershell
kubectl apply -f k8s/manifests/
```

### Helm (opção bônus)

Pré-requisito desta opção: **Helm 3**. O `values.yaml` do chart já tem `dockerHubUser: adnanchristian`, então não passe `--set`.

Bash:

```bash
helm upgrade --install guess-game ./k8s/charts/guess-game --wait --timeout 5m
```

PowerShell:

```powershell
helm upgrade --install guess-game .\k8s\charts\guess-game --wait --timeout 5m
```

### Conferir os pods

```bash
kubectl -n guess-game get pods
```

Os pods (`postgres`, 2× `backend`, `frontend`) devem ficar `Running`/`Ready`.

## 4) Acessar o front

- Navegador: **http://localhost:8080**
- Health da API (via NGINX do front): `http://localhost:8080/health`

Bash:

```bash
curl http://localhost:8080/health
curl -s -X POST http://localhost:8080/create -H "Content-Type: application/json" -d '{"password":"abc"}'
curl -s -X POST http://localhost:8080/guess/<GAME_ID> -H "Content-Type: application/json" -d '{"guess":"abc"}'
```

PowerShell:

```powershell
curl.exe http://localhost:8080/health
curl.exe -s -X POST http://localhost:8080/create -H "Content-Type: application/json" -d "{\"password\":\"abc\"}"
curl.exe -s -X POST http://localhost:8080/guess/<GAME_ID> -H "Content-Type: application/json" -d "{\"guess\":\"abc\"}"
```

### Alternativa sem NodePort (port-forward)

Bash:

```bash
kubectl -n guess-game port-forward svc/frontend 8080:80
```

PowerShell:

```powershell
kubectl -n guess-game port-forward svc/frontend 8080:80
```

Abra http://localhost:8080. Se a porta 8080 já estiver mapeada pelo k3d, use outra porta local, por exemplo `8081:80`.

## 5) Demonstrar o HPA

Bash:

```bash
kubectl -n guess-game get hpa
kubectl -n guess-game get deploy backend
```

Gere carga no `/health`:

```bash
kubectl -n guess-game run load --restart=Never --image=busybox:1.36 -- /bin/sh -c "while true; do wget -q -O- http://backend:5000/health >/dev/null; done"
```

Em outro terminal:

```bash
kubectl -n guess-game get hpa backend -w
kubectl -n guess-game get pods -l app=backend -w
```

Quando a CPU média passar do alvo (50%), o HPA sobe réplicas (até 6). Para encerrar a carga:

```bash
kubectl -n guess-game delete pod load
```

PowerShell (os `kubectl` de consulta são iguais; a carga usa aspas simples para o comando do busybox):

```powershell
kubectl -n guess-game get hpa
kubectl -n guess-game get deploy backend
kubectl -n guess-game run load --restart=Never --image=busybox:1.36 -- /bin/sh -c 'while true; do wget -q -O- http://backend:5000/health >/dev/null; done'
kubectl -n guess-game get hpa backend -w
kubectl -n guess-game get pods -l app=backend -w
kubectl -n guess-game delete pod load
```

## Parar / limpar

Bash:

```bash
helm uninstall guess-game
# ou, se aplicou os manifests: kubectl delete namespace guess-game

k3d cluster delete guess-game
```

PowerShell:

```powershell
helm uninstall guess-game
# ou, se aplicou os manifests: kubectl delete namespace guess-game

k3d cluster delete guess-game
```

## Estrutura

```
guess-game-k8s/
├── README.md
├── docs/componentes.md
├── backend/                 # Flask (Dockerfile da Unidade I)
├── frontend/
│   ├── Dockerfile.k8s       # React build + NGINX (proxy → backend)
│   └── nginx-k8s.conf
├── k8s/
│   ├── manifests/           # YAML: namespace, postgres, backend, HPA, frontend
│   └── charts/guess-game/   # Helm chart (bônus): Chart.yaml, values.yaml, templates/
└── scripts/
    ├── build-and-push.sh
    ├── build-and-push.ps1
    └── apply-manifests.ps1
```

Os objetos Kubernetes da aplicação estão em `k8s/` (manifests em `k8s/manifests/`, chart em `k8s/charts/guess-game/`).

## Notas

- Credenciais Postgres (`secretpass`) são de **laboratório**.
- Não é necessário Ingress Controller.
- A correção funciona só com este README e as imagens já publicadas no Docker Hub (`adnanchristian/guess-game-backend:1.0.0` e `adnanchristian/guess-game-frontend:1.0.0`).
