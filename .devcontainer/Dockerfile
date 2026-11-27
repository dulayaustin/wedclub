# Make sure RUBY_VERSION matches the Ruby version in .ruby-version
ARG RUBY_VERSION=4.0.10
FROM ghcr.io/rails/devcontainer/images/ruby:$RUBY_VERSION

# Ensure binding is always 0.0.0.0
# Binds the server to all IP addresses of the container, so it can be accessed from outside the container.
ENV BINDING="0.0.0.0"

USER root
# Install Node.js and Chromium (for Playwright on ARM64)
RUN curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - \
    && apt-get install -y nodejs chromium

# Point Playwright to the system Chromium (required on ARM64 — no Google Chrome binary available)
ENV PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH=/usr/bin/chromium

# Install Mailpit — the local SMTP catcher used in development (see Procfile.dev
# and config/environments/development.rb). Auto-detects arch, installs to /usr/local/bin.
RUN curl -fsSL https://raw.githubusercontent.com/axllent/mailpit/develop/install.sh | bash

USER vscode
# Install Claude Code as vscode user so auto-updates work (user owns the prefix)
ENV NPM_CONFIG_PREFIX=/home/vscode/.npm-global
ENV PATH=/home/vscode/.npm-global/bin:$PATH
RUN npm install -g @anthropic-ai/claude-code@latest
