# mise (https://mise.jdx.dev) installs the tools listed in mise.toml.
# The image is pinned by digest; Renovate updates the tag and digest together.
FROM jdxcode/mise:2026.12.11@sha256:53d2c010d0adade3ffe053b1260c06e2718b151a8a36aacf3c1c85d46210d515 AS mise

# Specify the base Docker image. Any image works; Apify CLI and the other tools come from mise.toml.
FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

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
