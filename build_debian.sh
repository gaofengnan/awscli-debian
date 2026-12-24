#!/bin/bash
# Builds the awscli .deb (AWS CLI v2) for one or all architectures from AWS's
# official Linux bundles, after checking AWS's PGP signature on each download.

awscli_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$awscli_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <awscli_version> <build_version> [architecture]"
    echo "Example: $0 2.44.8 1 arm64"
    echo "Example: $0 2.44.8 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, all"
    exit 1
fi

# AWS signs every bundle with the "AWS CLI Team <aws-cli@amazon.com>" key
# published in the AWS CLI install guide
# (https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).
# The key is pinned in debian/upstream/signing-key.asc and its fingerprint
# here: a download whose signature isn't made by exactly this key is never
# packaged. If AWS rotates or re-issues the key, the build fails here and the
# new key has to be checked and pinned by hand.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UPSTREAM_KEY_FILE="$SCRIPT_DIR/debian/upstream/signing-key.asc"
UPSTREAM_KEY_FPR="FB5DB77FD5C118B80511ADA8A6310ACC4672475C"

# Runtime dependencies, measured on the bundles (readelf --dyn-syms on aws,
# aws_completer and every bundled .so): glibc 2.17 on both architectures, so
# every suite takes both. Python 3, OpenSSL (arm64), zlib, sqlite, readline,
# libffi and the rest are bundled; nothing else is linked from the system.
# groff-base renders `aws help` and less pages it (and command output), as in
# Debian's own awscli.
AWSCLI_DEPENDS="libc6 (>= 2.17), groff-base, less"

for tool in gpg unzip; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "❌ $tool is required (apt install gnupg unzip)"
        exit 1
    fi
done

# verify_signature <file> <sig>: succeeds only for a good signature by the
# pinned key (VALIDSIG carries the primary key's fingerprint last)
verify_signature() {
    local file=$1 sig=$2 home status
    home=$(mktemp -d)
    gpg --homedir "$home" --batch --quiet --import "$UPSTREAM_KEY_FILE" 2>/dev/null
    status=$(gpg --homedir "$home" --batch --status-fd 1 --verify "$sig" "$file" 2>/dev/null)
    rm -rf "$home"
    printf '%s\n' "$status" | grep -qE "^\[GNUPG:\] VALIDSIG .* ${UPSTREAM_KEY_FPR}\$"
}

# Function to map Debian architecture to the upstream bundle name
get_awscli_release() {
    local arch=$1
    case "$arch" in
        "amd64")
            echo "awscli-exe-linux-x86_64-${awscli_VERSION}"
            ;;
        "arm64")
            echo "awscli-exe-linux-aarch64-${awscli_VERSION}"
            ;;
        *)
            echo ""
            ;;
    esac
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local awscli_release

    awscli_release=$(get_awscli_release "$build_arch")
    if [ -z "$awscli_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $awscli_release"

    # Clean up any previous builds for this architecture
    rm -rf "$awscli_release" || true
    rm -f "${awscli_release}.zip" "${awscli_release}.zip.sig" || true

    # Download the bundle and its detached signature for this architecture
    local base="https://awscli.amazonaws.com"
    if ! wget -q "${base}/${awscli_release}.zip" || ! wget -q "${base}/${awscli_release}.zip.sig"; then
        echo "❌ Failed to download ${awscli_release}.zip or its signature for $build_arch"
        return 1
    fi

    if ! verify_signature "${awscli_release}.zip" "${awscli_release}.zip.sig"; then
        echo "❌ ${awscli_release}.zip does not verify against AWS's signing key ${UPSTREAM_KEY_FPR}"
        return 1
    fi
    echo "  Signature OK (${UPSTREAM_KEY_FPR})"

    if ! unzip -q "${awscli_release}.zip" -d "$awscli_release"; then
        echo "❌ Failed to extract ${awscli_release}.zip for $build_arch"
        return 1
    fi
    rm -f "${awscli_release}.zip" "${awscli_release}.zip.sig"

    if [ ! -f "$awscli_release/aws/dist/aws" ] || [ ! -f "$awscli_release/aws/dist/aws_completer" ]; then
        echo "❌ Unexpected bundle layout: $awscli_release/aws/dist/aws or aws_completer not found"
        return 1
    fi

    # One package for every suite, versioned <ver>-<build>~griffo: the ~ keeps
    # it below a distro's own build of the same version.
    FULL_VERSION="$awscli_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "awscli-$build_arch" \
        --build-arg awscli_VERSION="$awscli_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg AWSCLI_RELEASE="$awscli_release" \
        --build-arg AWSCLI_DEPENDS="$AWSCLI_DEPENDS"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "awscli-$build_arch")"
    if ! docker cp "$id:/awscli_$FULL_VERSION.deb" - > "./awscli_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./awscli_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directory
    rm -rf "$awscli_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building awscli $awscli_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # All supported architectures (AWS publishes x86_64 and aarch64 bundles only)
    ARCHITECTURES=("amd64" "arm64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la awscli_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
