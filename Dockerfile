# syntax=docker/dockerfile:1

FROM dhi.io/golang:1.26-debian13-dev@sha256:b13ebe5100d21e766eccbfb302f88f2e59f0542a5462dcaa83f4c8f545da7746 AS builder

RUN export DEBIAN_FRONTEND=noninteractive && \
    apt-get update && \
    apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" upgrade -y --no-install-recommends && \
    apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" install -y --no-install-recommends git ca-certificates && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download

COPY cmd/ ./cmd/
COPY internal/ ./internal/

ARG VERSION=dev
ARG COMMIT=unknown
ARG COMMIT_FULL=unknown
ARG GOFIPS140=off
RUN CGO_ENABLED=0 GOFIPS140=${GOFIPS140} go build \
      -ldflags="-s -w -X 'main.Version=${VERSION}' -X 'main.Commit=${COMMIT}' -X 'main.CommitFull=${COMMIT_FULL}'" \
      -o /out/ai-mr-comment ./cmd/ai-mr-comment

FROM dhi.io/debian-base:trixie-debian13-dev@sha256:7d37f8cfc051402c1b40445b48f44f0b1886bcc52f80c4c6d30531d39becdc19

ARG VERSION=dev
ARG COMMIT_FULL=unknown
ARG CREATED=""

LABEL org.opencontainers.image.title="ai-mr-comment" \
      org.opencontainers.image.description="AI-powered MR/PR comment and commit message generator for git diffs" \
      org.opencontainers.image.url="https://github.com/pbsladek/ai-mr-comment" \
      org.opencontainers.image.source="https://github.com/pbsladek/ai-mr-comment" \
      org.opencontainers.image.documentation="https://github.com/pbsladek/ai-mr-comment#readme" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.vendor="pbsladek" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${COMMIT_FULL}" \
      org.opencontainers.image.created="${CREATED}" \
      org.opencontainers.image.base.name="dhi.io/debian-base:trixie-debian13-dev"

RUN export DEBIAN_FRONTEND=noninteractive && \
    apt-get update && \
    apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" upgrade -y --no-install-recommends && \
    apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" install -y --no-install-recommends git ca-certificates && \
    rm -rf /var/lib/apt/lists/* && \
    sed -i '/^nonroot:/d' /etc/passwd && \
    sed -i '/^nonroot:/d' /etc/group && \
    printf 'ai-mr-comment:x:65532:65532::/home/nonroot:/bin/sh\n' >> /etc/passwd && \
    printf 'ai-mr-comment:x:65532:\n' >> /etc/group

COPY --from=builder /out/ai-mr-comment /usr/local/bin/ai-mr-comment

ENV HOME=/tmp
USER ai-mr-comment

ENTRYPOINT ["ai-mr-comment"]
CMD ["--help"]
