FROM python:3.12.11-slim-trixie@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016

#脆弱性のあるzlib1gの修正版
#「最新の修正版に上げる」目的と矛盾するため、DL3008は許容
#hadolint ignore=DL3008
RUN apt-get update \
    && apt-get install -y --no-install-recommends --only-upgrade zlib1g libzstd1 libssl3t64 openssl openssl-provider-legacy \
    && rm -rf /var/lib/apt/lists/*

ARG APP_USER=user
ARG GROUPNAME=user
ARG UID=1000
ARG GID=1000
RUN groupadd -g ${GID} ${GROUPNAME} \
    && useradd -l -u ${UID} -g ${GROUPNAME} -m ${APP_USER}

COPY --from=ghcr.io/astral-sh/uv:0.13.8 /uv /bin/uv

WORKDIR /app

COPY pyproject.toml uv.lock .python-version ./

RUN uv sync --locked --no-dev --no-install-project

COPY main.py .

ENV PATH="/app/.venv/bin:$PATH"

USER ${UID}:${GID}

CMD ["fastapi", "run", "main.py", "--host", "0.0.0.0", "--port", "8000"]