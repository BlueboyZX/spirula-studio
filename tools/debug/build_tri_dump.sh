#!/usr/bin/env bash
# Build tools/debug/tri_dump_harness.cpp against the repo's PREBUILT Vulkan
# static libs (run build_develop.bat -DSS_BACKEND=vulkan first). Disposable
# debug tooling (card t_a43bf628) -- not a supported build path.
#
# Env overrides: MSVC_DIR, WINSDK_DIR, WINSDK_VER, VULKAN_SDK, OUT_DIR.
# Toolchain roots auto-detect from the standard install locations (newest
# version wins); nothing machine-local is hardcoded.
set -e
# Native (C:/...) form: cl.exe is a native exe and mangles MSYS /m/... paths.
REPO="$(cygpath -m "$(cd "$(dirname "$0")/../.." && pwd)")"
BUILD="$REPO/build_vulkan"
if [ ! -f "$BUILD/csrc_portable.lib" ]; then
    echo "missing $BUILD/csrc_portable.lib -- run build_develop first" >&2
    exit 1
fi

pick_latest() { compgen -G "$1" 2>/dev/null | sort -V | tail -1; }
MSVC="${MSVC_DIR:-$(pick_latest 'C:/Program Files*/Microsoft Visual Studio/2022/*/VC/Tools/MSVC/*')}"
SDK="${WINSDK_DIR:-C:/Program Files (x86)/Windows Kits/10}"
SDKV="${WINSDK_VER:-$(basename "$(pick_latest "$SDK/Include/*")")}"
VSDK="${VULKAN_SDK:-$(pick_latest 'C:/VulkanSDK/*')}"
OUT="${OUT_DIR:-$BUILD/debug_tools}"
for v in MSVC SDK SDKV VSDK; do
    [ -n "${!v}" ] || { echo "cannot auto-detect $v; set ${v}_DIR/env" >&2; exit 1; }
done
[ -d "$SDK/Include/$SDKV" ] || { echo "bad WINSDK_VER $SDKV" >&2; exit 1; }

mkdir -p "$OUT"
export INCLUDE="$MSVC/include;$SDK/Include/$SDKV/ucrt;$SDK/Include/$SDKV/um;$SDK/Include/$SDKV/shared;$SDK/Include/$SDKV/cpp/winrt"
export LIB="$MSVC/lib/x64;$SDK/Lib/$SDKV/ucrt/x64;$SDK/Lib/$SDKV/um/x64"
CL="$MSVC/bin/Hostx64/x64/cl.exe"
SRC="$REPO/tools/debug/tri_dump_harness.cpp"

cd "$OUT"
cp "$SRC" tri_dump_harness.cpp
"$CL" /nologo /c /EHsc /O2 /Ob2 /DNDEBUG /std:c++17 /MD /utf-8 /openmp /W3 \
  /DWIN32 /D_WINDOWS /GR /DNOMINMAX /DSS_BACKEND_VULKAN /DSS_DEFAULT_LANG=en \
  /D_CRT_SECURE_NO_WARNINGS /D_DISABLE_CONSTEXPR_MUTEX_CONSTRUCTOR /D_USE_MATH_DEFINES \
  /I"$REPO/src" /I"$REPO/src/external/apriltag" /I"$BUILD" /I"$VSDK/include" \
  tri_dump_harness.cpp

"$CL" /nologo tri_dump_harness.obj /Fe:tri_dump_harness.exe /link /machine:x64 \
  /INCREMENTAL:NO /subsystem:console \
  "$BUILD/csrc_portable.lib" "$BUILD/ss_backend_vulkan.lib" "$BUILD/ss_i18n.lib" \
  "$VSDK/Lib/vulkan-1.lib" \
  kernel32.lib user32.lib gdi32.lib winspool.lib shell32.lib ole32.lib \
  oleaut32.lib uuid.lib comdlg32.lib advapi32.lib

echo "BUILD_OK $OUT/tri_dump_harness.exe"