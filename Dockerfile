# syntax=docker/dockerfile:1

# ---------- Etapa 1: build (compiladores y headers solo acá) ----------
FROM python:3.15-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
        gcc \
        swig \
        libpq-dev \
        libssl-dev \
        libxml2-dev \
        libxslt1-dev \
        zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH" \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

COPY requirements.txt /tmp/requirements.txt
RUN pip install --upgrade pip && pip install -r /tmp/requirements.txt

# Módulos propios: se instalan todos en UNA sola llamada a pip, así pip
# resuelve las dependencias entre módulos locales. Si alguno falla, falla el build.
COPY ./modules /tmp/modules
COPY ./modules_ar /tmp/modules_ar
RUN set -eu; \
    dirs=""; \
    for d in /tmp/modules/*/ /tmp/modules_ar/*/; do \
        if [ -f "$d/setup.py" ] || [ -f "$d/pyproject.toml" ]; then dirs="$dirs $d"; \
        elif [ -d "$d" ]; then echo "Saltando $d: no tiene setup.py ni pyproject.toml"; fi; \
    done; \
    if [ -n "$dirs" ]; then echo "Instalando:$dirs"; pip install $dirs; \
    else echo "No hay módulos locales para instalar"; fi

# ---------- Etapa 2: runtime (solo librerías de ejecución) ----------
FROM python:3.15-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
        libpq5 \
        libxml2 \
        libxslt1.1 \
        libmagic1 \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --system --gid 1000 trytond \
    && useradd --system --uid 1000 --gid trytond --home-dir /var/lib/trytond trytond \
    && mkdir -p /var/lib/trytond \
    && chown trytond:trytond /var/lib/trytond

COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    TRYTOND_CONFIG=/etc/trytond.conf

WORKDIR /app
COPY ./ejecutables/gunicorn.conf.py ./ejecutables/trytond-app.py ./ejecutables/trytond-init.sh ./

USER trytond
EXPOSE 8000

CMD ["gunicorn", "trytond-app", "-c", "gunicorn.conf.py"]
