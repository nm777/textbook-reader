# syntax=docker/dockerfile:1

FROM ghcr.io/astral-sh/uv:0.9.28@sha256:59240a65d6b57e6c507429b45f01b8f2c7c0bbeee0fb697c41a39c6a8e3a4cfb AS uv

FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_PROJECT_ENVIRONMENT=/opt/venv \
    UV_LINK_MODE=copy \
    PATH="/opt/venv/bin:$PATH" \
    PADDLE_DEVICE=cpu \
    PADDLE_PDX_CACHE_HOME=/home/reader/.cache/paddlex \
    HF_HOME=/home/reader/.cache/huggingface \
    RECORDINGS_DIR=/home/reader/recordings

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        espeak-ng \
        libgl1 \
        libglib2.0-0 \
        libgomp1 \
        libsndfile1 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY pyproject.toml uv.lock ./
RUN --mount=from=uv,source=/uv,target=/bin/uv \
    --mount=type=cache,target=/root/.cache/uv \
    uv sync --locked --only-group build --no-python-downloads \
    && uv sync --locked --no-dev --group build --no-install-project --no-python-downloads --no-build-isolation
RUN useradd --create-home --uid 10001 reader \
    && mkdir -p /home/reader/.cache /home/reader/recordings \
    && chown -R reader:reader /home/reader

COPY reader/ reader/
COPY scripts/self_check.py scripts/self_check.py
RUN python scripts/self_check.py

USER reader

EXPOSE 8000

CMD ["python", "-m", "uvicorn", "reader.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "1"]
