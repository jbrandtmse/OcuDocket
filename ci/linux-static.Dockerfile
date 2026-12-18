# The image of ci/linux-static.sh: the userland of GitHub's ubuntu-24.04 runner, for the `static` job of .github/workflows/ci.yml.
# The base is Ubuntu 24.04 pinned by digest. Node is exactly the `node-version` of ci.yml, downloaded from nodejs.org and checked
# against the SHA-256 of its tarball before it is unpacked (the same two sums as nodejs.org's SHASUMS256.txt for that version). Ruby,
# Python 3 and git are the job's tools; the Docker CLI with the compose plugin is there for the tests that read compose files, and
# no daemon runs in the container. Most of the shared libraries of Chromium are installed here; `npx playwright install --with-deps
# chromium` still refreshes apt's package lists and installs what its own list adds, so the web-install step needs the network.
FROM ubuntu:24.04@sha256:68ee22004a9109b44973313b02ff7b1de250f1de0f5ecb628d73f579aaff33ac

ARG NODE_VERSION=26.13.1
ARG NODE_SHA256_X64=5c063e46bab0fbc1c17cc445d7ff129cbdcd0471be6ed83b6ab864f8143bc864
ARG NODE_SHA256_ARM64=89e1853138db51e8b82d3e98ba9c0d3f2956a28e5e55ea1b7e12d25aae92d5dd

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl xz-utils libatomic1 sudo git ruby python3 docker.io docker-compose-v2 \
      libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 libcairo2 libcups2t64 libdbus-1-3 libdrm2 libgbm1 \
      libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 \
      libxrandr2 fonts-liberation fonts-noto-color-emoji fonts-ipafont-gothic fonts-wqy-zenhei fonts-tlwg-loma-otf fonts-freefont-ttf \
 && rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    case "$(dpkg --print-architecture)" in amd64) kind=x64; sum="$NODE_SHA256_X64" ;; arm64) kind=arm64; sum="$NODE_SHA256_ARM64" ;; *) echo "no Node for this architecture" >&2; exit 1 ;; esac; \
    curl -fsSL -o /tmp/node.tar.xz "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${kind}.tar.xz"; \
    echo "${sum}  /tmp/node.tar.xz" | sha256sum -c -; \
    tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1; \
    rm /tmp/node.tar.xz; \
    node --version

# The job's user: GitHub's runner is not root, and has sudo without a password, which `playwright install --with-deps` uses.
RUN useradd --create-home --uid 1001 --shell /bin/bash runner \
 && echo 'runner ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/runner \
 && chmod 0440 /etc/sudoers.d/runner \
 && install -d -o runner -g runner /work /cache

USER runner
WORKDIR /work
