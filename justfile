# Shortcuts for common tasks. Run `just` to list them.

[private]
default:
    @just --list

# Start the app, Tailwind watcher and Mailpit (bin/dev)
[positional-arguments]
dev *args:
    bin/dev "$@"

alias d := dev

# 1Password secret reference for the production credentials key. Override it with
# LANTERN_PRODUCTION_KEY_REF if your vault or item is named differently.
export LANTERN_PRODUCTION_KEY_REF := env("LANTERN_PRODUCTION_KEY_REF", "op://Private/Lantern production credentials key/password")

# Edit config/credentials/production.yml.enc with its key read from 1Password (op)
credentials-production-edit:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v op >/dev/null; then
      echo "The 1Password CLI (op) isn't installed. Run bin/setup, which installs it on macOS." >&2
      exit 1
    fi
    # The key goes straight into bin/rails's environment: it's never written to disk or printed.
    if ! key="$(op read "$LANTERN_PRODUCTION_KEY_REF")"; then
      echo "Couldn't read $LANTERN_PRODUCTION_KEY_REF from 1Password. See \"Production credentials\" in README.md." >&2
      exit 1
    fi
    if [[ ! "$key" =~ ^[0-9a-f]{32}$ ]]; then
      echo "The value at $LANTERN_PRODUCTION_KEY_REF isn't a Rails credentials key (32 hex characters). See \"Production credentials\" in README.md." >&2
      exit 1
    fi
    RAILS_MASTER_KEY="$key" bin/rails credentials:edit --environment production
