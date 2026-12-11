# syntax=docker/dockerfile:1
# Base image is pulled through JFrog Artifactory (alpha-docker-virtual -> Docker Hub remote).
# Override with: --build-arg BASE_IMAGE=<jfrog-host>/alpha-docker-virtual/python:3.11-alpine
ARG BASE_IMAGE=python:3.11-alpine

# ---------- builder: compile/install python dependencies ----------
FROM ${BASE_IMAGE} AS builder

ENV PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1

RUN apk add --no-cache build-base postgresql-dev libffi-dev zlib-dev freetype-dev libjpeg-turbo-dev

WORKDIR /build
COPY requirements.txt .

# Optional build secret `pip_index_url` makes pip resolve through Artifactory (alpha-pypi-virtual)
# instead of PyPI, without leaving credentials in the image layers.
RUN --mount=type=secret,id=pip_index_url,required=false \
    if [ -s /run/secrets/pip_index_url ]; then export PIP_INDEX_URL="$(cat /run/secrets/pip_index_url)"; fi; \
    pip install --prefix=/install -r requirements.txt gunicorn

# ---------- runtime ----------
FROM ${BASE_IMAGE}

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apk add --no-cache libpq libjpeg-turbo freetype zlib \
    && addgroup -S app && adduser -S -G app app

COPY --from=builder /install /usr/local

RUN mkdir /app && chown app:app /app
WORKDIR /app
COPY --chown=app:app . /app/

USER app
RUN python manage.py migrate --noinput

EXPOSE 8000
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "6", "pygoat.wsgi"]
