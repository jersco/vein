# Source this: . env.sh NAME [PORT]. Everything the bench downloads or writes stays under ~/bench-vein. HOME becomes
# ~/bench-vein/homes/NAME, so each framework's caches are its own and can be measured and thrown away.
export B=${B:-$HOME/bench-vein}
export REALHOME=${REALHOME:-$HOME}
export HOME=$B/homes/$1
mkdir -p "$HOME/.gradle" "$HOME/.android"
export JAVA_HOME=$B/jdk ANDROID_HOME=$B/sdk ANDROID_SDK_ROOT=$B/sdk ANDROID_USER_HOME=$HOME/.android
export ANDROID_SERIAL=emulator-5554
# Java takes its home from the system's list of users, not from HOME: without these two, Gradle keeps what it downloads
# in the real ~/.gradle, and a "cold" run is not cold.
export GRADLE_USER_HOME=$HOME/.gradle JAVA_TOOL_OPTIONS="-Duser.home=$HOME"
unset ANDROID_NDK ANDROID_NDK_HOME ANDROID_NDK_ROOT ANDROID_NDK_LATEST_HOME GRADLE_HOME
export PATH=$B/jdk/bin:$B/node/bin:$B/flutter/bin:$B/sdk/platform-tools:$B/sdk/cmdline-tools/latest/bin:$B/local/usr/bin:/usr/local/bin:/usr/bin:/bin
export PLAYWRIGHT_BROWSERS_PATH=$B/browsers NODE_PATH=$B/web/node_modules
# Analytics and telemetry off.
export DO_NOT_TRACK=1 EXPO_NO_TELEMETRY=1 FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true
export NODE_USE_ENV_PROXY=1
export npm_config_update_notifier=false npm_config_fund=false npm_config_audit=false
if [ -n "${2:-}" ]; then
  export http_proxy=http://127.0.0.1:$2 https_proxy=http://127.0.0.1:$2
  export HTTP_PROXY=$http_proxy HTTPS_PROXY=$https_proxy no_proxy=localhost,127.0.0.1 NO_PROXY=localhost,127.0.0.1
  export JAVA_TOOL_OPTIONS="$JAVA_TOOL_OPTIONS -Dhttp.proxyHost=127.0.0.1 -Dhttp.proxyPort=$2 -Dhttps.proxyHost=127.0.0.1 -Dhttps.proxyPort=$2 -Dhttp.nonProxyHosts=localhost|127.*"
fi
