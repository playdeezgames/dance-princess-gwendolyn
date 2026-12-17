#!/usr/bin/env bash
# Serves build/web on http://localhost:${PORT:-8000}/ for playing locally.
set -euo pipefail
cd "$(dirname "$0")/../build/web"
exec python3 -m http.server "${PORT:-8000}" --bind 127.0.0.1
