#!/bin/bash
set -euo pipefail

awscli_VERSION=$1
BUILD_VERSION=$2

if [ -z "$awscli_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <awscli_version> <build_version>"
    echo "Example: $0 2.44.8 1"
    exit 1
fi

PACKAGE_NAME="awscli"
ORIG_TARBALL="${PACKAGE_NAME}_${awscli_VERSION}.orig.tar.gz"
BUILD_DIR="${PACKAGE_NAME}-${awscli_VERSION}"

echo "Creating the source package for awscli ${awscli_VERSION}-${BUILD_VERSION}..."

# A rebuild of an upstream version already released here (a +N build bump)
# must ship the very same orig tarball: the pool holds one per upstream
# version and reprepro refuses a different one, and nothing guarantees the
# archive download is byte-identical next time. Reuse the earlier release's copy.
if [ ! -f "$ORIG_TARBALL" ]; then
    for ((b = BUILD_VERSION - 1; b >= 1; b--)); do
        if wget -q "https://github.com/dariogriffo/awscli-debian/releases/download/${awscli_VERSION}%2B${b}/${ORIG_TARBALL}" -O "$ORIG_TARBALL"; then
            echo "  Reusing $ORIG_TARBALL from release ${awscli_VERSION}+${b}"
            break
        fi
        rm -f "$ORIG_TARBALL"
    done
fi

# Download upstream source tarball (shared .orig.tar.gz across all distributions)
if [ ! -f "$ORIG_TARBALL" ]; then
    echo "Downloading upstream source from GitHub..."
    wget -q "https://github.com/aws/aws-cli/archive/refs/tags/${awscli_VERSION}.tar.gz" -O "$ORIG_TARBALL"
    echo "  Downloaded $ORIG_TARBALL"
else
    echo "  Using existing $ORIG_TARBALL"
fi

build_source_package() {
    local FULL_VERSION="${awscli_VERSION}-${BUILD_VERSION}~griffo"

    echo "  Building source package ${FULL_VERSION}..."

    # Clean and recreate build directory from orig tarball
    rm -rf "$BUILD_DIR" "aws-cli-${awscli_VERSION}"
    tar -xf "$ORIG_TARBALL"
    # GitHub archives extract as aws-cli-2.x.y/; the source package is called
    # awscli (Debian's and Ubuntu's name for it), so rename to match BUILD_DIR
    mv "aws-cli-${awscli_VERSION}" "$BUILD_DIR"

    # Copy Debian packaging directory
    cp -r debian "$BUILD_DIR/"

    # Generate the changelog (overwrites placeholder)
    cat > "$BUILD_DIR/debian/changelog" << EOF2
awscli (${FULL_VERSION}) stable; urgency=medium

  * New upstream release ${awscli_VERSION}.

 -- Dario Griffo <dariogriffo@gmail.com>  $(date -R)
EOF2

    # Build source package (.dsc + .debian.tar.xz); reuses existing .orig.tar.gz
    dpkg-source -b "$BUILD_DIR"

    rm -rf "$BUILD_DIR"
    echo "    ${FULL_VERSION}"
}

echo ""
# One source package for every suite, as with the binaries (see build_debian.sh).
build_source_package

echo ""
echo "Source packages created successfully!"
echo ""
echo "Generated files:"
ls -la "${PACKAGE_NAME}_"*.dsc "${PACKAGE_NAME}_"*.orig.tar.gz "${PACKAGE_NAME}_"*.debian.tar.xz 2>/dev/null || true
