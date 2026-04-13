# Slash Command Reference

All commands are invoked inside Claude Code. Type the command and Claude dispatches it to the appropriate agent. Parameters in `{braces}` are required; parameters in `[brackets]` are optional.

---

## /gm

**What it does:** Morning briefing — one screen covering your calendar, active projects, tasks due today, quarterly goals, inbox highlights, and a focus recommendation for the day.

**Usage:**
```
/gm
```

**What it covers:**
- Calendar events for today (times, attendees, back-to-back flags) — requires Google Workspace MCP
- Active projects: tasks in progress, tasks due today, overdue tasks, recent blockers and milestones
- Quarterly goals from `goals.yaml` with current progress and at-risk flags
- Inbox scan: Slack mentions, Gmail unread, Notion recently updated pages, Front open conversations — uses whichever MCP servers are connected
- Workspace scan: `~/Projects/` repos with recent commits, uncommitted changes, active worktrees
- Focus recommendation: top 3 things to prioritize based on urgency, deadlines, and goal alignment

**Integrations:** Google Workspace (Calendar, Gmail), Slack, Notion, Front — all optional; any missing connection is silently skipped.

**Agent:** chief-of-staff

---

## /dash

**What it does:** Project dashboard — a table of all tracked projects showing status, priority, progress percentage, and next milestone. Includes workspace stats and goal summary.

**Usage:**
```
/dash
/dash --slack
```

**Flags:**
- `--slack` — reformats for Slack and posts to `#project-updates`

**Output includes:** registry table, goal progress bars, workspace summary (tracked repos, active worktrees, repos with uncommitted changes), total task and blocker counts.

**Integrations:** Slack (with `--slack`)

**Agent:** project-manager

---

## /triage

**What it does:** Scan connected inboxes (Slack, Gmail, Notion, Front), classify every item by urgency, cross-reference with active projects, and draft responses. Nothing is sent without your explicit approval.

**Usage:**
```
/triage
/triage quick
/triage digest
/triage full
```

**Modes:**
- `quick` — Tier 1 items only (respond now); no drafts
- `digest` — One-line summaries per item, grouped by tier; no drafts
- `full` (default) — Complete triage with context, project cross-references, and drafted responses for Tier 1 and Tier 2

**Tiers:**
- **Tier 1 — Respond Now:** Direct questions, blocking requests, time-sensitive asks, escalations
- **Tier 2 — Handle Today:** FYIs needing acknowledgment, end-of-day deadlines, threads where input helps
- **Tier 3 — FYI / Archive:** Broadcasts, CC threads where you are not needed, automated notifications

After presenting drafts, Claude waits for you to say `send 1`, `send 1,2,3`, `edit 2`, or `skip`.

**Integrations:** Slack, Gmail (Google Workspace), Notion, Front — all optional

**Agent:** chief-of-staff

---

## /eod

**What it does:** End-of-day wrap-up — reviews what you completed today, detects tasks that were marked done without a corresponding log entry, plans tomorrow's top priorities, and flags workspace cleanup needs.

**Usage:**
```
/eod
/eod --commit
```

**Flags:**
- `--commit` — stages all changes in `projects/` and `contacts/`, commits with today's summary, and prompts before pushing

**What it checks:**
- All log entries and completed tasks from today's date
- Tasks marked done without a matching `[change]` log entry (flagged as gaps)
- Top 3 highest-priority unfinished tasks for tomorrow
- Tasks due tomorrow or next business day
- Repos in `~/Projects/` with uncommitted changes
- Worktrees open more than 24 hours with no recent commits

**Agent:** chief-of-staff

---

## /new-project

**What it does:** Create and scaffold a new tracked project. Checks `~/Projects/` for an existing repo to link. If none exists, scaffolds a new git repo there. Writes three tracking files and adds a row to the registry.

**Usage:**
```
/new-project "Project Name"
/new-project "Project Name" --priority P1
/new-project "Project Name" --description "Brief description" --template migration
```

**Flags:**
- `--priority` — P0, P1, P2, P3 (default: P2)
- `--description` — short description written into the README
- `--template` — which template to use (default: `default`)

**Templates:**

| Template | Use Case | Board comes pre-populated with |
|----------|----------|-------------------------------|
| `default` | Generic projects | Empty columns |
| `migration` | System/platform migrations | Audit, pilot, rollout, cutover, decommission phases |
| `vendor-eval` | Vendor evaluations | Requirements, RFP, demos, POC, security review, procurement |
| `security-audit` | Security audits | Scope, inventory, assess, findings, remediate, verify |
| `incident` | Incident response | Detect, triage, contain, eradicate, recover, post-mortem |

**Output:** Three tracking files (`README.md`, `board.md`, `log.md`) in `projects/{slug}/`, registry updated, repo linked or created at `~/Projects/{slug}`.

**Agent:** project-manager

---

## /plan

**What it does:** AI-powered project planning — takes a natural language description and generates concrete goals, milestones with target dates, and a full task backlog. Writes everything to the project's tracking files.

**Usage:**
```
/plan "Description of what needs to be accomplished"
/plan "Description" --project {slug}
```

**Flags:**
- `--project` — existing project slug to plan into; if omitted, creates a new project first

**What it produces:**
- 3–5 measurable goals written to `README.md`
- Milestones with target dates
- Task backlog in `board.md` with priorities and tags
- A `[note]` log entry documenting the plan

**Agent:** project-manager

---

## /log

**What it does:** Add a structured log entry to a project. Each tag type has a specific template that the validator hook enforces.

**Usage:**
```
/log {project-slug} {tag} "Entry title or content"
/log {project-slug} {tag} "Entry title" --slack
```

**Tags:**

| Tag | Purpose | Template enforced |
|-----|---------|------------------|
| `note` | Quick observations, FYIs, status updates | Freeform |
| `decision` | Chose one option over another | Decision / Context / Rationale / Impact |
| `research` | Investigation, comparisons, troubleshooting | Question / Findings / Conclusion |
| `change` | Config change, deployment, script run | What / Where / How to revert |
| `result` | Outcome of an action or experiment | Freeform |
| `blocker` | Something stopping progress | What's blocked + unblock path |
| `milestone` | Checkpoint reached | Freeform |

**Flags:**
- `--slack` — posts the entry to `#project-updates` (recommended for `blocker` and `milestone` tags)

**Format:** Entries are inserted at the top of the `## Log` section with a timestamp: `### YYYY-MM-DD HH:MM — [tag] Title`

**Integrations:** Slack (with `--slack`)

**Agent:** documenter

---

## /board

**What it does:** Display the kanban board for a project. Shows all columns with task counts and flags any blocked tasks.

**Usage:**
```
/board {project-slug}
```

**What it shows:**
- All five columns: Backlog, Research, In Progress, Review, Done
- Task counts per column
- `BLOCKED` indicator on any task whose `blocked-by:` dependency is not yet in the Done column
- Summary line: `X backlog | Y research | Z in-progress | W review | V done | N total | Progress: XX% | B blocked`

**Agent:** tasker

---

## /task

**What it does:** Create, move, complete, and filter tasks on a project's kanban board.

**Usage:**
```
/task add {project-slug} "Task description" [P1|P2|P3] [#tag] [due:YYYY-MM-DD] [recur:weekly|monthly|quarterly] [blocked-by:Task text]
/task move {project-slug} "Task description" {target-column}
/task done {project-slug} "Task description"
/task list {project-slug} [--priority P1] [--tag #tag] [--column in-progress] [--blocked]
```

**Actions:**
- `add` — adds task to Backlog (default). Checks `goals.yaml` and flags if the task does not align with any active goal.
- `move` — moves a task to `backlog`, `research`, `in-progress`, `review`, or `done`
- `done` — checks the checkbox, adds `done:YYYY-MM-DD`, moves to Done column, updates progress. If the task has `recur:`, auto-creates the next instance with the updated due date. Checks all boards for tasks `blocked-by:` this task and flags newly unblocked work.
- `list` — filter tasks by priority, tag, column, or blocked status

**Task metadata syntax:**
```
- [ ] Task description `P1` `#tag` `due:2026-05-01`
- [ ] Recurring task `P2` `#security` `due:2026-05-01` `recur:monthly`
- [ ] Blocked task `P1` `blocked-by:Other task description`
- [x] Completed task `P2` `done:2026-04-08`
```

**Recurrence intervals:** `weekly` (+7 days), `monthly` (+30 days), `quarterly` (+90 days)

**Agent:** tasker

---

## /standup

**What it does:** Generate a standup summary from recent activity across all projects. Covers completed work, in-progress tasks, blockers, up-next priorities, and goal progress.

**Usage:**
```
/standup
/standup --days 3
/standup --slack
/standup --days 2 --slack
```

**Flags:**
- `--days N` — how many days back to look (default: 1, since last business day)
- `--slack` — reformats and posts to `#project-updates`

**Sections:** Completed, In Progress, Blockers, Up Next, Goals Progress

**Integrations:** Slack (with `--slack`)

**Agent:** tasker

---

## /weekly

**What it does:** Generate a weekly summary report for stakeholders — completed work, decisions made, blockers resolved and open, project progress deltas, and next week's focus.

**Usage:**
```
/weekly
/weekly --project {slug}
/weekly --slack
```

**Flags:**
- `--project {slug}` — limit the report to one project
- `--slack` — post to `#project-updates`

**Looks back:** 7 days of log entries and tasks with `done:` dates in the past week.

**Sections:** Highlights, Completed (grouped by project), Decisions, Blockers (resolved + open), Progress table, Goal Progress, Next Week Focus

**Integrations:** Slack (with `--slack`)

**Agent:** documenter

---

## /search

**What it does:** Search across all project logs, boards, and notes for a keyword or phrase. Returns results grouped by project with surrounding context.

**Usage:**
```
/search "query"
/search "query" --project {slug}
/search "query" --type logs
/search "query" --slack
```

**Flags:**
- `--project {slug}` — limit search to one project
- `--type logs|tasks|all` — filter by content type (default: all)
- `--slack` — also search Slack for the same query; suggests `/capture` for relevant threads

**Agent:** documenter

---

## /enrich

**What it does:** Manage vendor contacts in `contacts/*.md`. Flags vendors overdue for check-ins based on tier cadence, surfaces upcoming renewals, and optionally scans Slack/email for recent interactions with each vendor.

**Usage:**
```
/enrich
/enrich stale
/enrich renewals
/enrich all
/enrich "Vendor Name"
```

**Modes:**
- `stale` (default) — list vendors whose last check-in exceeds their tier cadence
- `renewals` — show contracts renewing in the next 90 days
- `all` — full scan: update every vendor file from available channels, check staleness and renewals
- `"Vendor Name"` — enrich a specific vendor; if no file exists, offer to create one

**Tier cadences:**

| Tier | Label | Check-in Cadence |
|------|-------|-----------------|
| T1 | Critical | 30 days |
| T2 | Important | 90 days |
| T3 | Peripheral | 180 days |

**Vendor files** live at `contacts/{vendor-slug}.md`. Each file tracks: account rep, product, tier, contract details, renewal date, escalation path, interaction history, and talking points.

**Integrations:** Slack, Gmail — used to scan for recent interactions when in `all` mode or enriching a specific vendor

**Agent:** chief-of-staff

---

## /archive

**What it does:** Move a completed project out of the active registry into `projects/_archive/`, restore a previously archived project, or list what is archived.

**Usage:**
```
/archive {slug}
/archive --list
/archive --restore {slug}
```

**What archive does:**
1. Moves `projects/{slug}/` to `projects/_archive/{slug}/` — no data is lost
2. Removes the row from `projects/_registry.md`
3. Adds a row to `projects/_archive/_index.md` with final status and progress

**What restore does:**
1. Moves the directory back to `projects/{slug}/`
2. Removes from the archive index
3. Re-adds to the registry with status `on-hold`

**Agent:** project-manager

---

## /setup

**What it does:** System health check — verifies MCP server connections, required files, hook scripts, agent definitions, and command files. Prints a status table and specific remediation steps for anything missing or broken.

**Usage:**
```
/setup
```

**What it checks:**
- MCP servers: Slack, Google Workspace (Gmail, Calendar, Drive), Notion — reports Connected / Not Authenticated / Not Installed per service
- Core files: `CLAUDE.md`, `goals.yaml`, `projects/_registry.md`, `contacts/`, `schedules.yaml`
- Hooks: all 6 scripts in `.claude/hooks/`, verifies they are executable
- Agents: all 5 files in `.claude/agents/`
- Commands: all command files in `.claude/commands/`

**Note:** Setup only reads and reports — it does not install or configure anything automatically.

**Agent:** chief-of-staff

---

## /run

**What it does:** Execute a task by spawning a team of specialized agents to do the actual work in parallel — research, build scripts/configs, write documentation — and save outputs to `projects/{slug}/artifacts/`.

**Usage:**
```
/run {project-slug} "Task description or search text"
/run {project-slug} "Task description" --dry-run
/run {project-slug} "Task description" --worktree
```

**Flags:**
- `--dry-run` — show the execution plan without starting any agents
- `--worktree` — spawn writing agents in isolated git worktrees to prevent file conflicts; each gets its own branch and merges back on completion

**How it works:**
1. Fuzzy-matches the text against the project board to find the task
2. Gathers full project context (README, log, linked repo state, goals, vendor contacts)
3. Presents an execution plan with team composition and confirms before starting
4. Spawns agents based on task complexity: researcher (web research, API docs), builder (scripts, configs), writer (reports, runbooks)
5. Collects artifacts in `projects/{slug}/artifacts/`, logs a `[result]` entry, and offers to mark the task done

**Artifact types:** reports, scripts, configs, runbooks, templates — all saved with descriptive kebab-case filenames under `artifacts/`

**Agent:** project-manager (coordinates); spawns researcher, builder, writer subagents

---

## /retro

**What it does:** Retrospective analysis of your work patterns — task flow, logging discipline, WIP trends, project health, and velocity — with specific actionable suggestions grounded in your actual data.

**Usage:**
```
/retro
/retro {project-slug}
/retro --week
/retro --tasks
/retro --logging
```

**Flags:**
- `{project-slug}` — focus on one project
- `--week` — limit analysis to the past 7 days
- `--tasks` — focus on task flow: stale tasks, WIP limits, velocity
- `--logging` — focus on logging discipline: decision coverage, entry frequency

**Output:** What's working well, needs attention, numbered suggestions, and a metrics summary (tasks completed, WIP count, average days in progress, unresolved blockers). Observations are also written to `projects/_observations.md` for tracking over time.

**Agent:** advisor

---

## /capture

**What it does:** Pull a Slack thread into a structured log entry. Claude reads the thread, determines the best tag based on content, synthesizes it into the appropriate template format, and inserts it at the top of the project log.

**Usage:**
```
/capture "https://slack.com/archives/C123/p1234567890" {project-slug}
/capture "the Jamf discussion in #it-infra" {project-slug} --tag decision
/capture "#it-infra DEP enrollment thread" {project-slug} --tag research
```

**Flags:**
- `--tag` — force a specific log tag; if omitted, Claude auto-detects from thread content

**Auto-detection logic:**
- Thread where a choice was made → `[decision]`
- Thread with investigation or troubleshooting → `[research]`
- Thread about a deployment or config change → `[change]`
- Thread about outcomes or results → `[result]`
- General discussion → `[note]`

**Source attribution:** Each captured entry includes `_Captured from Slack: #channel-name, YYYY-MM-DD_` at the bottom.

**Integrations:** Slack (required)

**Agent:** documenter

---

## /focus

**What it does:** Open an isolated git worktree in a tracked project's real repo for focused work. Changes stay on a branch until you explicitly merge them back. Prevents accidental commits to main during exploratory work.

**Usage:**
```
/focus {slug}
/focus {slug} {branch-name}
/focus done
/focus discard
/focus status
```

**Subcommands:**
- `/focus {slug}` — create a worktree and enter it; shows current board context
- `/focus {slug} {branch-name}` — use a custom branch name (default: `focus-{slug}-{date}`)
- `/focus done` — commit changes, merge back to main, remove the worktree, log a `[change]` entry
- `/focus discard` — abandon changes and remove the worktree (asks for confirmation first)
- `/focus status` — list all active worktrees across all tracked projects

**Requires:** The project must have a linked repo (`repo:` field in `projects/{slug}/README.md` pointing to a path in `~/Projects/`).

**Agent:** chief-of-staff

---

## /handoff

**What it does:** Generate a comprehensive knowledge transfer document for a project. Synthesizes the README, board, and full log history into a structured handoff that covers current state, all decisions, completed work, remaining tasks, risks, research findings, and key contacts.

**Usage:**
```
/handoff {slug}
/handoff {slug} --output docs/handoff.md
```

**Flags:**
- `--output` — custom output path (default: `projects/{slug}/artifacts/handoff-{slug}-{date}.md`)

**Sections in the output document:** Executive Summary, Current State table, Key Decisions (from `[decision]` entries), What's Been Done (completed tasks + `[change]` entries), What's Left (remaining tasks by column), Known Risks and Blockers, Important Research (from `[research]` entries), Key Contacts (cross-referenced from `contacts/`), How to Revert (aggregated from change entries).

**Agent:** documenter
