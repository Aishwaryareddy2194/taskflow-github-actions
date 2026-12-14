#!/bin/bash
set -euo pipefail
if command -v docker >/dev/null 2>&1; then
  docker stop taskflow 2>/dev/null || true
  docker rm taskflow 2>/dev/null || true
fi
