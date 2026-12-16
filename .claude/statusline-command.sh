#!/bin/sh
# Status line mirroring the zsh "afirth" oh-my-zsh theme:
#   ➜ ~/dir (branch) ✗
input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
model=$(echo "$input" | jq -r '.model.display_name // empty')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

short=$(printf '%s' "$cwd" | sed "s|^$HOME|~|")

git_part=""
if branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null); then
  if [ -n "$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null | head -n1)" ]; then
    git_part=$(printf ' \033[1;34m(\033[31m%s\033[34m) \033[33m✗\033[0m' "$branch")
  else
    git_part=$(printf ' \033[1;34m(\033[31m%s\033[34m)\033[0m' "$branch")
  fi
fi

extra=""
[ -n "$model" ] && extra=" $model"
[ -n "$used" ] && extra="$extra ctx:$(printf '%.0f' "$used")%"

printf '\033[1;32m➜\033[0m \033[36m%s\033[0m%s\033[2m%s\033[0m' "$short" "$git_part" "$extra"
