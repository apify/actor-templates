# mise (https://mise.jdx.dev) installs the tools listed in mise.toml.
# The image is pinned by digest; Renovate updates the tag and digest together.
FROM jdxcode/mise:2026.12.6@sha256:69dd5e24afd791466468353c293028f47ec9e6cf198f27924285c539db8d01ee AS mise

# Specify the base Docker image. Any image works; Apify CLI and the other tools come from mise.toml.
FROM alpine:3.25@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc

# Install system dependencies
# libstdc++ and libgcc are needed by the standalone Apify CLI binary
RUN apk add --no-cache jq bash libstdc++ libgcc

WORKDIR /usr/src/app

# Install the tools listed in mise.toml. Add a tool with e.g. `mise use github:someuser/repository@1.2.3`;
# mise verifies release checksums and GitHub attestations where available.
COPY --from=mise /usr/local/bin/mise /usr/local/bin/mise
ENV MISE_DATA_DIR=/opt/mise MISE_TRUSTED_CONFIG_PATHS=/usr/src/app PATH="/opt/mise/shims:$PATH"
COPY mise.toml /etc/mise/config.toml
RUN mise install && rm -rf /root/.cache/mise

# Copy main.sh script and any other files
COPY . ./

# Run the image.
CMD ["/bin/bash", "main.sh"]
