#!/usr/bin/env bash
set -euo pipefail

# Builds only the Android Java embedding JARs from a Flutter checkout on the
# PR branch (https://github.com/flutter/flutter/pull/197596) and publishes
# them into a local Maven repo at ./embedding_repo while keeping the stock
# native libflutter.so for the matching engine stamp.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [[ $# -gt 0 && -d "${1:-}" ]]; then
  FLUTTER_ROOT="$1"
  shift
else
  FLUTTER_ROOT="${FLUTTER_ROOT:-}"
fi

if [[ -z "$FLUTTER_ROOT" ]]; then
  if command -v flutter >/dev/null 2>&1; then
    FLUTTER_BIN="$(readlink -f "$(command -v flutter)")"
    FLUTTER_ROOT="$(cd "$(dirname "$FLUTTER_BIN")/.." && pwd)"
  else
    echo "Usage: FLUTTER_ROOT=/path/to/flutter $0 [debug|profile|release ...]" >&2
    exit 1
  fi
fi

EMBEDDING_SRC="$FLUTTER_ROOT/engine/src/flutter/shell/platform/android"
GEN_BUILDCONFIG="$FLUTTER_ROOT/engine/src/flutter/tools/gen_android_buildconfig.py"
DEPS_FILE="$FLUTTER_ROOT/DEPS"

if [[ ! -d "$EMBEDDING_SRC" || ! -f "$GEN_BUILDCONFIG" ]]; then
  echo "Expected Flutter engine Java sources under: $EMBEDDING_SRC" >&2
  exit 1
fi

MODES=("$@")
if [[ ${#MODES[@]} -eq 0 ]]; then
  MODES=(debug)
fi

if [[ -z "${JAVA_HOME:-}" ]]; then
  if [[ -x "$FLUTTER_ROOT/engine/src/flutter/third_party/java/openjdk/bin/javac" ]]; then
    JAVA_HOME="$FLUTTER_ROOT/engine/src/flutter/third_party/java/openjdk"
  elif command -v javac >/dev/null 2>&1; then
    JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
  else
    echo "Set JAVA_HOME or install a JDK with javac on PATH." >&2
    exit 1
  fi
fi

if [[ -z "${ANDROID_HOME:-}" ]]; then
  for candidate in "${ANDROID_SDK_ROOT:-}" "$HOME/Android/Sdk" "$HOME/Library/Android/sdk"; do
    if [[ -n "$candidate" && -d "$candidate/platforms" ]]; then
      ANDROID_HOME="$candidate"
      break
    fi
  done
fi

if [[ -z "${ANDROID_HOME:-}" || ! -d "$ANDROID_HOME/platforms" ]]; then
  echo "Set ANDROID_HOME to an Android SDK directory with platforms and build-tools." >&2
  exit 1
fi

# Ensure bin/cache/engine.stamp is populated.
"$FLUTTER_ROOT/bin/flutter" --version >/dev/null
ENGINE_VERSION="$(tr -d '[:space:]' < "$FLUTTER_ROOT/bin/cache/engine.stamp")"
echo "Flutter root:   $FLUTTER_ROOT"
echo "Engine version: $ENGINE_VERSION"

ANDROID_JAR="$(ls -d "$ANDROID_HOME"/platforms/android-*/android.jar | sort -V | tail -1)"
LAMBDA_STUBS="$(ls -d "$ANDROID_HOME"/build-tools/*/core-lambda-stubs.jar | sort -V | tail -1)"
echo "Compiling against: $ANDROID_JAR"

WORK="$APP_ROOT/.build_embedding"
REPO="$APP_ROOT/embedding_repo"
mkdir -p "$WORK" "$REPO"

DEPS_VERSION="$(python3 - "$DEPS_FILE" << 'EOF'
import re, sys
deps = open(sys.argv[1]).read()
m = re.search(r"'flutter/android/embedding_bundle',\s*'version':\s*'([^']+)'", deps)
if not m:
    raise SystemExit("Could not find flutter/android/embedding_bundle version in DEPS")
print(m.group(1))
EOF
)"

DEPS_DIR="$WORK/deps"
STAMP_FILE="$WORK/deps_version.txt"
if [[ ! -f "$STAMP_FILE" || "$(cat "$STAMP_FILE")" != "$DEPS_VERSION" || ! -d "$DEPS_DIR/lib" ]]; then
  rm -rf "$DEPS_DIR"
  mkdir -p "$DEPS_DIR"
  if command -v cipd >/dev/null 2>&1; then
    echo "Fetching flutter/android/embedding_bundle ($DEPS_VERSION) via cipd ..."
    cipd install flutter/android/embedding_bundle "$DEPS_VERSION" -root "$DEPS_DIR" >/dev/null
  else
    echo "Fetching flutter/android/embedding_bundle ($DEPS_VERSION) via curl ..."
    BUNDLE_ZIP="$WORK/embedding_bundle.zip"
    curl --fail --silent --show-error -L -o "$BUNDLE_ZIP" \
      "https://chrome-infra-packages.appspot.com/dl/flutter/android/embedding_bundle/+/$DEPS_VERSION"
    unzip -q -o "$BUNDLE_ZIP" -d "$DEPS_DIR"
    rm -f "$BUNDLE_ZIP"
  fi
  printf '%s' "$DEPS_VERSION" > "$STAMP_FILE"
fi

CLASSPATH="$(ls "$DEPS_DIR"/lib/*.jar | tr '\n' ':')$LAMBDA_STUBS"

(cd "$EMBEDDING_SRC" && python3 - > "$WORK/sources_base.txt" << 'EOF'
import os
for directory, _, files in os.walk('io'):
    for name in sorted(files):
        rel = os.path.join(directory, name)
        if name.endswith('.java') and rel != 'io/flutter/BuildConfig.java':
            print(rel)
EOF
)

STOCK="$WORK/stock/$ENGINE_VERSION"
mkdir -p "$STOCK"

for mode in "${MODES[@]}"; do
  name="flutter_embedding_$mode-1.0.0-$ENGINE_VERSION"
  for ext in jar pom; do
    if [[ ! -s "$STOCK/$name.$ext" ]]; then
      echo "[$mode] Downloading stock $name.$ext ..."
      curl --fail --silent --show-error -o "$STOCK/$name.$ext" \
        "https://storage.googleapis.com/download.flutter.io/io/flutter/flutter_embedding_$mode/1.0.0-$ENGINE_VERSION/$name.$ext"
    fi
  done

  if [[ "$mode" == "release" || "$mode" == "jit_release" ]]; then
    flags_src="release/io/flutter/embedding/engine/flags/FlutterEngineFlagsProviderImpl.java"
  else
    flags_src="debug/io/flutter/embedding/engine/flags/FlutterEngineFlagsProviderImpl.java"
  fi

  gen_dir="$WORK/gen/$mode"
  classes_dir="$WORK/classes/$mode"
  mkdir -p "$gen_dir/io/flutter"
  rm -rf "$classes_dir" && mkdir -p "$classes_dir"
  python3 "$GEN_BUILDCONFIG" --runtime-mode "$mode" --out "$gen_dir/io/flutter/BuildConfig.java"

  echo "[$mode] Compiling $(wc -l < "$WORK/sources_base.txt") + 2 Java files ..."
  (cd "$EMBEDDING_SRC" && "$JAVA_HOME/bin/javac" \
    -source 8 -target 8 -nowarn -Xlint:-options \
    -bootclasspath "$ANDROID_JAR" \
    -classpath "$CLASSPATH" \
    -d "$classes_dir" \
    "$gen_dir/io/flutter/BuildConfig.java" "$flags_src" @"$WORK/sources_base.txt")

  out="$REPO/io/flutter/flutter_embedding_$mode/1.0.0-$ENGINE_VERSION"
  mkdir -p "$out"
  cp "$STOCK/$name.jar" "$out/$name.jar"
  cp "$STOCK/$name.pom" "$out/$name.pom"
  "$JAVA_HOME/bin/jar" uf "$out/$name.jar" -C "$classes_dir" .
  echo "[$mode] Wrote $out/$name.jar"
done

echo "Done: $REPO"
