#!/bin/bash
# Prepare Lambda layer by copying source directories

set -e

LAYER_DIR="$1"
shift
SOURCE_PATHS=("$@")

rm -rf "$LAYER_DIR"
mkdir -p "$LAYER_DIR/python"

for src_path in "${SOURCE_PATHS[@]}"; do
  if [ -d "$src_path" ]; then
    ABS_SRC=$(cd "$src_path" && pwd)
    # Get parent directory name (e.g., "shared" from "shared/python" or "domain" from "services/users/domain")
    SRC_PARENT=$(basename "$(dirname "$ABS_SRC")")
    SRC_BASE=$(basename "$ABS_SRC")
    
    # If source is "shared/python", copy to "python/shared/python"
    # If source is "domain", copy to "python/domain"
    if [ "$SRC_BASE" = "python" ] && [ "$SRC_PARENT" = "shared" ]; then
      # Copy shared/python to python/shared/python
      echo "Copying $ABS_SRC -> $LAYER_DIR/python/shared/python" >&2
      mkdir -p "$LAYER_DIR/python/shared"
      cp -r "$ABS_SRC" "$LAYER_DIR/python/shared/"
    else
      # Copy domain or other directories directly
      echo "Copying $ABS_SRC -> $LAYER_DIR/python/$SRC_BASE" >&2
      cp -r "$ABS_SRC" "$LAYER_DIR/python/$SRC_BASE"
    fi
  else
    echo "ERROR: Source path does not exist: $src_path" >&2
    exit 1
  fi
done

FILE_COUNT=$(find "$LAYER_DIR/python" -type f | wc -l)
if [ "$FILE_COUNT" -eq 0 ]; then
  echo "ERROR: Layer is empty" >&2
  exit 1
fi

echo "{\"files\":\"$FILE_COUNT\",\"ready\":\"true\"}"

