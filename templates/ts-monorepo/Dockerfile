# Specify the base Docker image. You can read more about
# the available images at https://docs.apify.com/sdk/js/docs/guides/docker-images
# You can also use any other image from Docker Hub.
FROM apify/actor-node:24-slim AS builder

# Path of this Actor's folder inside the Docker build context, for example "actors/my-actor"
# when "dockerContextDir" in .actor/actor.json points at the repository root.
# The Apify platform sets it on every build. It's empty, or unset in a local "docker build .",
# when the build context is the Actor's own folder.
ARG ACTOR_PATH_IN_DOCKER_CONTEXT

# Copy the whole build context: the root package.json and package-lock.json, this Actor,
# and the shared workspace packages it imports. The template can't know which packages
# those are, so any change in the context invalidates the Docker layer cache of the install below.
COPY --chown=myuser:myuser . ./

# In a workspace root, install only the root's dependencies and this Actor's, including
# the workspace packages it imports, and skip the other Actors.
# Don't audit to speed up the installation.
# Use npm ci when package-lock.json exists, for reproducible installs. Fall back to npm install without a lockfile.
RUN if [ -n "$ACTOR_PATH_IN_DOCKER_CONTEXT" ]; then set -- --workspace "$ACTOR_PATH_IN_DOCKER_CONTEXT" --include-workspace-root; fi \
    && if [ -f package-lock.json ]; then npm ci --include=dev --audit=false "$@"; else npm install --include=dev --audit=false "$@"; fi

# Build the Actor from its own folder.
WORKDIR /usr/src/app/${ACTOR_PATH_IN_DOCKER_CONTEXT}
RUN npm run build

# Create final image
FROM apify/actor-node:24-slim
ARG ACTOR_PATH_IN_DOCKER_CONTEXT

# Copy the whole build context again, for the same reason as in the builder stage.
COPY --chown=myuser:myuser . ./

# Use npm ci when package-lock.json exists, for reproducible installs. Fall back to npm install without a lockfile.
# In a workspace root, install only what this Actor needs, as in the builder stage.
# Install NPM packages, skip optional and development dependencies to
# keep the image small. Avoid logging too much and print the dependency
# tree for debugging
RUN if [ -n "$ACTOR_PATH_IN_DOCKER_CONTEXT" ]; then set -- --workspace "$ACTOR_PATH_IN_DOCKER_CONTEXT" --include-workspace-root; fi \
    && npm --quiet set progress=false \
    && if [ -f package-lock.json ]; then npm ci --omit=dev --omit=optional "$@"; else npm install --omit=dev --omit=optional "$@"; fi \
    && echo "Installed NPM packages:" \
    && (npm list --omit=dev --all "$@" || true) \
    && echo "Node.js version:" \
    && node --version \
    && echo "NPM version:" \
    && npm --version \
    && rm -r ~/.npm

# Copy built JS files from builder image
COPY --from=builder --chown=myuser:myuser /usr/src/app/${ACTOR_PATH_IN_DOCKER_CONTEXT}/dist ./${ACTOR_PATH_IN_DOCKER_CONTEXT}/dist

# Run the image from the Actor's folder.
WORKDIR /usr/src/app/${ACTOR_PATH_IN_DOCKER_CONTEXT}
CMD ["node", "dist/main.js"]
