#!/bin/bash
# up when both files exist.
[ -s "$HOME/.claude/CLAUDE.md" ] && [ -s "$HOME/.codex/AGENTS.md" ] && echo up || echo down
