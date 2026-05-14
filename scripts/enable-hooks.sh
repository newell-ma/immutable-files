#!/usr/bin/env bash
# Run once per fresh clone. Tells git to use the in-repo `.githooks/` directory
# instead of `.git/hooks/`. core.hooksPath is per-clone and cannot be set by
# checkout alone, so every contributor must run this once.
set -euo pipefail
git config core.hooksPath .githooks
echo "core.hooksPath set to .githooks"
