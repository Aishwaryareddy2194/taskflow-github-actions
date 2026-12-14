#!/bin/bash
set -euo pipefail
if ! command -v docker >/dev/null 2>&1; then
  if command -v dnf >/dev/null 2>&1; then
    dnf install -y docker
  elif command -v yum >/dev/null 2>&1; then
    yum install -y docker
  elif command -v apt-get >/dev/null 2>&1; then
    apt-get update -y
    apt-get install -y docker.io
  else
    echo "Unsupported OS: install Docker before deployment" >&2
    exit 1
  fi
fi
systemctl enable --now docker
command -v aws >/dev/null 2>&1 || { echo "AWS CLI is required on EC2" >&2; exit 1; }
