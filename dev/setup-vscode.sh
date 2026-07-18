#!/usr/bin/env bash
# Install / refresh the ZeroClaw VS Code (or Cursor) recommended extensions.
# Usage: ./dev/setup-vscode.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXTS_FILE="${ROOT}/.vscode/extensions.json"

if [[ ! -f "${EXTS_FILE}" ]]; then
  echo "error: missing ${EXTS_FILE}" >&2
  exit 1
fi

# Prefer `code`, then Cursor's CLI, then code-server.
CLI=""
for candidate in code cursor code-server; do
  if command -v "${candidate}" >/dev/null 2>&1; then
    CLI="${candidate}"
    break
  fi
done

if [[ -z "${CLI}" ]]; then
  echo "error: no VS Code-compatible CLI found (tried: code, cursor, code-server)" >&2
  echo "Install VS Code: https://code.visualstudio.com/download" >&2
  exit 1
fi

mapfile -t EXTS < <(
  python3 - "${EXTS_FILE}" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
for ext in data.get("recommendations", []):
    print(ext)
PY
)

echo "Using CLI: ${CLI}"
echo "Installing ${#EXTS[@]} recommended extensions..."
failed=0
for ext in "${EXTS[@]}"; do
  echo "→ ${ext}"
  if ! "${CLI}" --install-extension "${ext}" --force >/dev/null; then
    echo "  warn: failed to install ${ext}" >&2
    failed=$((failed + 1))
  fi
done

echo
echo "Done. Open the repo root in the editor:"
echo "  ${CLI} ${ROOT}"
echo
echo "Requires Rust >= 1.87 (Cargo.toml rust-version). If rust-analyzer cannot load the workspace:"
echo "  rustup update stable && rustup default stable"
echo "  rustup component add rust-src rust-analyzer clippy rustfmt"

if [[ "${failed}" -ne 0 ]]; then
  exit 1
fi
