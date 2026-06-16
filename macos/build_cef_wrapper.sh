#!/bin/sh
set -euo pipefail

CEF_ROOT="${PROJECT_DIR}/../third_party/cef/macos_arm64"
CEF_BUILD_BASE="${DERIVED_FILE_DIR:-${TMPDIR:-/tmp}}"
BUILD_ROOT="${CEF_BUILD_BASE}/cef_build/${CONFIGURATION}"
OBJ_ROOT="${BUILD_ROOT}/obj"
OUTPUT_LIB="${BUILD_ROOT}/libcef_dll_wrapper.a"

mkdir -p "${OBJ_ROOT}"

SOURCES=$(find "${CEF_ROOT}/libcef_dll" -maxdepth 2 \( -name '*.cc' -o -name '*.mm' \) | sort)

rebuild=0
if [ ! -f "${OUTPUT_LIB}" ]; then
  rebuild=1
else
  for src in ${SOURCES}; do
    obj="${OBJ_ROOT}/$(echo "${src}" | sed 's|/|_|g').o"
    if [ ! -f "${obj}" ] || [ "${src}" -nt "${obj}" ] || [ "${src}" -nt "${OUTPUT_LIB}" ]; then
      rebuild=1
      break
    fi
  done
fi

if [ "${rebuild}" -eq 0 ]; then
  exit 0
fi

rm -f "${OUTPUT_LIB}"
find "${OBJ_ROOT}" -name '*.o' -delete

for src in ${SOURCES}; do
  obj="${OBJ_ROOT}/$(echo "${src}" | sed 's|/|_|g').o"
  xcrun clang++ \
    -std=c++20 \
    -mmacosx-version-min=12.0 \
    -w \
    -DWRAPPING_CEF_SHARED \
    -I"${CEF_ROOT}" \
    -I"${CEF_ROOT}/libcef_dll" \
    -c "${src}" \
    -o "${obj}"
done

xcrun libtool -static -o "${OUTPUT_LIB}" "${OBJ_ROOT}"/*.o
