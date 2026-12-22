#!/usr/bin/env bash
set -euo pipefail

checkout=/opt/workplace/mcore-ai-panel
remote=git@github.com:aminul-du/mcoreai-gcp-engine.git
branch=shorbornoai-portable-gemini

if [[ ! -d /opt/workplace || ! -w /opt/workplace ]]; then
    printf 'Create /opt/workplace with write access for your normal Git user first.\n' >&2
    exit 1
fi

if [[ -e "$checkout" || -L "$checkout" ]]; then
    if [[ ! -d "$checkout/.git" || "$(git -C "$checkout" remote get-url origin)" != "$remote" ]]; then
        printf 'Existing checkout does not match %s. Inspect it before proceeding.\n' "$remote" >&2
        exit 1
    fi
    printf 'Existing checkout retained at %s\n' "$checkout"
else
    git clone --branch "$branch" --single-branch "$remote" "$checkout"
fi

git -C "$checkout" status --short --branch
