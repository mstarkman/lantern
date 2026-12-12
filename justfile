# Shortcuts for common tasks. Run `just` to list them.

[private]
default:
    @just --list

# Start the app, Tailwind watcher and Mailpit (bin/dev)
[positional-arguments]
dev *args:
    bin/dev "$@"

alias d := dev
