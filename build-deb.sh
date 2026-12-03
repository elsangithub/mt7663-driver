#!/bin/bash
set -e

PACKAGE=mt7663-dkms
DEFAULT_VERSION=$(grep -E "^[[:space:]]*PACKAGE_VERSION=" dkms.conf 2>/dev/null | cut -d'"' -f2)
BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")
BRANCH_SAFE=$(echo "${BRANCH}" | tr '/_' '--' | tr -cd 'a-zA-Z0-9.-')

if [ -n "$1" ]; then
    VERSION="$1"
elif [ "${BRANCH}" = "main" ] || [ "${BRANCH}" = "HEAD" ]; then
    VERSION="${DEFAULT_VERSION:-1.0.16}"
else
    VERSION="${DEFAULT_VERSION:-1.0.16}-${BRANCH_SAFE}"
fi

if [ "${BRANCH}" != "main" ] && [ "${BRANCH}" != "HEAD" ] && [ "${VERSION}" = "${DEFAULT_VERSION}" ]; then
    echo "[ERROR] Refusing to build bare release version '${VERSION}' on non-main branch '${BRANCH}'!" >&2
    echo "        Pass a prerelease version (e.g. ./build-deb.sh ${DEFAULT_VERSION}-beta.1) or omit \$1." >&2
    exit 1
fi

if [ "${BRANCH}" = "main" ] || [ "${BRANCH}" = "HEAD" ]; then
    TARGET_DEB="${PACKAGE}_${VERSION}_all.deb"
else
    OUT_DIR="build/${BRANCH}"
    mkdir -p "${OUT_DIR}"
    TARGET_DEB="${OUT_DIR}/${PACKAGE}_${VERSION}_all.deb"
fi

BUILD_DIR=/tmp/${PACKAGE}_build
SRC_DIR=${BUILD_DIR}/usr/src/mt7663-${VERSION}

echo "Building Debian package for Release v${VERSION} (${TARGET_DEB})..."

rm -rf ${BUILD_DIR}
mkdir -p ${SRC_DIR}
mkdir -p ${BUILD_DIR}/DEBIAN

# 1. Copy pure driver source code directly
cp -a chips common include mgmt nic os prealloc Makefile Kconfig dkms.conf CHANGELOG.md README.md LICENSE ${SRC_DIR}/
sed -i "s/^\(PACKAGE_VERSION=\).*/\1\"${VERSION}\"/" ${SRC_DIR}/dkms.conf
find ${SRC_DIR} -type f \( -name "*.o" -o -name "*.o.d" -o -name "*.cmd" -o -name "*.ko" -o -name "*.mod*" \) -delete

# 2. Copy system integration files (firmware, udev, sysctl, blacklist)
cp -a system/* ${BUILD_DIR}/
if [ -d "${BUILD_DIR}/lib/firmware" ]; then
    mkdir -p ${BUILD_DIR}/usr/lib/firmware
    cp -a ${BUILD_DIR}/lib/firmware/* ${BUILD_DIR}/usr/lib/firmware/
    rm -rf ${BUILD_DIR}/lib
fi
chmod 644 ${BUILD_DIR}/usr/lib/firmware/* 2>/dev/null || true
chmod 755 ${BUILD_DIR}/usr/lib/udev/mt7663-irq-tune.sh 2>/dev/null || true
chmod 755 ${BUILD_DIR}/usr/sbin/mt7663-network-tune.sh 2>/dev/null || true

# 3. Copy Debian package control scripts and documentation
mkdir -p ${BUILD_DIR}/usr/share/doc/${PACKAGE}
cp -a debian/copyright ${BUILD_DIR}/usr/share/doc/${PACKAGE}/copyright
chmod 644 ${BUILD_DIR}/usr/share/doc/${PACKAGE}/copyright
cp -a debian/* ${BUILD_DIR}/DEBIAN/
rm -f ${BUILD_DIR}/DEBIAN/copyright
sed -i "s/^Version:.*/Version: ${VERSION}/" ${BUILD_DIR}/DEBIAN/control
sed -i "s/^\(VERSION=\).*/\1\"${VERSION}\"/" ${BUILD_DIR}/DEBIAN/postinst ${BUILD_DIR}/DEBIAN/prerm
chmod 755 ${BUILD_DIR}/DEBIAN
chmod 755 ${BUILD_DIR}/DEBIAN/preinst ${BUILD_DIR}/DEBIAN/postinst ${BUILD_DIR}/DEBIAN/prerm ${BUILD_DIR}/DEBIAN/postrm

dpkg-deb --root-owner-group --build ${BUILD_DIR} ${TARGET_DEB}
rm -rf ${BUILD_DIR}

echo "Package created successfully: ${TARGET_DEB}"
