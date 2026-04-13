# Architecture

This document explains how the Claude Project Manager works under the hood — the three layers it is built on, how the files are organized, how a slash command flows from input to output, how hooks run, and what each agent does.

---

## The Three Layers

### Layer 1 — Data Layer

Every piece of project information lives in plain markdown files committed to git. There is no database.

```
projects/
├── _registry.md          # Master index — all projects in one table
├── {slug}/
│   ├── README.md         # Goals, milestones, status, risks, repo link
│   ├── board.md          # Kanban board — tasks as checkboxes
│   └── log.md            # Reverse-chronological structured entries
└── _archive/
    ├── _index.md         # Index of archived projects
    └── {slug}/           # Archived tracking files preserved intact

contacts/                 # One .md file per vendor
goals.yaml                # Quarterly objectives and key results
```

**Why markdown in git?** Because it is searchable with grep, diffable with git, editable in any editor, and readable without any tooling. If Claude Code disappears tomorrow, all your project data is still there.

The registry (`projects/_registry.md`) is a markdown table that caches key fields from every project — status, priority, progress percentage, next milestone, and the path to the linked repo in `~/Projects/`. It is the starting point for `/dash`, `/gm`, `/standup`, and the session-start hook.

### Layer 2 — Application Layer

**Claude Code + `CLAUDE.md`** is the application. There is no server, no process to run, no daemon to manage. When you open Claude Code in the project directory, Claude reads `CLAUDE.md` and that file defines everything: data conventions, task syntax, log entry formats, agent roles, natural language command mappings, output formats for every command, and the principles guiding Claude's behavior.

**Slash commands** are `.md` files in `.claude/commands/`. When you type `/log`, Claude reads `.claude/commands/log.md`. That file defines the parameters, which agent to delegate to, what templates to use, and what the output should look like. Changing a command means editing its `.md` file — no code to compile, no services to restart.

**Natural language** also works. `CLAUDE.md` maps phrases to commands: "What's going on?" triggers `/dash`, "I decided to..." triggers `/log {project} decision`, "Good morning" triggers `/gm`. You can type in any style.

### Layer 3 — Automation Layer

**Hooks** are bash scripts that Claude Code executes automatically at defined trigger points. They run outside of Claude's context window — they are shell scripts that produce text output, which Claude then reads and incorporates into the session. Three hook types are active:

- **SessionStart hooks** — run when a session opens; surface project state, recent activity, and nudges without you having to ask
- **PreToolUse hooks** — run before Claude writes a file; can validate content and abort the write with exit code 2 if validation fails
- **PostToolUse hooks** — run after Claude writes a file; used to keep derived data (progress percentages) in sync

**MCP servers** extend Claude's tool access to external services. They are configured in `.mcp.json` and provide tools like `slack_send_message`, `gws_calendar_list_events`, or `notion_search`. Commands check whether specific tools are available before using them and skip gracefully if they are not. No MCP server is required for the core system to function.

---

## File Structure

```
~/Projects/project-manager/
│
├── CLAUDE.md                       # System brain — all rules and conventions
├── goals.yaml                      # Quarterly objectives (source of truth for priorities)
├── schedules.yaml                  # Optional: cron/automation config
│
├── .mcp.json                       # MCP server config (gitignored — contains secrets)
│
├── .claude/
│   ├── settings.json               # Hook trigger configuration
│   ├── commands/                   # One .md file per slash command
│   │   ├── gm.md
│   │   ├── dash.md
│   │   ├── log.md
│   │   └── ...
│   ├── hooks/                      # Bash scripts (SessionStart / PreToolUse / PostToolUse)
│   │   ├── session-start.sh
│   │   ├── recent-activity.sh
│   │   ├── advisor-nudge.sh
│   │   ├── eod-reminder.sh
│   │   ├── weekly-reminder.sh
│   │   ├── archive-suggestion.sh
│   │   ├── worktree-status.sh
│   │   ├── validate-log-entry.sh
│   │   ├── protect-registry.sh
│   │   └── sync-progress.sh
│   └── agents/                     # Agent role definitions
│       ├── project-manager.md
│       ├── chief-of-staff.md
│       ├── documenter.md
│       ├── advisor.md
│       └── tasker.md
│
├── projects/
│   ├── _registry.md                # Master index of all active projects
│   ├── {slug}/
│   │   ├── README.md               # repo: frontmatter, goals, milestones, risks
│   │   ├── board.md                # Kanban board
│   │   ├── log.md                  # Structured log
│   │   └── artifacts/             # Output from /run (scripts, reports, configs)
│   └── _archive/
│       ├── _index.md
│       └── {slug}/
│
├── contacts/                       # Vendor CRM — one file per vendor
│   └── {vendor-slug}.md
│
├── templates/                      # Project scaffolding templates
│   ├── default/
│   ├── incident/
│   ├── migration/
│   ├── security-audit/
│   └── vendor-eval/
│
└── scripts/                        # Utility scripts (1:1 prep, digest, etc.)
```

**`~/Projects/`** is separate from the project manager repo itself. This is where the real code lives:

```
~/Projects/
├── project-manager/          # This repo (tracking files, hooks, commands)
├── jamf-mcp-server/          # A real repo — linked by projects/jamf-mcp-server/README.md
├── security-ops/             # Another real repo
└── ...
```

The `repo:` field in each project's `README.md` frontmatter points to the real repo path. Commands like `/focus`, `/run`, and `/gm` use this to find where the actual code lives.

---

## How a Slash Command Works

Tracing `/log jamf-migration decision "We chose DEP re-enrollment"` from input to output:

1. **You type the command.** Claude Code intercepts it and reads `.claude/commands/log.md`.

2. **Claude reads the command file.** It finds: delegate to the `documenter` agent; validate the project exists; use the decision template; insert at the top of the log file.

3. **Claude spawns the documenter agent.** The agent's role is defined in `.claude/agents/documenter.md` — it knows the log entry formats, the field requirements for each tag, and where entries go.

4. **The agent reads the project log.** It opens `projects/jamf-migration/log.md` and finds the `## Log` header.

5. **The agent generates the entry.** For a `[decision]` tag, the template requires Decision, Context, Rationale, and Impact sections. If the inline content is too brief to fill all fields, the agent asks for the missing details.

6. **PreToolUse hook fires before the write.** `validate-log-entry.sh` reads the incoming content. For a `[decision]` entry, it checks for all four required sections. If any are missing, it exits with code 2 — the write is blocked, and Claude shows the validation error.

7. **The write goes through.** The entry is inserted at the top of the `## Log` section, above existing entries (reverse-chronological order).

8. **PostToolUse hook does not fire.** `sync-progress.sh` only acts on `board.md` files, so this log write does not trigger it.

9. **The agent confirms.** The formatted entry is displayed in the terminal.

---

## Hooks

Hooks are bash scripts configured in `.claude/settings.json`. Claude Code executes them at specific trigger points. Their stdout is fed back into the Claude session as context.

### Hook trigger types

**SessionStart** — fires when a session opens or resumes. The `matcher` field uses `startup|resume`. The system registers 7 SessionStart hooks that run in sequence.

**PreToolUse** — fires before Claude calls a specific tool. The `matcher` targets a tool name (e.g., `Edit`, `Write`). If the hook exits with code 2, the tool call is aborted and Claude sees the stderr message.

**PostToolUse** — fires after Claude calls a specific tool. Uses the same matcher syntax. Cannot abort the tool call — only reacts to what was written.

### The 7 SessionStart hooks

| Hook | What it does |
|------|-------------|
| `session-start.sh` | Reads the registry. Prints project count, active/planning/on-hold breakdown, in-progress task count, and recent blocker count. Shows the full command list. |
| `recent-activity.sh` | Reads every board and log from the last 48 hours. Outputs structured context: recently completed tasks, in-progress tasks, review tasks, blockers, and recent log entries — grouped by project. Claude uses this to give you a conversational brief. |
| `advisor-nudge.sh` | Runs 7 checks: WIP overload (>3 in-progress tasks), overdue tasks, stale blockers (3+ days old), dormant projects (5+ days no log activity), stale goals (14+ days since `last_updated`), at-risk goals, newly unblocked tasks (blocked-by dependency now in Done), and priority inversions (P3 in-progress while P1 waits in backlog). Outputs only the most important nudges (top 12 lines). |
| `eod-reminder.sh` | Only runs after 4pm. Counts tasks completed today and `[change]` log entries for today. If there are completed tasks without matching log entries, flags them as potentially unlogged. Prompts for `/eod`. |
| `weekly-reminder.sh` | Only runs on Fridays (day 5) and Mondays (day 1). Checks whether there is log activity or completed tasks worth reporting this week. If yes, prompts for `/weekly`. |
| `archive-suggestion.sh` | Scans the registry for projects with `done` status still in the active registry. Scans log files for projects with no activity in 30+ days. Suggests running `/archive {slug}` for both. |
| `worktree-status.sh` | Scans every directory in `~/Projects/`. For each git repo, checks for active worktrees (more than just the main one) and uncommitted changes. Only outputs if there is something to report. |

### The 2 PreToolUse hooks

| Hook | Trigger | What it validates |
|------|---------|------------------|
| `validate-log-entry.sh` | Edit on any `log.md` file | Checks tag-specific template requirements: `[decision]` must have Decision/Context/Rationale/Impact; `[blocker]` must have more than 2 lines; non-trivial `[change]` entries must have What/Where/How to revert; substantial `[research]` entries must have Findings or Conclusion. Blocks the write (exit 2) if validation fails. |
| `protect-registry.sh` | Write to `_registry.md` | Checks that the incoming content contains the `# Project Registry` header and the table header line. Blocks the write (exit 2) if either is missing, preventing accidental data loss from a malformed registry overwrite. |

### The 1 PostToolUse hook

| Hook | Trigger | What it does |
|------|---------|-------------|
| `sync-progress.sh` | Edit or Write on any `board.md` file | Counts total tasks (`- [ ]` and `- [x]`) and completed tasks (`- [x]`). Calculates `(done / total) * 100`. Updates the progress percentage in the project's `README.md` and in the registry row. Plays a completion sound if progress increased. |

---

## Agents

Five specialized agents handle different categories of work. They are defined in `.claude/agents/` and dispatched by commands via the `delegate to the {agent} agent` instruction in each command file.

| Agent | Role | Used by |
|-------|------|---------|
| `project-manager` | Project creation, planning, dashboards, status overviews, archiving | `/new-project`, `/plan`, `/dash`, `/archive` |
| `chief-of-staff` | Morning briefings, inbox triage, vendor enrichment, workspace scanning, focus sessions, EOD wrap-up | `/gm`, `/triage`, `/enrich`, `/focus`, `/eod`, `/setup` |
| `documenter` | Structured log entries, decision records, cross-project search, weekly reports, handoff generation, Slack thread capture | `/log`, `/search`, `/weekly`, `/capture`, `/handoff` |
| `advisor` | Work pattern analysis, retrospectives, improvement suggestions | `/retro` |
| `tasker` | Kanban board management, task CRUD, standups | `/board`, `/task`, `/standup` |

Agents are not separate processes — they are Claude itself operating with a specific role definition and restricted tool set. When a command delegates to an agent, Claude reads the agent's `.md` file and operates within those constraints for the duration of that task.

---

## MCP Servers

MCP (Model Context Protocol) servers give Claude access to tools beyond its built-in set. They are configured in `.mcp.json` and loaded when Claude Code starts.

| Server | Tools | What it enables |
|--------|-------|----------------|
| Slack | `slack_send_message`, `slack_search_public`, `slack_read_thread`, etc. | Posting standups and milestones, capturing threads with `/capture`, inbox scanning in `/triage` and `/gm` |
| Google Workspace (`gws`) | `gws_calendar_*`, `gws_gmail_*`, `gws_drive_*` | Calendar in `/gm`, Gmail scanning in `/triage`, Drive search |
| Notion | `notion_search`, `notion_fetch`, `notion_query_*`, etc. | Notion docs in `/gm` briefings and `/triage` |
| Front | `mcp__frontapp__list_conversations` | Open conversation triage in `/gm` and `/triage` |
| Mosyle MDM | `mcp__mosyle__*` | Device management commands from within Claude sessions |

**Graceful degradation:** Every command that uses an MCP tool checks whether that tool is available before calling it. If Slack is not connected, `/standup` still generates the standup — it just skips the posting step. If Google Workspace is not configured, `/gm` still shows projects and tasks — it skips the Calendar and Gmail sections. Nothing breaks silently; sections are omitted cleanly.

---

## Data Conventions

### Task syntax

Tasks use markdown checkboxes with backtick-wrapped inline metadata:

```markdown
- [ ] Task description `P1` `#tag` `due:2026-05-01`
- [ ] Recurring task `P2` `#security` `due:2026-05-01` `recur:monthly`
- [ ] Blocked task `P1` `blocked-by:Other task description`
- [x] Completed task `P2` `#deploy` `done:2026-04-08`
```

| Metadata | Values | Behavior |
|----------|--------|---------|
| Priority | `P0` (critical), `P1` (high), `P2` (medium), `P3` (low) | Used for sorting and advisor priority inversion check |
| Tags | `#tag` | Arbitrary labels; filterable with `/task list --tag` |
| Due date | `due:YYYY-MM-DD` | Triggers overdue detection in advisor hook |
| Recurrence | `recur:weekly`, `recur:monthly`, `recur:quarterly` | On task completion, auto-creates next instance with updated due date |
| Dependency | `blocked-by:Task text fragment` | Marks task blocked until referenced task appears in Done column |
| Done date | `done:YYYY-MM-DD` | Added automatically when task is completed |

### Log entry format

All log entries share this header format:

```markdown
### YYYY-MM-DD HH:MM — [tag] Title
```

Entries are always inserted at the top of the `## Log` section — newest first. The `---` separator between entries is required for the recent-activity hook to parse them correctly.

### Progress calculation

Progress is calculated as `(done_tasks / total_tasks) * 100`. The `sync-progress.sh` hook performs this calculation every time a `board.md` file is written and propagates the result to both `README.md` and `_registry.md`. Progress in the README is stored in a specific table row: `| **Progress** | XX% |`. Progress in the registry is a `| XX% |` column in the project's row.

### Registry format

The registry is a markdown table with these columns: Project (linked to README), Repo, Status, Priority, Progress, Next Milestone. Status values: `active`, `planning`, `on-hold`, `done`. The protect-registry hook guards against any write that would remove the table header or the `# Project Registry` title.
