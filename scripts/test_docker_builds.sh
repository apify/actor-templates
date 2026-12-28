#!/bin/bash

# Optional shard argument ("2/4"): build only a round-robin slice of the
# Dockerfiles, same n/m convention as TEST_SHARD in test/templates.test.js.
# No argument = build everything.
shard="${1:-1/1}"
shard_index="${shard%%/*}"
shard_total="${shard##*/}"

# `find` order is filesystem-dependent — sort so all shards agree on indexing.
mapfile -t all_dockerfiles < <(find templates -name "Dockerfile" -type f | sort)

dockerfiles=()
for i in "${!all_dockerfiles[@]}"; do
    if (( i % shard_total == shard_index - 1 )); then
        dockerfiles+=("${all_dockerfiles[$i]}")
    fi
done

if [ ${#dockerfiles[@]} -eq 0 ]; then
    echo "No Dockerfiles found in templates directory (shard $shard)"
    exit 1
fi

echo "Building ${#dockerfiles[@]} of ${#all_dockerfiles[@]} Dockerfiles (shard $shard)"

successful_builds=0
failed_builds=0

record_build() {
    local status="$1" description="$2"
    if [ "$status" -eq 0 ]; then
        echo "✓ Successfully built $description"
        (( successful_builds = successful_builds + 1 ))
    else
        echo "✗ Failed to build $description"
        (( failed_builds = failed_builds + 1 ))
    fi
}

# A Dockerfile that declares ACTOR_PATH_IN_DOCKER_CONTEXT builds from the repository
# root when "dockerContextDir" points there (`apify create --into` uses the same check).
# The platform then passes the Actor's path inside the context, and an empty string
# when the context is the Actor's own folder. Build both cases. The workspace case
# expects a Node.js template with src/main.ts.
test_workspace_builds() {
    local template_dir="$1"
    local template_id actor_path tag root
    template_id=$(basename "$template_dir")
    actor_path="actors/$template_id"

    tag="test-$template_id-empty-arg-$(date +%s)"
    docker build -f "$template_dir/Dockerfile" --build-arg ACTOR_PATH_IN_DOCKER_CONTEXT= -t "$tag" "$template_dir" --progress=plain
    record_build $? "$template_dir/Dockerfile with an empty ACTOR_PATH_IN_DOCKER_CONTEXT"
    docker rmi "$tag" >/dev/null 2>&1

    # A workspace root with this Actor and a shared package that the Actor imports.
    root=$(mktemp -d)
    mkdir -p "$root/actors" "$root/packages/greeting"
    cp -R "$template_dir" "$root/$actor_path"
    printf '%s\n' '**/node_modules' '**/dist' '**/storage' > "$root/.dockerignore"
    cat > "$root/package.json" <<'EOF'
{
    "name": "workspace-root",
    "private": true,
    "type": "module",
    "workspaces": ["actors/*", "packages/*"]
}
EOF
    cat > "$root/packages/greeting/package.json" <<'EOF'
{
    "name": "@packages/greeting",
    "version": "1.0.0",
    "private": true,
    "type": "module",
    "main": "index.js",
    "types": "index.d.ts"
}
EOF
    echo 'export const greet = (name) => `Hello, ${name}!`;' > "$root/packages/greeting/index.js"
    echo 'export declare const greet: (name: string) => string;' > "$root/packages/greeting/index.d.ts"
    perl -pi -e 's|"dependencies": \{|$&\n        "\@packages/greeting": "*",|' "$root/$actor_path/package.json"
    perl -pi -e 'print "import { greet } from \x27\@packages/greeting\x27;\n" if $. == 1;
        s|^await Actor\.init\(\);|$&\nlog.info(greet(\x27workspace\x27));|' "$root/$actor_path/src/main.ts"

    tag="test-$template_id-workspace-$(date +%s)"
    docker build -f "$root/$actor_path/Dockerfile" --build-arg ACTOR_PATH_IN_DOCKER_CONTEXT="$actor_path" -t "$tag" "$root" --progress=plain
    record_build $? "$template_dir/Dockerfile from a workspace root as $actor_path"
    docker rmi "$tag" >/dev/null 2>&1
    rm -rf "$root"
}

for dockerfile in "${dockerfiles[@]}"; do
    echo "Testing Dockerfile: $dockerfile"
    echo "--------------------------------"

    template_dir=$(dirname "$dockerfile")

    # Build the image from the template's folder with a unique tag
    image_tag="test-$(basename "$template_dir")-$(date +%s)"
    docker build -f "$dockerfile" -t "$image_tag" "$template_dir" --progress=plain
    record_build $? "$dockerfile"
    # Clean up the specific image immediately after building
    docker rmi "$image_tag" >/dev/null 2>&1

    if grep -Eq '^[[:space:]]*ARG[[:space:]]+ACTOR_PATH_IN_DOCKER_CONTEXT([^[:alnum:]_]|$)' "$dockerfile"; then
        test_workspace_builds "$template_dir"
    fi

    # Keep base images and the BuildKit cache between builds — most templates
    # share the same apify/actor-* base layers. Reclaim disk only under
    # real pressure, and then reclaim everything (bases get re-pulled).
    available_gb=$(df --output=avail -BG / | tail -1 | tr -dc '0-9')
    if (( available_gb < 15 )); then
        echo "Only ${available_gb}GB free, pruning all Docker caches..."
        docker system prune -af >/dev/null 2>&1
        df -h /
    fi

    echo "--------------------------------"
done

echo "Build Summary:"
echo "Successful builds: $successful_builds"
echo "Failed builds: $failed_builds"

if [ $failed_builds -gt 0 ]; then
    echo "Some Dockerfile builds failed"
    exit 1
else
    echo "All Dockerfiles built successfully!"
    exit 0
fi
