# ubuntu:24.04
FROM ubuntu@sha256:786a8b558f7be160c6c8c4a54f9a57274f3b4fb1491cf65146521ae77ff1dc54


ARG USERNAME=developer
ARG UID=10001
ARG GID=10001
# Build-time only — doesn't leak into the running container's environment
ARG DEBIAN_FRONTEND=noninteractive

ENV TZ=UTC

# Basic environment
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    sudo \
    zsh \
    openssh-client \
    gnupg \
    tini \
    locales \
    libatomic1 \
 && rm -rf /var/lib/apt/lists/*

# Locale
RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# GitHub CLI (official apt repository)
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
  && chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends gh \
  && rm -rf /var/lib/apt/lists/*

# Docker CLI (official apt repository, client only — no daemon)
RUN install -m 0755 -d /etc/apt/keyrings \
  && curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc \
  && chmod a+r /etc/apt/keyrings/docker.asc \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" > /etc/apt/sources.list.d/docker.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends docker-ce-cli docker-buildx-plugin docker-compose-plugin \
  && rm -rf /var/lib/apt/lists/*

# Chromium system dependencies (Ubuntu 24.04 list from `playwright install-deps chromium`)
# Installed at build time because the runtime container has no root/sudo; the browser
# itself is downloaded by the user with `npx playwright install chromium`
RUN apt-get update && apt-get install -y --no-install-recommends \
    libasound2t64 \
    libatk-bridge2.0-0t64 \
    libatk1.0-0t64 \
    libatspi2.0-0t64 \
    libcairo2 \
    libcups2t64 \
    libdbus-1-3 \
    libdrm2 \
    libgbm1 \
    libglib2.0-0t64 \
    libnspr4 \
    libnss3 \
    libpango-1.0-0 \
    libx11-6 \
    libxcb1 \
    libxcomposite1 \
    libxdamage1 \
    libxext6 \
    libxfixes3 \
    libxkbcommon0 \
    libxrandr2 \
    xvfb \
    fonts-noto-color-emoji \
    fonts-unifont \
    libfontconfig1 \
    libfreetype6 \
    xfonts-cyrillic \
    xfonts-scalable \
    fonts-liberation \
    fonts-ipafont-gothic \
    fonts-wqy-zenhei \
    fonts-tlwg-loma-otf \
    fonts-freefont-ttf \
 && rm -rf /var/lib/apt/lists/*

# Non-root user
RUN groupadd -g ${GID} ${USERNAME} \
  && useradd -m -u ${UID} -g ${GID} \
    -s /bin/zsh \
    ${USERNAME} \
  && usermod -aG sudo ${USERNAME} \
  && echo "${USERNAME} ALL=(ALL) NOPASSWD: /usr/bin/apt-get, /usr/bin/apt, /usr/bin/dpkg, /usr/bin/install, /usr/bin/tee" > /etc/sudoers.d/${USERNAME} \
  && chmod 440 /etc/sudoers.d/${USERNAME}

# Some basic hardening
RUN passwd -d ${USERNAME} \
  && chmod 700 /home/${USERNAME} \
  && echo 'umask 027' >> /etc/profile

USER ${USERNAME}
WORKDIR /home/${USERNAME}

# Claude Code
RUN curl -fsSL https://claude.ai/install.sh | bash

#
# Install dotfiles — pinned to a specific commit
#
ARG DOTFILES_REF=master
RUN git clone https://github.com/klemjul/dotfiles.git ~/.dotfiles \
  && cd ~/.dotfiles \
  && git checkout ${DOTFILES_REF} \
  && bash bootstrap.sh \
  && mise run install-tools \
  && mise run install-languages
COPY git/.gitconfig /home/${USERNAME}/.gitconfig

#
# Install global npm tools (including opencode, skills) reproducibly via lockfile
# (package.json + package-lock.json)
#
WORKDIR /home/${USERNAME}/.global-npm-tools
COPY --chown=${USERNAME}:${USERNAME} package.json package-lock.json ./
RUN mise x -- npm ci --omit=dev
RUN cd node_modules/opencode-ai && mise x -- node postinstall.mjs
ENV PATH="/home/${USERNAME}/.global-npm-tools/node_modules/.bin:/home/${USERNAME}/.local/bin:/home/${USERNAME}/.opencode/bin:${PATH}"
WORKDIR /home/${USERNAME}

#
# Global Skills
#
RUN mise x -- skills add https://github.com/mattpocock/skills \
  --skill writing-for-agents \
  --agent opencode \
  --global \
  --yes
#
# Global opencode configuration
#
COPY --chown=${USERNAME}:${USERNAME} opencode.json /home/${USERNAME}/.config/opencode/opencode.json

#
# Runtime configuration
#
ENV OPENCODE_SERVER_USERNAME=developer
ENV OPENCODE_PORT=4096
RUN echo 'export PATH="/home/'"${USERNAME}"'/.global-npm-tools/node_modules/.bin:/home/'"${USERNAME}"'/.local/bin:/home/'"${USERNAME}"'/.opencode/bin:$PATH"' >> /home/${USERNAME}/.zshrc


# in case of opencode web is used
EXPOSE 4096

COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh


ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/docker-entrypoint.sh"]
CMD ["/bin/zsh"]