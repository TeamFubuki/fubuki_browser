#!/bin/sh
set -euo pipefail

CEF_FRAMEWORK_CONFIGURATION="${CEF_FRAMEWORK_CONFIGURATION:-Release}"
CEF_CONFIG_DIR="${PROJECT_DIR}/../third_party/cef/macos_arm64/${CEF_FRAMEWORK_CONFIGURATION}"
CEF_FRAMEWORK_NAME="Chromium Embedded Framework.framework"
CEF_SOURCE_FRAMEWORK="${CEF_CONFIG_DIR}/${CEF_FRAMEWORK_NAME}"
CEF_BUILD_BASE="${DERIVED_FILE_DIR:-${TMPDIR:-/tmp}}"
CEF_WRAPPER_LIB="${CEF_BUILD_BASE}/cef_build/${CONFIGURATION}/libcef_dll_wrapper.a"
CEF_SANDBOX_LIB="${CEF_SOURCE_FRAMEWORK}/Libraries/libcef_sandbox.dylib"
APP_FRAMEWORKS_DIR="${TARGET_BUILD_DIR}/${CONTENTS_FOLDER_PATH}/Frameworks"
APP_RESOURCES_DIR="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
APP_FRAMEWORK_DIR="${APP_FRAMEWORKS_DIR}/${CEF_FRAMEWORK_NAME}"
APP_FRAMEWORK_VERSION_DIR="${APP_FRAMEWORK_DIR}/Versions/A"
HELPER_BUILD_DIR="${CEF_BUILD_BASE}/cef_build/${CONFIGURATION}"
HELPER_TEMPLATE_EXECUTABLE="${HELPER_BUILD_DIR}/${PRODUCT_NAME}_cef_helper"
LEGACY_NO_SANDBOX_MARKER="${APP_FRAMEWORKS_DIR}/.fubuki_cef_no_sandbox"

if [ ! -d "${CEF_SOURCE_FRAMEWORK}" ]; then
  echo "Missing CEF framework at ${CEF_SOURCE_FRAMEWORK}" >&2
  exit 1
fi

if [ ! -f "${CEF_WRAPPER_LIB}" ]; then
  echo "Missing CEF wrapper library at ${CEF_WRAPPER_LIB}" >&2
  exit 1
fi

mkdir -p "${APP_FRAMEWORKS_DIR}" "${APP_RESOURCES_DIR}" "${HELPER_BUILD_DIR}"
find "${APP_FRAMEWORKS_DIR}" -maxdepth 1 -type d -name "${PRODUCT_NAME} Helper*.app" -exec rm -rf {} +
rm -rf "${APP_FRAMEWORK_DIR}"
rm -f "${LEGACY_NO_SANDBOX_MARKER}"

mkdir -p "${APP_FRAMEWORK_VERSION_DIR}"
cp -R "${CEF_SOURCE_FRAMEWORK}/Chromium Embedded Framework" "${APP_FRAMEWORK_VERSION_DIR}/"
cp -R "${CEF_SOURCE_FRAMEWORK}/Libraries" "${APP_FRAMEWORK_VERSION_DIR}/"
cp -R "${CEF_SOURCE_FRAMEWORK}/Resources" "${APP_FRAMEWORK_VERSION_DIR}/"
ln -sfn A "${APP_FRAMEWORK_DIR}/Versions/Current"
ln -sfn Versions/Current/Chromium\ Embedded\ Framework "${APP_FRAMEWORK_DIR}/Chromium Embedded Framework"
ln -sfn Versions/Current/Libraries "${APP_FRAMEWORK_DIR}/Libraries"
ln -sfn Versions/Current/Resources "${APP_FRAMEWORK_DIR}/Resources"

SANDBOX_ARGS=""
if [ -f "${CEF_SANDBOX_LIB}" ]; then
  SANDBOX_ARGS="-DCEF_USE_SANDBOX ${CEF_SANDBOX_LIB}"
else
  echo "CEF sandbox library not found at ${CEF_SANDBOX_LIB}; building helper with CEF sandbox disabled."
fi

xcrun clang++ \
  -std=c++20 \
  -mmacosx-version-min=12.0 \
  -fobjc-arc \
  -I"${PROJECT_DIR}/../third_party/cef/macos_arm64" \
  -I"${PROJECT_DIR}/../third_party/cef/macos_arm64/libcef_dll" \
  "${PROJECT_DIR}/Runner/CefProcessHelperMain.mm" \
  "${CEF_WRAPPER_LIB}" \
  ${SANDBOX_ARGS} \
  -framework Cocoa \
  -framework Foundation \
  -o "${HELPER_TEMPLATE_EXECUTABLE}"

chmod +x "${HELPER_TEMPLATE_EXECUTABLE}"

create_helper_app() {
  helper_suffix="$1"
  bundle_suffix="$2"
  helper_name="${PRODUCT_NAME} ${helper_suffix}"
  helper_app_dir="${APP_FRAMEWORKS_DIR}/${helper_name}.app"
  helper_exec_dir="${helper_app_dir}/Contents/MacOS"
  helper_frameworks_dir="${helper_app_dir}/Contents/Frameworks"
  helper_executable="${helper_exec_dir}/${helper_name}"
  helper_sandbox_lib="${helper_exec_dir}/libcef_sandbox.dylib"
  helper_plist="${helper_app_dir}/Contents/Info.plist"

  mkdir -p "${helper_exec_dir}" "${helper_frameworks_dir}"
  cp "${HELPER_TEMPLATE_EXECUTABLE}" "${helper_executable}"
  cp "${CEF_SANDBOX_LIB}" "${helper_sandbox_lib}"
  ln -sfn "../../../${CEF_FRAMEWORK_NAME}" "${helper_frameworks_dir}/${CEF_FRAMEWORK_NAME}"
  chmod u+w "${helper_executable}" "${helper_sandbox_lib}"
  install_name_tool -id "@executable_path/libcef_sandbox.dylib" "${helper_sandbox_lib}"
  install_name_tool -change "./libcef_sandbox.dylib" "@executable_path/libcef_sandbox.dylib" "${helper_executable}"

  cat > "${helper_plist}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>${helper_name}</string>
  <key>CFBundleIdentifier</key>
  <string>${PRODUCT_BUNDLE_IDENTIFIER}.${bundle_suffix}</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>${helper_name}</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>${FLUTTER_BUILD_NAME:-1.0}</string>
  <key>CFBundleVersion</key>
  <string>${FLUTTER_BUILD_NUMBER:-1}</string>
  <key>LSBackgroundOnly</key>
  <true/>
</dict>
</plist>
EOF
}

create_helper_app "Helper" "helper"
create_helper_app "Helper (Alerts)" "helper.alerts"
create_helper_app "Helper (GPU)" "helper.gpu"
create_helper_app "Helper (Plugin)" "helper.plugin"
create_helper_app "Helper (Renderer)" "helper.renderer"
