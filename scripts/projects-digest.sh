#!/usr/bin/env bash
# Daily coding projects digest
# Scans ~/Projects for git repos and summarizes activity since yesterday
# Output saved to projects/_coding-activity.md

PROJECTS_DIR="$HOME/Projects"
OUTPUT="$HOME/Projects/project-manager/projects/_coding-activity.md"
SINCE="yesterday"

{
  echo "# Coding Activity — $(date +%Y-%m-%d)"
  echo ""
  echo "_Generated: $(date '+%Y-%m-%d %H:%M')_"
  echo ""

  any_activity=false

  for dir in "$PROJECTS_DIR"/*/; do
    name=$(basename "$dir")

    # Skip the project-manager itself
    [ "$name" = "project-manager" ] && continue

    # Skip non-git dirs
    [ ! -d "$dir/.git" ] && continue

    # Get commits since yesterday
    commits=$(git -C "$dir" log --oneline --since="$SINCE" 2>/dev/null)
    # Get uncommitted changes
    dirty=$(git -C "$dir" status --short 2>/dev/null)
    branch=$(git -C "$dir" branch --show-current 2>/dev/null)

    if [ -n "$commits" ] || [ -n "$dirty" ]; then
      any_activity=true
      echo "## $name \`[$branch]\`"
      echo ""

      if [ -n "$commits" ]; then
        echo "**Commits today:**"
        echo "$commits" | while IFS= read -r line; do
          echo "- $line"
        done
        echo ""
      fi

      if [ -n "$dirty" ]; then
        echo "**Uncommitted changes:**"
        echo '```'
        echo "$dirty"
        echo '```'
        echo ""
      fi
    fi
  done

  if [ "$any_activity" = false ]; then
    echo "_No coding activity detected across tracked repos._"
    echo ""
  fi

  echo "---"
  echo ""
  echo "**Tracked repos:** $(find "$PROJECTS_DIR" -maxdepth 2 -name '.git' -type d | grep -v project-manager | wc -l | tr -d ' ') repos in \`~/Projects\`"

} > "$OUTPUT"

echo "Digest written to $OUTPUT"
