#!/bin/sh
# Draws the Gallery's frames with both of Android's backends and compares the pictures: OpenGL ES by Mesa, Vulkan by
# lavapipe, with Vulkan's validation layers listening, and once for each way a screen can be turned. Linux only, with
# libegl-dev libgles-dev libegl-mesa0 libgl1-mesa-dri libvulkan-dev mesa-vulkan-drivers vulkan-validationlayers.
# Usage: sh scripts/test/android-backends.sh [FRAMES]   frames from `vein test gallery --pictures`
set -eu
cd "$(dirname "$0")/../.."
frames=${1:-.vein/pictures/gallery/frames}
[ -s "$frames" ] || { echo "no frames at $frames: make them with vein test gallery --pictures"; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
host=pkg/ui/ext/android/host; replay=pkg/ui/ext/android/replay; blood=pkg/ui/android/host
flags='-O2 -Wall -Wextra -Werror -Wno-unused-parameter -Wno-missing-field-initializers'
${CC:-clang} -std=c23 $flags -c $blood/vulkan_android.c -o "$tmp/vulkan_android.o"
${CXX:-clang++} -std=c++20 $flags -I $host -I $replay $replay/replay.cpp $replay/headless.cpp \
    $host/painter.cpp $host/text.cpp $host/trust.cpp $host/gl.cpp $host/door_gl.cpp $host/vulkan_draw.cpp "$tmp/vulkan_android.o" -lEGL -lGLESv2 -ldl -o "$tmp/replay"
# What the swapchain does when something goes wrong: a made-up driver, so this needs none.
${CC:-clang} -std=c23 $flags -Wno-unused-function $replay/vulkan_android_test.c -ldl -o "$tmp/vulkan_android_test"
"$tmp/vulkan_android_test"
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
export VK_LAYER_VALIDATE_SYNC=1
# A layer that is not there is left out without a word, and then nothing has been validated.
VK_LOADER_DEBUG=layer "$tmp/replay" "$frames" --both "$tmp" 2>&1 | grep -q 'VK_LAYER_KHRONOS_validation' || { echo "the validation layer did not load"; exit 1; }
bad=0
for turned in 0 1 2 3; do
    echo "== turned $turned quarters"
    "$tmp/replay" "$frames" --both "$tmp" $turned > "$tmp/log" 2>&1 || bad=1
    tail -12 "$tmp/log"
    if grep -q 'VUID\|SYNC-HAZARD' "$tmp/log"; then grep -m 8 'VUID\|SYNC-HAZARD' "$tmp/log" | cut -c1-600; bad=1; fi
done
exit $bad
