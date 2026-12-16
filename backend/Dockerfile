# Backend Flask — Python 3.12
# Bump a versão alterando a tag da imagem base (build-arg PYTHON_VERSION) ou a tag da imagem gerada no compose.
ARG PYTHON_VERSION=3.12
FROM python:${PYTHON_VERSION}-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    FLASK_APP=run.py

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .
RUN chmod +x /app/docker-entrypoint.sh

EXPOSE 5000

# Mesmo padrão do start-backend.sh (sem alterar a lógica da app).
# --no-reload: adequado para container (1 processo PID 1).
ENTRYPOINT ["/app/docker-entrypoint.sh"]
CMD ["flask", "run", "--host=0.0.0.0", "--port=5000", "--no-debugger", "--no-reload"]
