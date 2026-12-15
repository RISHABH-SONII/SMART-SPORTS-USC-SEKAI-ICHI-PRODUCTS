#!/bin/bash
# Script to copy GoogleService-Info.plist into the app bundle based on build configuration

set -e

PLIST_PATH="${PROJECT_DIR}/Runner/Firebase"
TARGET_DIR="${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app"
TARGET_PLIST="${TARGET_DIR}/GoogleService-Info.plist"

echo "=== Copying Firebase GoogleService-Info.plist ==="
echo "Configuration: ${CONFIGURATION}"

mkdir -p "${TARGET_DIR}"

if [[ "$CONFIGURATION" == *"dev"* ]] || [[ "$CONFIGURATION" == *"Dev"* ]]; then
    SOURCE_PLIST="${PLIST_PATH}/dev/GoogleService-Info.plist"
elif [[ "$CONFIGURATION" == *"staging"* ]] || [[ "$CONFIGURATION" == *"Staging"* ]]; then
    SOURCE_PLIST="${PLIST_PATH}/staging/GoogleService-Info.plist"
elif [[ "$CONFIGURATION" == *"prod"* ]] || [[ "$CONFIGURATION" == *"Prod"* ]]; then
    SOURCE_PLIST="${PLIST_PATH}/prod/GoogleService-Info.plist"
else
    # Default fallback
    SOURCE_PLIST="${PLIST_PATH}/dev/GoogleService-Info.plist"
fi

if [ -f "${SOURCE_PLIST}" ]; then
    echo "Copying from: ${SOURCE_PLIST}"
    echo "Copying to:   ${TARGET_PLIST}"
    cp -f "${SOURCE_PLIST}" "${TARGET_PLIST}"
    echo "Successfully copied GoogleService-Info.plist"
else
    echo "Error: Firebase plist not found at ${SOURCE_PLIST}" >&2
    exit 1
fi
