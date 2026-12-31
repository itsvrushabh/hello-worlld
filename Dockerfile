# syntax=docker/dockerfile:1

ARG UBUNTU_VERSION=24.04

FROM ubuntu:${UBUNTU_VERSION} AS blood-toolchain
ARG BLOOD_VERSION=0.0.28
ENV DEBIAN_FRONTEND=noninteractive
ENV PATH="/root/.blood/bin:${PATH}"

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    clang \
    curl \
    lld \
    libc6-dev \
    tar \
    gzip \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh -o /tmp/install.sh \
    && sh /tmp/install.sh --version "${BLOOD_VERSION}" \
    && rm -f /tmp/install.sh \
    && blood --version

WORKDIR /app

FROM blood-toolchain AS builder
COPY package.blood main.blood ./
COPY examples ./examples
RUN blood check && blood lint && blood test && blood build hello_web.main -o /app/server

FROM builder AS test
ENV XDG_CACHE_HOME=/tmp/blood-cache
CMD ["blood", "test"]

FROM ubuntu:${UBUNTU_VERSION} AS runtime
ENV DEBIAN_FRONTEND=noninteractive
ENV PORT=8080

RUN useradd --system --no-create-home --shell /usr/sbin/nologin app

WORKDIR /app
COPY --from=builder /app/server /app/server

USER app
EXPOSE 8080

HEALTHCHECK --interval=15s --timeout=3s --start-period=3s --retries=3 \
    CMD ["bash", "-c", "exec 3<>/dev/tcp/127.0.0.1/${PORT:-8080} && printf 'GET /health HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n' >&3 && grep -q '200 OK' <&3"]

ENTRYPOINT ["/app/server"]
