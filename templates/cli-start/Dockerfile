# mise (https://mise.jdx.dev) installs the tools listed in mise.toml.
# The image is pinned by digest; Renovate updates the tag and digest together.
FROM jdxcode/mise:2026.12.0@sha256:ba22384217d0fd1272aa780aa2b227fb5d08478b1cdf3e9bc4a6558cd4fc3263 AS mise

# Specify the base Docker image. Any image works; Apify CLI and the other tools come from mise.toml.
FROM alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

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
