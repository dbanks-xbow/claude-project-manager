#!/usr/bin/env bash
# one-on-one-prep.sh — Check today's calendar for 1:1s and trigger prep if found
#
# Requires:
#   - gcloud CLI authenticated with application-default credentials
#   - GCP_PROJECT_ID env var set (or hardcode your project ID below)
#   - Replace YOUR_SLACK_DM_CHANNEL_ID below with your actual Slack DM channel ID
#
# To find your Slack DM channel ID: open Slack in browser, go to your DM with yourself,
# and copy the channel ID from the URL (starts with 'D').

set -euo pipefail

# GCP project for quota/billing — set via env var or replace with your project ID
GCP_PROJECT_ID="${GCP_PROJECT_ID:-your-gcp-project-id}"

# Replace with your Slack DM channel ID (find via Slack URL or API)
SLACK_DM_CHANNEL="YOUR_SLACK_DM_CHANNEL_ID"

TOKEN=$(gcloud auth application-default print-access-token 2>/dev/null) || {
  echo "[one-on-one-prep] gcloud auth failed — skipping"
  exit 0
}

TODAY_START=$(date -u +%Y-%m-%dT00:00:00Z)
TODAY_END=$(date -u +%Y-%m-%dT23:59:59Z)

EVENTS=$(curl -s \
  -H "Authorization: Bearer $TOKEN" \
  -H "X-Goog-User-Project: ${GCP_PROJECT_ID}" \
  "https://www.googleapis.com/calendar/v3/calendars/primary/events?timeMin=${TODAY_START}&timeMax=${TODAY_END}&singleEvents=true&orderBy=startTime")

# Look for 1:1 or sync meetings (case-insensitive)
MATCH=$(echo "$EVENTS" | python3 -c "
import json, sys, datetime, re

data = json.load(sys.stdin)
events = data.get('items', [])
keywords = ['1:1', '1-1', 'one on one', 'one-on-one', 'sync']

matches = []
for e in events:
    summary = e.get('summary', '')
    if any(k.lower() in summary.lower() for k in keywords):
        start = e.get('start', {}).get('dateTime', '')
        if 'T' in start:
            dt = datetime.datetime.fromisoformat(start)
            time_str = dt.strftime('%-I:%M %p')
        else:
            time_str = 'All day'
        attendees = [a.get('email') for a in e.get('attendees', []) if not a.get('self')]
        matches.append(f'{time_str} — {summary} (with: {\", \".join(attendees[:3]) if attendees else \"no external attendees\"})')

for m in matches:
    print(m)
" 2>/dev/null)

if [ -z "$MATCH" ]; then
  exit 0
fi

echo "1:1 detected today:"
echo "$MATCH"
echo ""
echo "Please prepare a 1:1 agenda using context from: projects/_registry.md, each active project's board.md and log.md, goals.yaml. Format as a Slack-friendly 1:1 prep message (bullets, *bold*, no tables) covering: recent progress, in-progress work, blockers, and suggested talking points. Send to Slack DM ${SLACK_DM_CHANNEL}."
