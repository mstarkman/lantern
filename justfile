# Shortcuts for common tasks. Run `just` to list them.

[private]
default:
    @just --list

# Start the app, Tailwind watcher and Mailpit (bin/dev)
[positional-arguments]
dev *args:
    bin/dev "$@"

alias d := dev

# Edit production credentials (key read from 1Password)
credentials-production-edit:
    RAILS_MASTER_KEY=$(op read op://unlockfocus-cli-secrets/lantern-production-credentials-key/credential) bin/rails credentials:edit --environment production

# Show production credentials (key read from 1Password)
credentials-production-view:
    RAILS_MASTER_KEY=$(op read op://unlockfocus-cli-secrets/lantern-production-credentials-key/credential) bin/rails credentials:show --environment production
