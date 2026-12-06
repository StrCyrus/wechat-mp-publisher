#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="wechat-mp-publisher"
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_PATH=""
USE_LINK=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project|-p)
      PROJECT_PATH="$2"
      shift 2
      ;;
    --link|-l)
      USE_LINK=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

install_to_target() {
  local target_root="$1"
  local target_dir="${target_root}/${SKILL_NAME}"
  mkdir -p "$target_root"
  rm -rf "$target_dir"

  if [[ "$USE_LINK" == true ]]; then
    ln -s "$SOURCE_DIR" "$target_dir"
    echo "[OK] Linked: $target_dir -> $SOURCE_DIR"
  else
    mkdir -p "$target_dir"
    cp "$SOURCE_DIR/SKILL.md" "$target_dir/"
    if [[ -d "$SOURCE_DIR/references" ]]; then
      cp -r "$SOURCE_DIR/references" "$target_dir/"
    fi
    echo "[OK] Installed: $target_dir"
  fi
}

if [[ -n "$PROJECT_PATH" ]]; then
  install_to_target "${PROJECT_PATH}/.agents/skills"
else
  install_to_target "${HOME}/.gemini/config/skills"
  install_to_target "${HOME}/.agents/skills"
fi

echo ""
echo "Done! Start a new conversation in your AI client to use '${SKILL_NAME}'."
