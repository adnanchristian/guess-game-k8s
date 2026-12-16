# Descrição dos componentes

## Aplicação

Jogo **Guess Game** (Flask + React), empacotado na Unidade I com Docker Compose (NGINX, 2 backends, Postgres). Nesta entrega, o balanceamento deixa de ser “duas services fixas no Compose” e passa a ser **Service Kubernetes + várias réplicas do Deployment `backend`**, com **HPA**.

## Cluster (k3d)

- **k3d**: cria um cluster Kubernetes (k3s) em containers Docker.
- Porta publicada: host `8080` → NodePort `30080` do Service `frontend`.
- **metrics-server** (kube-system): métricas de CPU/memória usadas pelo HPA.

## Workloads

| Nome | Tipo | Detalhe |
|------|------|---------|
| `postgres` | Deployment + PVC | Dados em volume persistente |
| `backend` | Deployment | Imagem Hub do aluno; env `FLASK_DB_*` |
| `backend` | HPA | min 2 / max 6 / CPU 50% |
| `frontend` | Deployment | NGINX serve React e faz proxy `/health`, `/create`, `/guess/` → Service `backend` |

## Rede

- `postgres` / `backend`: ClusterIP (só dentro do cluster).
- `frontend`: **NodePort 30080** (acesso externo sem Ingress).
- Fallback documentado: `kubectl port-forward`.
