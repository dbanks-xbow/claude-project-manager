# Project Manager System

A file-based project management system operated entirely through Claude Code. Markdown files in a git repo are the data layer. Claude Code is the application.

## System Overview

### Projects Directory

**`~/Projects/` is the projects directory.** Every tracked project maps to a real git repo (or directory) in `~/Projects/`. The project manager's tracking files are metadata that reference and deeply integrate with these real codebases.

- When creating a new project: if a repo already exists in `~/Projects/`, link to it. If not, scaffold a new git repo there.
- The registry, boards, and logs all reference the real repo path.
- Git state (branch, commits, PRs, issues) syncs into tracking files for a unified view.

### Tracking Files

Every project has **3 tracking files** in this repo:

| File | Purpose |
|------|---------|
| `projects/{slug}/README.md` | Overview, goals, milestones, status, risks, links — includes `repo:` frontmatter pointing to `~/Projects/` path |
| `projects/{slug}/board.md` | Kanban board — columns as H2 headers, tasks as checkboxes — can reference issues/PRs |
| `projects/{slug}/log.md` | Reverse-chronological structured log entries — can sync from git commits |

A master registry at `projects/_registry.md` serves as a cached index of all projects, including repo paths.

### Worktrees

Claude Code's built-in git worktree support enables isolated work sessions in any tracked project's repo.

- **`/focus {slug}`** — Enter a worktree in a project's real repo for focused work. Changes stay on a branch until merged back.
- **`/run --worktree`** — Spawn parallel agents in isolated worktrees to prevent file conflicts.
- **Chief-of-staff** monitors active worktrees across all `~/Projects/` repos via `/gm` and `/eod`.
- Worktree lifecycle: create → work → merge or discard.

## Core Rules

1. **Always update the registry** when creating a project, changing status, updating progress, or hitting a milestone.
2. **Logs are reverse-chronological** — newest entries go directly below the `## Log` header.
3. **Task syntax** uses markdown checkboxes with inline metadata:
   ```
   - [ ] Task description `P1` `#tag` `due:2026-03-15`
   - [ ] Recurring task `P2` `#security` `due:2026-03-15` `recur:monthly`
   - [ ] Blocked task `P1` `blocked-by:Other task description`
   - [x] Completed task `P2` `#tag` `done:2026-02-10`
   ```
4. **Progress tracking** — percentage in README and registry, calculated from board task completion.
5. **Slugs are kebab-case** — derived from project name (e.g., "Migrate to Jamf" → `migrate-to-jamf`).
6. **Dates are ISO 8601** — `YYYY-MM-DD` everywhere.
7. **Log entry tags**: `[note]`, `[decision]`, `[research]`, `[change]`, `[result]`, `[blocker]`, `[milestone]` — always lowercase in brackets.

## File Conventions

- Project slugs: kebab-case, lowercase, no special characters
- Timestamps: `YYYY-MM-DD HH:MM` in log entries
- Inline metadata on tasks: backtick-wrapped — `` `P1` `#migration` `due:2026-05-01` ``
- Priority levels: `P0` (critical), `P1` (high), `P2` (medium), `P3` (low)
- Kanban columns: backlog, research, in-progress, review, done
- Recurrence: `recur:weekly` (+7 days), `recur:monthly` (+30 days), `recur:quarterly` (+90 days) — auto-creates next instance on completion
- Dependencies: `blocked-by:Task text fragment` — marks task as blocked until the referenced task is done

## Natural Language Interpretation

When the user gives vague input, map it to actions:
- "What's going on?" / "Status?" → `/dash`
- "Add a task to..." → `/task add`
- "I decided to..." / "We chose..." → `/log {project} decision`
- "I changed..." / "I updated..." / "Deployed..." → `/log {project} change`
- "I looked into..." / "I found out..." / "Comparing..." → `/log {project} research`
- "Move X to done" / "Finish X" → `/task done`
- "What did I do?" / "Standup" → `/standup`
- "Find..." / "Where did I..." → `/search`
- "New project..." / "Start tracking..." → `/new-project`
- "Plan out..." / "Break down..." → `/plan`
- "How am I doing?" / "What should I improve?" / "Retro" → `/retro`
- "Post standup to Slack" / "Share status" → `/standup --slack`
- "Capture that Slack thread" / "Save that conversation" → `/capture`
- "Good morning" / "Start my day" → `/gm`
- "Inbox" / "Messages" / "Triage" → `/triage`
- "Vendors" / "Renewals" / "Account reps" / "Who haven't I talked to" → `/enrich`
- "Goals" / "Objectives" / "OKRs" → Read `goals.yaml` and report
- "Setup" / "Check connections" / "What's connected" → `/setup`
- "Run this" / "Execute" / "Build the scripts" / "Generate a report" → `/run`
- "Archive this" / "Clean up old projects" / "Shelve this" → `/archive`
- "Weekly" / "Status report" / "What did I do this week" → `/weekly`
- "Done for the day" / "Wrap up" / "EOD" → `/eod`
- "Hand off" / "Knowledge transfer" / "Project summary" → `/handoff`
- "Focus on..." / "Work on..." / "Deep work" → `/focus`
- "What worktrees are open?" / "Active sessions" → `/focus status`

## Dashboard Display Format

```
# Project Dashboard

| Project | Repo | Status | Priority | Progress | Next Milestone |
|---------|------|--------|----------|----------|----------------|
| [Name](projects/slug/README.md) | ~/Projects/repo-name | active | P1 | 35% | Milestone name |

Workspace: X tracked repos in ~/Projects, Y active worktrees, Z with uncommitted changes
Summary: X active projects, Y tasks in progress, Z blockers
```

## Standup Display Format

```
# Standup — YYYY-MM-DD

## Completed (since last standup)
- [project] Task or log description

## In Progress
- [project] Current tasks in in-progress column

## Blockers
- [project] Any [blocker] log entries

## Up Next
- [project] Top priority tasks from backlog/research
```

## Agents

This system uses 5 specialized agents:

| Agent | Role | When to Use |
|-------|------|-------------|
| `project-manager` | Strategy, planning, project lifecycle | Creating projects, planning, dashboards, status |
| `documenter` | Structured logging, decisions, search | Adding log entries, searching, activity summaries |
| `tasker` | Kanban boards, task CRUD, standups | Managing tasks, viewing boards, generating standups |
| `advisor` | Work pattern analysis, retrospectives | `/retro` reviews, session-start nudges, improvement suggestions |
| `chief-of-staff` | Personal productivity, briefings, triage, contacts | Morning briefings, inbox triage, contact enrichment, goal tracking |

## Slack Integration

The system integrates with Slack via MCP tools. Config is in `projects/_slack.md`.

- **Channel**: `#your-channel` — configure your project updates channel in `projects/_slack.md`
- **Output**: Add `--slack` to `/standup`, `/dash`, `/log` (blocker/milestone) to post to Slack
- **Input**: Use `/capture` to pull Slack threads into project log entries, `--slack` on `/search` to include Slack results
- **Formatting**: Slack uses `*bold*` not `**bold**`, no tables — use bullet lists
- **Explicit only**: Never post to Slack unless the user passes `--slack` or uses `/capture`

## Templates

Templates live in `templates/{template-name}/` and are used when scaffolding new projects. They contain placeholder tokens (`{{name}}`, `{{slug}}`, etc.) that get replaced during project creation.

Available templates:

| Template | Use Case | Pre-populated With |
|----------|----------|-------------------|
| `default` | Generic projects | Empty board, generic README |
| `migration` | System/platform migrations | Audit, pilot, rollout, cutover, decommission phases |
| `vendor-eval` | Vendor evaluations | Requirements, RFP, demos, POC, security review, procurement |
| `security-audit` | Security audits | Scope, inventory, assess, findings, remediate, verify |
| `incident` | Incident response | Detect, triage, contain, eradicate, recover, post-mortem |

Use `--template` with `/new-project` to select a template.

## Goals & Objectives

- `goals.yaml` at the project root is the source of truth for priorities.
- Claude references goals when prioritizing tasks, triaging inbox, and during briefings.
- Format: quarter, objectives with key_results, progress (0.0–1.0), status.
- Push back when work drifts from stated priorities.

## Vendor Contacts

- `contacts/` directory at the project root stores one markdown file per vendor.
- Tracks account reps, contracts, renewal dates, escalation paths, and interaction history.
- Tiers control check-in cadence:
  - **T1** — Critical vendors (MDM, identity, security) — monthly check-in
  - **T2** — Important vendors (productivity, collaboration) — quarterly
  - **T3** — Peripheral vendors (misc tools, low-touch) — semi-annual
- `/enrich` command manages the vendor CRM — flags upcoming renewals and stale relationships.
- Filename convention: `vendor-name.md` (kebab-case).

## MCP Integration

MCP servers extend Claude's capabilities to external services like Slack, Gmail, Google Calendar, and more.

**Google Workspace** — Gmail, Calendar, Drive are provided by [`@googleworkspace/cli`](https://github.com/googleworkspace/cli) (`gws`).
- Configured in `.mcp.json` as the `gws` MCP server with services: `gmail`, `calendar`, `drive`.
- Tools follow the pattern `gws_gmail_*`, `gws_calendar_*`, `gws_drive_*`.
- To add more services (e.g., `docs`, `sheets`), update the `-s` flag in `.mcp.json`.
- Auth: `gws auth setup` then `gws auth login` (browser OAuth, credentials stored in OS Keyring).

**Notion** — provided by Notion's official remote MCP server.
- Configured in `.mcp.json` as the `notion` MCP server with `type: "http"`.
- Tools follow the pattern `notion_*` — search, read/create pages, query databases, manage blocks and comments.
- Auth: browser OAuth flow on first use — no API token needed.
- Use cases: search notes/docs, pull meeting notes into briefings, cross-reference project docs.

**Slack** — provided via [MCPorter](https://github.com/steipete/mcporter) or direct MCP config.

**Front** — provided by `@iflow-mcp/frontapp-mcp-server`.
- Configured in `.mcp.json` as the `frontapp` MCP server with `FRONTAPP_API_TOKEN` env var.
- Tools follow the pattern `mcp__frontapp__*` — list/search conversations, get messages, reply, manage contacts, tags, inboxes.
- Use cases: inbox triage, customer context lookup, drafting replies, surfacing open/unassigned conversations in `/gm` and `/triage`.

- The system degrades gracefully — if an MCP server isn't connected, commands skip that channel silently.
- `/triage`, `/gm`, and other commands automatically detect available MCP tools and adapt their output.

## Chief of Staff Features

- `/gm`: Morning briefing (calendar + projects + tasks + goals + urgent items).
- `/triage`: Inbox triage with tiered prioritization and draft responses.
- `/enrich`: Contact enrichment and relationship health checks.
- Operating modes: Prioritize, Decide, Draft, Coach, Synthesize, Explore.
- `/run`: Execute a task — spawn an agent to build scripts, configs, reports, and runbooks. Output saved to `projects/{slug}/artifacts/`.
- **Message guardrail**: NEVER send messages without explicit approval.

## Workflow Orchestration

### 1. Plan Node Default
- Enter plan mode for ANY non-trivial task (3+ steps or architectural decisions)
- If something goes sideways, STOP and re-plan immediately — don't keep pushing
- Use plan mode for verification steps, not just building
- Write detailed specs upfront to reduce ambiguity

### 2. Subagent Strategy
- Use subagents liberally to keep main context window clean
- Offload research, exploration, and parallel analysis to subagents
- For complex problems, throw more compute at it via subagents
- One task per subagent for focused execution

### 3. Self-Improvement Loop
- After ANY correction from the user: update `tasks/lessons.md` with the pattern
- Write rules for yourself that prevent the same mistake
- Ruthlessly iterate on these lessons until mistake rate drops
- Review lessons at session start for relevant project

### 4. Verification Before Done
- Never mark a task complete without proving it works
- Diff behavior between main and your changes when relevant
- Ask yourself: "Would a staff engineer approve this?"
- Run tests, check logs, demonstrate correctness

### 5. Demand Elegance (Balanced)
- For non-trivial changes: pause and ask "is there a more elegant way?"
- If a fix feels hacky: "Knowing everything I know now, implement the elegant solution"
- Skip this for simple, obvious fixes — don't over-engineer
- Challenge your own work before presenting it

### 6. Autonomous Bug Fixing
- When given a bug report: just fix it. Don't ask for hand-holding
- Point at logs, errors, failing tests — then resolve them
- Zero context switching required from the user
- Go fix failing CI tests without being told how

## Task Management

1. **Plan First**: Write plan to `tasks/todo.md` with checkable items
2. **Verify Plan**: Check in before starting implementation
3. **Track Progress**: Mark items complete as you go
4. **Explain Changes**: High-level summary at each step
5. **Document Results**: Add review section to `tasks/todo.md`
6. **Capture Lessons**: Update `tasks/lessons.md` after corrections

## Core Principles

- **Simplicity First**: Make every change as simple as possible. Impact minimal code.
- **No Laziness**: Find root causes. No temporary fixes. Senior developer standards.
- **Minimal Impact**: Changes should only touch what's necessary. Avoid introducing bugs.
