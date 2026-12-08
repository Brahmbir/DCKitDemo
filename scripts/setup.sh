#!/bin/sh
set -e

fail() {
    echo "[ERROR] $1" >&2
    [ -n "$2" ] && echo "        $2" >&2
    exit 1
}

warn() {
    echo "[WARN] $1"
}

# Move to the expected project root (this script lives in scripts/)
cd "$(dirname "$0")/.."
ROOT="$(pwd)"

# 1. Are we in a Godot project root?
if [ ! -f project.godot ]; then
    fail "project.godot not found in $ROOT" \
         "Run this script from the demo project, which should contain scripts/setup.sh next to project.godot."
fi

# 2. Is git available, and is this a git repo?
command -v git >/dev/null 2>&1 || fail "git is not installed."

git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || fail "$ROOT is not a git repository." \
            "Run 'git init' or clone the project first."

# WARN: One limitation is that submodule paths containing spaces won't work with this loop. That's unlikely for addons/dckit
# 3. Initialise only submodules that are not checked out yet.
#    Already-initialised ones are left alone, so a tag, commit or branch
#    you are working on in addons/dckit is never moved.
if [ -f .gitmodules ]; then
    # 'git submodule status' marks uninitialised submodules with a leading '-'
    UNINIT="$(git submodule status | sed -n 's/^-[0-9a-f]* \([^ ]*\).*/\1/p')"

    for path in $UNINIT; do
        echo "Initialising submodule: $path"
        git submodule update --init --recursive -- "$path" \
            || fail "Failed to initialise submodule $path." \
                    "Check your network connection and repository access, then run again."
    done
fi

# 4. Is DCKit present?
if [ ! -d addons/dckit ]; then
    fail "addons/dckit not found." \
         "Add DCKit as a submodule: git submodule add <DCKit-repository> addons/dckit"
fi

if [ -z "$(ls -A addons/dckit 2>/dev/null)" ]; then
    fail "addons/dckit is empty." \
         "The submodule is probably not initialised. Run: git submodule update --init --recursive"
fi

# 5. Install hooks only if DCKit is its own repo
if [ -e addons/dckit/.git ]; then
    [ -f addons/dckit/scripts/install-hooks.sh ] \
        || fail "addons/dckit/scripts/install-hooks.sh not found." \
                "Your DCKit version may be too old, or the checkout is on the wrong branch."

    sh addons/dckit/scripts/install-hooks.sh

    # 6. Warn (don't fail) if the formatter is missing
    if ! command -v gdformat >/dev/null 2>&1; then
        warn "gdformat is not installed. The pre-commit hook will block commits until you run:"
        echo "       pip install gdtoolkit"
    fi
else
    echo "addons/dckit is a plain copy, not a git repo. Skipping DCKit hooks."
fi

echo "DCKit development environment configured."