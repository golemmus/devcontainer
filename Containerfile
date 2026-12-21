FROM fedora:latest

LABEL org.golemmus.sandbox="true"

# Versions of software dependencies
ARG TLA_VERSION=v1.7.4

# Prerequisites for the GitHub CLI repository.
RUN --mount=type=cache,id=dnf,target=/var/cache/dnf \
    --mount=type=cache,id=libdnf5,target=/var/cache/libdnf5 \
    dnf install -y 'dnf-command(config-manager)'
RUN --mount=type=cache,id=dnf,target=/var/cache/dnf \
    --mount=type=cache,id=libdnf5,target=/var/cache/libdnf5 \
    dnf config-manager addrepo --from-repofile=https://cli.github.com/packages/rpm/gh-cli.repo

# Install latest Golang, Node.js, npm, git, and system utils
# Mount volumes to cache for dnf packages download.
RUN --mount=type=cache,id=dnf,target=/var/cache/dnf \
    --mount=type=cache,id=libdnf5,target=/var/cache/libdnf5 \
    dnf update -y && \
    dnf install -y --setopt=install_weak_deps=False \
    # Golang development
    golang \
    # Node JS development
    nodejs \
    npm \
    # PHP development
    php-cli \
    php-mbstring \
    php-pdo \
    php-pecl-zip \
    php-xml \
    # Rust development
    cargo \
    # Python development
    uv \
    # Fonts
    dejavu-sans-fonts \
    google-noto-emoji-fonts \
    google-noto-emoji-color-fonts \
    google-noto-sans-cjk-fonts \
    google-noto-sans-cjk-vf-fonts \
    # Basic development tools
    diffutils \
    gh \
    git \
    git-lfs \
    helix \
    jq \
    lsof \
    ripgrep \
    socat \
    sqlite3 \
    vim \
    which \
    # For TLA+ verification
    java-25-openjdk-headless \
    ca-certificates \
    # Notifications / host communication
    libnotify \
    at-spi2-atk \
    # Chromium
    ncurses-term \
    cups-libs \
    chromium-headless \
    # Container
    aardvark-dns \
    fuse-overlayfs \
    iptables \
    netavark \
    nftables \
    podman \
    podman-docker \
    podman-compose \
    slirp4netns \
    && \
    dnf clean all

# Install Go language server (gopls)
# Using GOBIN to place it in a system-wide accessible path

ENV GOBIN=/usr/local/bin
RUN go install golang.org/x/tools/gopls@latest

# Install golangci-lint
RUN curl -sSfL https://golangci-lint.run/install.sh | sh -s -- -b $(go env GOPATH)/bin v2.12.2
RUN ln -s $(go env GOPATH)/bin/golangci-lint /usr/local/bin

# Install JS/TS language server and agent-browser
RUN npm install -g typescript typescript-language-server agent-browser

# Install agent-browser's browser binary
RUN agent-browser install

# Install TLA+ verification tools
RUN mkdir -p /opt/tlaplus \
    && curl -fsSL -o /opt/tlaplus/tla2tools.jar \
        "https://github.com/tlaplus/tlaplus/releases/download/${TLA_VERSION}/tla2tools.jar" \
    && printf '#!/bin/sh\nexec java -XX:+UseParallelGC -cp /opt/tlaplus/tla2tools.jar tlc2.TLC "$@"\n' > /usr/local/bin/tlc \
    && printf '#!/bin/sh\nexec java -cp /opt/tlaplus/tla2tools.jar tla2sany.SANY "$@"\n' > /usr/local/bin/sany \
    && printf '#!/bin/sh\nexec java -cp /opt/tlaplus/tla2tools.jar pcal.trans "$@"\n' > /usr/local/bin/pcal \
    && printf '#!/bin/sh\nexec java -cp /opt/tlaplus/tla2tools.jar tla2tex.TLA "$@"\n' > /usr/local/bin/tla2tex \
    && chmod +x /usr/local/bin/tlc /usr/local/bin/sany /usr/local/bin/pcal /usr/local/bin/tla2tex

# Setup composer (PHP)
RUN echo "$(curl -sS https://composer.github.io/installer.sig)  composer-setup.php" > checksums.txt
RUN curl -s -o composer-setup.php https://getcomposer.org/installer
RUN sha384sum --check checksums.txt
RUN php composer-setup.php --install-dir="/usr/local/bin" --filename="composer"
RUN rm -f checksums.txt composer-setup.php

# Configure guest Podman for nested rootless execution via containers.conf.d drop-in.
COPY share/containers/containers.conf.d/99-sandbox.conf /etc/containers/containers.conf.d/99-sandbox.conf
RUN chmod 0644 /etc/containers/containers.conf.d/99-sandbox.conf

CMD ["/bin/bash"]
