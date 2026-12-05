
# Roomboy — ambiente base de desenvolvimento
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

# Ferramentas básicas, Git e compilação C/C++.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    openssh-client \
    build-essential \
    cmake \
    gdb \
    sqlite3 \
    libsqlite3-dev \
    python3 \
    python3-pip \
    python3-venv \
    python3-dev \
    procps \
    unzip \
    xz-utils \
    && rm -rf /var/lib/apt/lists/*

# Instala Node.js 24.x.
RUN curl -fsSL https://deb.nodesource.com/setup_24.x -o /tmp/nodesource_setup.sh \
    && bash /tmp/nodesource_setup.sh \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -f /tmp/nodesource_setup.sh \
    && rm -rf /var/lib/apt/lists/*

# Install REA and Codex CLI
RUN npm install --global rea-agents @openai/codex typescript

# Install Rust and Cargo using rustup.
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
ENV PATH="/root/.cargo/bin:${PATH}"

# --- Ghidra 12.1.4 (com a extensão TMS34010) --------------------------------
# Versões e hashes fixos para que a imagem seja reproduzível.
ARG JDK_URL=https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jdk_x64_linux_hotspot_21.0.13.1_2.tar.gz
ARG JDK_SHA256=bb8a93f9ae6e7a693b2b721e85dbeff26ae1a77447985a8d7afcdd9c7cf6222e
ARG GHIDRA_URL=https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.1.4_build/ghidra_12.1.4_PUBLIC_20260921.zip
ARG GHIDRA_SHA256=ddac49f903da9d5bac833e5cc79395098b9c33cfd3279be5f31bd00387d2d4db
ARG TMS34010_EXT_URL=https://github.com/aleph-void/AV-Ghidra-SLEIGH-TI-TMS34010/releases/download/ghidra-rare-v1.1.0/ghidra_12.1.4_PUBLIC_20261025_TMS34010.zip
ARG TMS34010_EXT_SHA256=ec11f1915494598473334403d4e2ecb6c098cf508c1c33a365903a6a80f00b68

RUN set -eux; \
    curl -fsSL "$JDK_URL" -o /tmp/jdk.tar.gz; \
    echo "$JDK_SHA256  /tmp/jdk.tar.gz" | sha256sum -c -; \
    mkdir -p /opt/jdk-21; \
    tar -xzf /tmp/jdk.tar.gz -C /opt/jdk-21 --strip-components=1; \
    rm -f /tmp/jdk.tar.gz; \
    curl -fsSL "$GHIDRA_URL" -o /tmp/ghidra.zip; \
    echo "$GHIDRA_SHA256  /tmp/ghidra.zip" | sha256sum -c -; \
    unzip -q /tmp/ghidra.zip -d /opt; \
    mv /opt/ghidra_12.1.4_PUBLIC /opt/ghidra; \
    rm -f /tmp/ghidra.zip; \
    curl -fsSL "$TMS34010_EXT_URL" -o /tmp/tms34010.zip; \
    echo "$TMS34010_EXT_SHA256  /tmp/tms34010.zip" | sha256sum -c -; \
    unzip -q /tmp/tms34010.zip -d /opt/ghidra/Ghidra/Extensions; \
    rm -f /tmp/tms34010.zip; \
    printf '#!/bin/sh\nexec /opt/ghidra/ghidraRun "$@"\n' > /usr/local/bin/ghidra; \
    printf '#!/bin/sh\nexec /opt/ghidra/support/analyzeHeadless "$@"\n' > /usr/local/bin/analyzeHeadless; \
    chmod +x /usr/local/bin/ghidra /usr/local/bin/analyzeHeadless

ENV JAVA_HOME=/opt/jdk-21
ENV GHIDRA_INSTALL_DIR=/opt/ghidra
ENV PATH="/opt/jdk-21/bin:/opt/ghidra:/opt/ghidra/support:${PATH}"

# Configure REA integration for Codex
RUN rea setup --yes --client codex

WORKDIR /workspace

# Directory for host-mounted projects
RUN mkdir -p /workspace/project

CMD ["/bin/bash"]
