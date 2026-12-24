FROM node:24 AS builder

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

COPY /.  .
RUN npm run build-ts
RUN npm prune --omit=dev

FROM node:24.24.0-trixie-slim

RUN groupadd -r devtron && useradd -r -g devtron devtron

ENV TINI_VERSION=v0.18.0
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y wget && \
    arch=$(arch | sed s/aarch64/arm64/ | sed s/x86_64/amd64/) && echo $arch && \
    wget https://github.com/krallin/tini/releases/download/${TINI_VERSION}/tini-${arch} -O /tini && \
    chmod +x /tini && \
    apt-get purge -y wget && \
    apt-get autoremove -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*
ENTRYPOINT ["/tini", "--"]

WORKDIR /app
COPY --from=builder --chown=devtron:devtron /app/dist/ ./
COPY --from=builder --chown=devtron:devtron /app/node_modules ./node_modules
COPY --from=builder --chown=devtron:devtron /app/config/ ./config/
COPY --from=builder --chown=devtron:devtron /app/src/templates/ ./templates/

RUN rm -rf /usr/local/lib/node_modules/npm \
    /usr/local/bin/npm \
    /usr/local/bin/npx

USER devtron

CMD ["node","server.js"]
