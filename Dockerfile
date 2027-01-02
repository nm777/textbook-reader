# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

FROM ghcr.io/astral-sh/uv:0.14.0@sha256:63f073253f2826c7776cfd6072c08003422c4ada0ed87c7edc734ad2358f2c7f AS uv

FROM python:3.12-slim-bookworm@sha256:632b142d1919e68b62ff253ce73cec78dc0ea7ae7809f096f50e36311ac3d0b2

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
