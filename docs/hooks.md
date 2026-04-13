# Hook Reference

Hooks are bash scripts that Claude Code executes automatically at defined trigger points. They run outside of Claude's context window — the scripts produce text output, and Claude reads that output as context at the start of the session or as a validation signal before/after writing a file.

All hooks live in `.claude/hooks/` and are configured in `.claude/settings.json`.

---

## How Hooks Are Configured

`.claude/settings.json` maps hook scripts to trigger types:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|resume",
        "hooks": [
          {
            "type": "command",
            "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/session-start.sh",
            "statusMessage": "Loading project status..."
          }
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Edit",
        "hooks": [{ "type": "command", "command": "...validate-log-entry.sh" }]
      },
      {
        "matcher": "Write",
        "hooks": [{ "type": "command", "command": "...protect-registry.sh" }]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [{ "type": "command", "command": "...sync-progress.sh" }]
      }
    ]
  }
}
```

**Exit code semantics for PreToolUse hooks:**
- Exit `0` — validation passed; the tool call proceeds
- Exit `2` — validation failed; the tool call is blocked and Claude sees the stderr message

**Linux note:** Several hooks use macOS-specific `date -v` syntax for date arithmetic. On Linux, replace `date -v-1d` with `date -d "1 day ago"`, `date -v-2d` with `date -d "2 days ago"`, and so on. The hooks include inline fallback comments marking these lines. See the customization notes under each hook for specifics.

---

## SessionStart Hooks

These run every time a session opens or resumes. They run in the order they appear in `settings.json`. Their stdout is injected into Claude's context at session start.

---

### session-start.sh

**Filename:** `.claude/hooks/session-start.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Loading project status...`

**What it does:**

Reads `projects/_registry.md` and counts projects by status. Counts in-progress tasks across every `board.md` file. Counts recent blocker log entries from today and yesterday.

Specifically:
- Counts registry rows matching `\[.*\](.*README.md)` — the markdown link pattern that only appears in data rows
- Counts rows containing `| active |`, `| planning |`, `| on-hold |` for per-status breakdown
- Parses each `board.md` with awk to count unchecked tasks in the `## In Progress` column
- Scans log files for lines matching `[blocker]` with today's or yesterday's date

**Output:**

```
Project Manager — 8 projects (5 active, 2 planning, 1 on hold) | 7 tasks in progress | 1 recent blockers

Commands: /gm /dash /triage /enrich /new-project /task /log /board /plan /standup /search /setup /run /weekly /eod /archive /handoff
```

If no registry file exists or no projects are tracked, it outputs a getting-started message instead.

**Customization notes:**
- The command list on the last line is hardcoded — update it if you add or rename commands
- The blocker lookback is today + yesterday; extend by adding more date variables and expanding `DATE_PATTERN`
- Plays `sounds/gamestart.mp3` at session start via `afplay` — remove or replace the `afplay` line if you do not want audio or are on Linux

**Linux note:** Replace `date -v-1d +%Y-%m-%d` with `date -d "yesterday" +%Y-%m-%d` on line computing `YESTERDAY`.

---

### recent-activity.sh

**Filename:** `.claude/hooks/recent-activity.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Reviewing recent activity...`

**What it does:**

Reads every project's `board.md` and `log.md` looking for activity from the last 2 days. For each project with any activity, it collects:

- **Recently completed tasks** — `- [x]` lines with `done:` dates matching today, yesterday, or the day before
- **In-progress tasks** — all unchecked tasks in the `## In Progress` column
- **Review tasks** — all tasks in the `## Review` column
- **Active blockers** — `[blocker]` log entries with recent dates
- **Recent log entries** — any `### YYYY-MM-DD` entry header matching the last 2 days, with its full content

Projects with no activity in that window are silently skipped.

**Output:**

Structured markdown with a per-project breakdown, prefixed with instructions for Claude to summarize conversationally:

```
# Recent Activity (last 2 days)

Review the following and give the user a brief summary of where they left off, what's in progress, and any blockers. Keep it conversational.

## Project Name (slug) — 45% complete

### Recently Completed
- [x] Task that was finished `done:2026-04-07`

### In Progress
- [ ] Current task `P1`

### Blockers
### 2026-04-07 16:30 — [blocker] Waiting on ABM access
...
```

**Customization notes:**
- The lookback is 2 days (`$TODAY`, `$YESTERDAY`, `$DAY_BEFORE`) — extend by adding more date variables to `DATE_PATTERN`
- The log entry parser uses awk to match `### YYYY-MM-DD` header lines and prints until a `---` separator — if your log format differs, adjust the awk pattern

**Linux note:** Replace `date -v-1d` with `date -d "1 day ago"` and `date -v-2d` with `date -d "2 days ago"` in the YESTERDAY and DAY_BEFORE lines.

---

### advisor-nudge.sh

**Filename:** `.claude/hooks/advisor-nudge.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Checking for advisor nudges...`

**What it does:**

Runs 7 automated checks across all project boards and logs. Outputs only the nudges that fire, up to 12 lines total to avoid noise.

**Check 1 — WIP overload:** Counts all unchecked tasks in every `## In Progress` column across all boards. If the total exceeds 3, fires a nudge.

**Check 2 — Overdue tasks:** For each board, scans unchecked tasks with `due:YYYY-MM-DD` metadata where the date is before today. Reports per-project with task name (truncated to 60 chars) and due date.

**Check 3 — Stale blockers:** Scans every `log.md` for `[blocker]` log entries. For each one, extracts the date from the entry header and calculates days elapsed using epoch arithmetic. If the blocker is 3+ days old, flags it.

**Check 4 — Dormant projects:** For each `log.md`, finds the most recent `### YYYY-MM-DD` header. If the latest entry is 5+ days old, flags the project as dormant.

**Check 5 — Stale goals:** Reads `goals.yaml` and extracts the `last_updated:` field. If it is 14+ days old, fires a nudge. Also counts any goals with `status: at_risk` or `status: behind` and reports the count.

**Check 6 — Newly unblocked tasks:** For every task with `blocked-by:` metadata in any board, searches all boards' Done columns for the referenced task text. If the blocking task is in Done, the dependent task is now unblocked and the nudge fires.

**Check 7 — Priority inversion:** Checks whether any board has P0 or P1 tasks in the Backlog column while also having P3 tasks in the In Progress column. If both conditions are true across any combination of boards, fires a nudge.

**Output example:**
```
[advisor] You have 5 tasks in progress. Consider finishing some before starting new work — a WIP limit of 3 helps maintain focus.
[advisor] Overdue tasks:
  - [jamf-migration] Create migration runbook (due 2026-03-28)
[advisor] Unresolved blockers aging out:
  - [saas-audit] Waiting on Finance approval (8 days)
```

**Customization notes:**
- WIP limit threshold is hardcoded at 3 — change `"$TOTAL_WIP" -gt 3` to your preferred limit
- Stale blocker threshold is 3 days — change `"$DAYS_OLD" -ge 3` in Check 3
- Dormant project threshold is 5 days — change `"$DAYS_DORMANT" -ge 5` in Check 4
- Goals staleness threshold is 14 days — change `"$GOALS_AGE" -ge 14` in Check 5
- Output is capped at 12 lines via `head -12` at the end — increase if you want more nudges
- Plays `sounds/retro-cartoon-jump.mp3` when nudges fire — remove `afplay` line if on Linux

**Linux note:** Replace all `date -j -f "%Y-%m-%d" "$DATE" "+%s"` calls with `date -d "$DATE" "+%s"`. This affects Check 3, Check 4, and Check 5.

---

### eod-reminder.sh

**Filename:** `.claude/hooks/eod-reminder.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Checking end-of-day status...`

**What it does:**

Checks the current hour using `date +%H`. If it is before 4pm (hour < 16), exits immediately with no output. After 4pm, it:

- Counts tasks marked done today (`- [x]` with `done:YYYY-MM-DD` matching today) across all boards
- Counts all log entries from today (lines matching `^### YYYY-MM-DD`) across all logs
- Counts specifically `[change]` log entries from today to detect logged vs. unlogged work
- Calculates potentially unlogged work as `tasks_done_today - change_entries_today`

**Output:**

```
[eod] You completed 4 task(s) today with 2 potentially unlogged. Run /eod to wrap up and capture gaps.
```

Or, if all tasks have corresponding change entries:

```
[eod] You completed 4 task(s) today. Run /eod to review your day and plan tomorrow.
```

Or, if no tasks were completed but log entries exist:

```
[eod] You have 3 log entries today. Run /eod to wrap up and plan tomorrow.
```

If none of the conditions are met (e.g., early session with no activity), the hook produces no output.

**Customization notes:**
- The hour threshold is `16` (4pm) — change to `15` for 3pm or `17` for 5pm
- The "unlogged" heuristic compares task completions to `[change]` entries — if you log completed tasks differently (e.g., with `[result]` instead), adjust the grep pattern for `CHANGE_ENTRIES_TODAY`

---

### weekly-reminder.sh

**Filename:** `.claude/hooks/weekly-reminder.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Checking weekly report status...`

**What it does:**

Gets the day of week using `date +%u` (1=Monday, 7=Sunday). If it is not Friday (5) or Monday (1), exits immediately. On trigger days:

- Loops over the past 7 days and counts log entries from each date across all `log.md` files
- Also counts tasks with `done:` dates in the past week across all boards
- Only fires if there is activity worth reporting (at least 1 log entry or 1 completed task)

**Output (Friday):**
```
[weekly] It's Friday. You have 12 log entries and 8 completed tasks this week. Run /weekly to generate your status report.
```

**Output (Monday):**
```
[weekly] It's Monday. Last week: 12 log entries, 8 tasks completed. Run /weekly if you haven't sent your status report yet.
```

**Customization notes:**
- Active days are hardcoded as `5` (Friday) and `1` (Monday) — change to other `%u` values to shift the reminder days
- The lookback is always 7 days — the date loop could be extended if you want to count activity over a longer period

**Linux note:** Replace `date -v-${i}d +%Y-%m-%d` with `date -d "$i days ago" +%Y-%m-%d` inside the loops that compute `CHECK_DATE`.

---

### archive-suggestion.sh

**Filename:** `.claude/hooks/archive-suggestion.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Checking for archivable projects...`

**What it does:**

Reads the registry and log files to identify projects that should probably be archived.

**Check 1 — Done status in active registry:** Greps the registry for rows containing `| done |`. For each match, extracts the project slug from the README link pattern `([slug]/README.md)`. Lists them as candidates for `/archive`.

**Check 2 — Dormant for 30+ days:** For each `log.md` file, finds the most recent `### YYYY-MM-DD` header. If the latest activity is 30+ days ago (calculated via epoch seconds), adds it to the dormant list. Projects already flagged as done are excluded to avoid double-reporting.

**Output:**
```
[archive] Completed projects still in active registry:
  - old-vendor-eval
  Run /archive {slug} to move them to the archive.

[archive] Deeply dormant projects (30+ days inactive):
  - legacy-ticketing (47 days inactive)
  Consider archiving with /archive {slug} or updating status.
```

**Customization notes:**
- The dormancy threshold is 30 days — change `"$DAYS_DORMANT" -ge 30` to your preferred value
- The hook skips slugs starting with `_` to avoid processing `_registry.md` and `_archive/` directories

**Linux note:** Replace `date -j -f "%Y-%m-%d" "$LATEST_DATE" "+%s"` with `date -d "$LATEST_DATE" "+%s"`.

---

### worktree-status.sh

**Filename:** `.claude/hooks/worktree-status.sh`
**Trigger:** SessionStart (`startup|resume`)
**Status message:** `Scanning workspace...`

**What it does:**

Scans every directory in `~/Projects/`. For each directory that contains a `.git` file or directory (is a git repo), it:

- Runs `git worktree list` and counts the result lines. If there is more than 1 line (more than just the main worktree), collects the non-main worktree entries with their branch names.
- Runs `git status --porcelain` and counts output lines. If the count is greater than 0, records the repo name, change count, and current branch.

Only produces output when there is something to report.

**Output:**
```
# Workspace Status

Active worktrees:
- jamf-mcp-server: focus-jamf-2026-04-06

Uncommitted changes:
- security-ops: 5 modified files on feature/okta-scim
- project-manager: 3 modified files on main
```

**Customization notes:**
- The scan root is hardcoded as `$HOME/Projects` — change this variable if your repos live elsewhere
- The hook uses `basename "$dir"` for the repo name display — if you want full paths, replace with `echo "$dir"`
- Non-git directories (no `.git`) are silently skipped

---

## PreToolUse Hooks

These run before Claude calls a tool. If they exit with code 2, the tool call is blocked.

---

### validate-log-entry.sh

**Filename:** `.claude/hooks/validate-log-entry.sh`
**Trigger:** PreToolUse on `Edit`
**Status message:** (shown as part of the Edit tool flow)

**What it does:**

Reads the JSON input from stdin using `jq` to extract `tool_input.file_path` and `tool_input.new_string`. If the file path does not match `*/projects/*/log.md`, exits immediately with code 0 (no-op).

For log.md edits, runs tag-specific validation on the new content:

**`[decision]` entries** — requires all four fields:
- `**Decision:**`
- `**Context:**`
- `**Rationale:**`
- `**Impact:**`

If any are missing, exits 2 with the message: `Decision log entry is missing required fields: {missing}. Decision entries must include Decision, Context, Rationale, and Impact sections.`

**`[blocker]` entries** — requires more than 2 lines. Short single-line blockers are rejected with: `Blocker entries should include what is blocked and what would unblock it. Add more detail.`

**`[change]` entries (non-trivial)** — if the entry is more than 2 lines long, requires:
- `**What:**`
- `**Where:**`
- `**How to revert:**`

Short single-line change entries are allowed through without template enforcement.

**`[research]` entries (substantial)** — if the entry is more than 5 lines long, requires at least one of:
- `**Conclusion:**`
- `**Findings:**`

**Output on failure:** Plays `sounds/retro-fart.mp3` via `afplay`, then writes the validation error to stderr, then exits 2.

**Customization notes:**
- Line count thresholds (2 for blocker, 2 for change, 5 for research) can be adjusted to be more or less strict
- The required field labels (e.g., `**Decision:**`) are matched with `grep -q` — if you rename the template fields, update the grep patterns here
- Remove the `afplay` line if you are on Linux or do not want audio
- To disable validation for a specific tag, remove that tag's block from the script

---

### protect-registry.sh

**Filename:** `.claude/hooks/protect-registry.sh`
**Trigger:** PreToolUse on `Write`
**Status message:** `Validating registry...`

**What it does:**

Reads the JSON input from stdin using `jq` to extract `tool_input.file_path` and `tool_input.content`. If the file path does not end with `/projects/_registry.md`, exits immediately with code 0 (no-op).

For registry writes, checks that the content contains:

1. The string `# Project Registry` — the required file title
2. The string `| Project | Status | Priority | Progress | Next Milestone |` — the required table header

If either is missing, exits 2 with a message explaining what is missing and that the write was aborted to prevent data loss.

**Output on failure:** Plays `sounds/retro-fart.mp3` via `afplay`, then writes the error to stderr, then exits 2.

**Customization notes:**
- If you rename the registry header or add/remove table columns, update the two `grep -q` patterns to match your actual header strings
- Remove the `afplay` line if you are on Linux

---

## PostToolUse Hooks

These run after Claude calls a tool. They cannot block the write — they only react to it.

---

### sync-progress.sh

**Filename:** `.claude/hooks/sync-progress.sh`
**Trigger:** PostToolUse on `Edit|Write`
**Status message:** `Syncing progress...`

**What it does:**

Reads the JSON input from stdin using `jq` to extract `tool_input.file_path`. If the path does not match `*/projects/*/board.md`, exits immediately (no-op).

For board.md writes:

1. **Extracts the slug** from the path using sed: `s|.*/projects/([^/]*)/board.md|\1|`
2. **Reads previous progress** from `README.md` by extracting the existing percentage
3. **Counts total tasks** — lines matching `^\- \[[ x]\]` (both checked and unchecked)
4. **Counts done tasks** — lines matching `^\- \[x\]`
5. **Calculates progress** — `(done * 100) / total` (integer division)
6. **Updates README.md** — replaces the `| **Progress** | XX% |` table row using `sed -i ''`
7. **Updates registry** — finds the row containing the slug and replaces the `| XX% |` progress column using `sed -i ''`
8. **Plays a completion sound** if progress increased and at least one task is done

**Customization notes:**
- The README progress pattern is `| \*\*Progress\*\* | [0-9]*% |` — if your README uses a different format for the progress field, update this sed pattern
- The registry update pattern is `/{SLUG}/s/| [0-9]*% |/| ${PROGRESS}% |/` — it targets the first `| XX% |` in the project's row; if your registry has percentage values in multiple columns, this may need to be more specific
- The completion sound (`sounds/ready-set-go-sound.mp3`) fires via `afplay` — remove or replace on Linux

**Linux note:** `sed -i ''` is macOS syntax. On Linux, use `sed -i` (no empty string argument).
