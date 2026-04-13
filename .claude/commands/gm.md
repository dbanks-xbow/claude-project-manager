# /gm

Morning briefing — a concise one-screen overview of your day: calendar, projects, tasks, goals, and a focus recommendation.

## Usage

```
/gm
```

## Parameters

None.

## Execution

Delegate to the **chief-of-staff** agent to:

1. **Calendar** (if `gws` MCP available):
   - Use `gws_calendar_*` tools to fetch today's events.
   - List meetings with times, attendees, and any prep notes.
   - Flag conflicts or back-to-back blocks.
   - If no `gws_calendar_*` tools are available, skip this section silently.

2. **Projects**:
   - Read `projects/_registry.md`.
   - For each active project, read `projects/{slug}/board.md` and `projects/{slug}/log.md`.
   - Identify tasks due today, overdue tasks, and tasks currently in-progress.
   - Note any `[blocker]` or `[milestone]` log entries from the last 48 hours.

3. **Goals**:
   - Read `goals.yaml` from the project root.
   - Show each goal with its current status and any alignment notes.
   - Flag goals that are at risk or behind schedule.
   - If `goals.yaml` doesn't exist, skip this section silently.

4. **Inbox scan** (if Slack, `gws`, Notion, and/or Front MCP available):
   - If Slack MCP available: scan for unread messages or mentions since last session.
   - If `gws_gmail_*` tools available: scan Gmail inbox for unread/recent emails, surface anything urgent or time-sensitive.
   - If `notion_*` tools available: search for recently updated pages or docs relevant to active projects.
   - If `mcp__frontapp__*` tools available: use `mcp__frontapp__list_conversations` to fetch open/unassigned conversations. Flag any that are unassigned, overdue, or mention active projects. Show count of open conversations and surface the top 2-3 needing attention.
   - Do NOT read every message in detail — just flag what needs attention.
   - If no MCP sources are available, skip this section silently.

5. **Workspace** (scan `~/Projects/`):
   - Scan `~/Projects/` for git repos with recent activity (commits in last 24-48h).
   - Show repos with uncommitted changes.
   - List active worktrees across all tracked projects.
   - Flag untracked repos with recent activity — suggest `/new-project`.
   - Skip this section if nothing to report.

6. **Synthesize**:
   - Identify the most urgent items across all sources.
   - Generate a focus recommendation for the day.

## Output Format

```markdown
# Good Morning — YYYY-MM-DD

## Calendar
- 09:00 — Team standup (30m)
- 11:00 — 1:1 with Jane (30m) — prep: review Q1 metrics
- 14:00 — Vendor demo (1h)

## Projects
- [project-slug] 3 tasks in-progress, 1 due today, 0 overdue
- [project-slug] [blocker] Description from recent log entry

## Tasks Due Today
- [project-slug] Task description `P1`
- [project-slug] Task description `P2`

## Overdue
- [project-slug] Task description `P1` `due:2026-02-14` (2 days overdue)

## Goals
- Goal name — on track (65%)
- Goal name — at risk (30%, behind by 2 weeks)

## Workspace
- jamf-mcp-server: 3 commits yesterday, 2 uncommitted files
- project-manager: worktree active (focus-worktrees-2026-04-06)
- banksbot: untracked — recent activity detected, consider /new-project

## Urgent
- [blocker] Project X: blocking issue description
- [calendar] Back-to-back meetings 11:00-15:00 — plan deep work for morning
- [inbox] 2 Slack mentions needing response
- [front] 3 open conversations unassigned — oldest 2 days

## Focus Recommendation
Top 3 things to prioritize today, based on urgency, deadlines, and goals.
```

Sections with no items should be omitted entirely. The briefing should fit on one screen.

## Closing Offer

After the briefing, output a **Commands** section listing all available slash commands:

```
## Commands

| Command | What it does |
|---------|-------------|
| `/gm` | Morning briefing — calendar, projects, inbox, focus recommendation |
| `/dash` | Dashboard — all active projects with status, progress, and next milestone |
| `/board {slug}` | Kanban board for a project — tasks by column with blocked indicators |
| `/standup` | Standup from recent completed tasks and in-progress work. Add `--slack` to post |
| `/log {slug} {type} "message"` | Add a structured log entry (note, decision, research, blocker, milestone) |
| `/triage` | Inbox triage — prioritizes Slack, email, and GitHub with suggested actions |
| `/plan` | Enter plan mode for a multi-step task — writes a plan, gets approval, executes |
| `/task add {slug} "description"` | Add a task to a project board |
| `/task done {slug} "description"` | Mark a task complete |
| `/new-project` | Create a new tracked project with board, log, and registry entry |
| `/focus {slug}` | Open a worktree in a project repo for focused, isolated work |
| `/search "query"` | Search across all project logs, boards, and notes |
| `/weekly` | Weekly summary of completed work across all projects |
| `/enrich` | Vendor CRM — flag upcoming renewals and stale relationships |
| `/capture` | Pull a Slack thread into a project log entry |
| `/run` | Spawn an agent to build scripts, configs, or reports for a project |
| `/handoff` | Generate a project handoff summary |
| `/archive {slug}` | Move a completed project to the archive |
| `/eod` | End-of-day wrap-up — log what was done, surface gaps |
```

## Examples

```
/gm
```
