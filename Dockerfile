# syntax=docker/dockerfile:1

ARG UBUNTU_VERSION=24.04

FROM ubuntu:${UBUNTU_VERSION} AS blood-toolchain
ARG BLOOD_VERSION=0.0.28
ENV DEBIAN_FRONTEND=noninteractive
ENV PATH="/root/.blood/bin:${PATH}"

RUN apt-get update && apt-get upgrade -y --no-install-recommends \
    && apt-get install -y --no-install-recommends \
    ca-certificates \
    clang \
    curl \
    lld \
    libc6-dev \
    tar \
    gzip \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v${BLOOD_VERSION}/tools/install/install.sh" -o /tmp/install.sh \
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

FROM blood-toolchain AS rootfs
COPY --from=builder /app/server /rootfs/app/server
RUN set -eu; \
    ldd /rootfs/app/server | awk ' \
      /=> \// { print $3 } \
      /^\t\// { print $1 } \
    ' | sort -u | while read -r lib; do \
      dest="/rootfs${lib}"; \
      mkdir -p "$(dirname "$dest")"; \
      cp -L "$lib" "$dest"; \
    done

FROM scratch AS runtime
ENV PORT=8080

COPY --from=rootfs /rootfs /

USER 65532:65532
EXPOSE 8080

HEALTHCHECK --interval=15s --timeout=3s --start-period=3s --retries=3 \
    CMD ["/app/server", "--healthcheck"]

ENTRYPOINT ["/app/server"]
