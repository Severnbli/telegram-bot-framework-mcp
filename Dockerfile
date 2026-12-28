FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# TelegramBotBase 8.0.0 (upstream tag v8.0.0)
ARG TGBOTBASE_REF=5952b7a3955c814ebb63557d0c181288e66464d9
ARG TGBOTBASE_NUGET_VERSION=8.0.0
RUN git clone https://github.com/MajMcCloud/TelegramBotFramework /data/repo \
    && git -C /data/repo checkout --detach ${TGBOTBASE_REF}

WORKDIR /app
COPY knowledge /data/knowledge
COPY pyproject.toml README.md ./
COPY src ./src
RUN pip install --no-cache-dir .

# Run as an unprivileged user; the cloned source stays owned by root (read-only for the app)
RUN useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin mcp \
    && git config --system --add safe.directory /data/repo
USER mcp

ENV PYTHONUNBUFFERED=1 TGBOTBASE_DIR=/data/repo TGBOTBASE_GUIDE=/data/knowledge/SKILL.md TGBOTBASE_NUGET_VERSION=${TGBOTBASE_NUGET_VERSION}
ENTRYPOINT ["telegram-bot-framework-mcp"]
