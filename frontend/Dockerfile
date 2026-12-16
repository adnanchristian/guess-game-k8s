# Frontend React — build com Node 18; artefato estático para o NGINX servir.
# Bump: altere NODE_VERSION (build-arg) ou a tag da imagem no docker-compose.
ARG NODE_VERSION=18
FROM node:${NODE_VERSION}-alpine AS build

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .

# URL vazia => fetch relativo (mesmo origin via NGINX em :80). Sem mudança no código React.
ARG REACT_APP_BACKEND_URL=
ENV REACT_APP_BACKEND_URL=${REACT_APP_BACKEND_URL}

RUN npm run build

# Imagem leve só com os arquivos estáticos (o serviço NGINX do compose os publica).
FROM alpine:3.20
COPY --from=build /app/build /usr/share/nginx/html
# One-shot: copia o build para o volume nomeado montado em /export
CMD ["sh", "-c", "cp -a /usr/share/nginx/html/. /export/ && echo 'frontend static exported'"]
