#!/bin/bash
# Hook: SessionStart — remind Claude to schedule session-only crons
# CronCreate must be called by Claude, not shell — this hook outputs the instruction.
#
# Customize the crons below to match your setup.
# See schedules.example.yaml for documentation on each cron.
# Replace YOUR_SLACK_DM_CHANNEL_ID and YOUR_GITHUB_USERNAME with your actual values.

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$HOME/Projects/project-manager}"

cat <<EOF
[crons] Session-only crons need scheduling. Please call CronCreate for each:

1. Daily coding digest — cron: "45 7 * * *"
   Command: bash ${PROJECT_DIR}/scripts/projects-digest.sh

2. Daily Slack pulse — cron: "0 16 * * *"
   Command: Read projects/_registry.md, all active project board.md and log.md files, and projects/_coding-activity.md. Send a detailed daily summary to Slack DM YOUR_SLACK_DM_CHANNEL_ID covering: per-project status, what was built/decided, specific blockers with context, and concrete next steps.

3. 1:1 prep — cron: "3 9 * * *"
   Command: Run bash ${PROJECT_DIR}/scripts/one-on-one-prep.sh and follow its instructions if a 1:1 is detected.

4. PR code review — cron: "23 14-21 * * 1-5"
   Command: Search for open PRs assigned to YOUR_GITHUB_USERNAME across your repos (exclude PRs you authored), invoke the code-review skill on each, and post a summary to Slack DM YOUR_SLACK_DM_CHANNEL_ID. If no PRs are waiting for review, do nothing.
EOF
