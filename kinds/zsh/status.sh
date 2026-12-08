#!/bin/bash
if grep -Fq '# >>> fitout zsh >>>' "$HOME/.zshrc" 2>/dev/null && [ "$(getent passwd "$(id -un)" | cut -d: -f7)" = "$(command -v zsh 2>/dev/null)" ]; then echo up; else echo down; fi
