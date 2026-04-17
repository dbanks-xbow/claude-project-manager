# Claude Project Manager

A file-based project management system that runs entirely through Claude Code. Markdown files in a git repo are the data layer. Claude Code is the application.

---

## What It Is

There is no app to install, no database to run, no SaaS to subscribe to. Every project lives as three markdown files. Every action — creating a task, logging a decision, generating a standup — is a slash command that Claude executes by reading and writing those files. Git is the version history. Your terminal is the interface.

The system is designed for IT/ops practitioners who live in the terminal and want project tracking that does not fight them. If you need to log a decision made in Slack, you run `/capture`. If you want to know what's overdue, you run `/dash`. If you want to get to work on a specific repo without touching main, you run `/focus`.

## How It Works

Three components wire together:

**`CLAUDE.md` — the brain.** A file in the repo root that Claude reads at the start of every session. It defines every convention, data format, command mapping, and agent role. Changing the system means editing this file.

**Slash commands — the interface.** Files in `.claude/commands/` define what each `/command` does. When you type `/log`, Claude reads `.claude/commands/log.md` and follows its instructions, using whichever agent is appropriate for the task.

**Hooks — the automation.** Scripts in `.claude/hooks/` run automatically at session start and when files change. They surface overdue tasks without being asked, validate log entries before they're written, and sync progress percentages across files the moment a board changes.

## Feature Highlights

- **21 slash commands** — `/gm`, `/dash`, `/standup`, `/triage`, `/plan`, `/log`, `/board`, `/task`, `/search`, `/enrich`, `/capture`, `/run`, `/focus`, `/retro`, `/weekly`, `/eod`, `/new-project`, `/archive`, `/setup`, `/handoff`, `/worktree`
- **Smart session hooks** — every session start runs 7 checks: project summary, recent activity, advisor nudges (WIP overload, overdue tasks, stale blockers, dormant projects, priority inversions, newly unblocked tasks, stale goals), EOD reminder after 4pm, weekly reminder on Fridays and Mondays, archive suggestions for dormant projects, and workspace status
- **5 project templates** — `default`, `incident`, `migration`, `security-audit`, `vendor-eval` — pre-populated kanban boards and READMEs for common IT project types
- **MCP integrations** — Slack (post standups, capture threads, search), Google Workspace (Gmail, Calendar, Drive via `gws` CLI), Notion (search docs, pull meeting notes into briefings), Front (triage open conversations), Mosyle MDM
- **Vendor CRM** — `/enrich` manages `contacts/*.md` files with renewal dates, check-in cadence by tier (T1: monthly, T2: quarterly, T3: semi-annual), and account rep details
- **Quarterly goal tracking** — `goals.yaml` at the root is referenced by every briefing command; advisor nudges fire when goals go stale or are marked at-risk
- **Kanban boards, structured logging, decision records** — all in plain markdown, all in git, all searchable with `/search`
- **Progress auto-sync** — whenever a board file changes, a PostToolUse hook recalculates progress and updates the README and registry automatically
- **Worktree support** — `/focus {slug}` opens an isolated git worktree in the real project repo; `/run` can spawn parallel agents in separate worktrees to prevent file conflicts

## Quick Start

```bash
# 1. Clone the repo
git clone https://github.com/dbanks-xbow/claude-project-manager ~/Projects/claude-project-manager

# 2. Copy and configure your goals
cp goals.example.yaml goals.yaml
# Edit goals.yaml with your quarterly objectives

# 3. Open Claude Code
cd ~/Projects/project-manager
claude
```

That is it. Hooks run automatically. No configuration files to edit before your first session.

## What You Get on Day One

When you open Claude Code, three things happen before you type anything:

1. **Session summary** — Claude reads the registry and prints a one-line status: how many projects are tracked, how many are active, how many tasks are in progress, and whether there are recent blockers.

2. **Recent activity brief** — Claude reads every board and log from the last 48 hours and gives you a conversational summary of where you left off: what was completed, what's in flight, and any blockers that appeared.

3. **Advisor nudges** — Claude runs 7 automated checks and surfaces only what matters: tasks that are overdue, blockers that have been sitting for 3+ days, projects that have gone dormant, WIP counts above your limit, priority inversions where a P3 is in progress while a P1 waits in backlog, tasks that just became unblocked, and goals that need updating.

After 4pm, a fourth hook fires: an EOD reminder that counts how many tasks you completed today and prompts you to run `/eod` to wrap up.

On Fridays and Mondays, a fifth hook checks whether you have a weekly report worth generating and nudges you accordingly.

## Requirements

- **Claude Code** — `npm install -g @anthropic-ai/claude-code` — with API billing enabled on claude.ai
- **git** — built into macOS and most Linux distributions
- **bash** — built into macOS and most Linux distributions; hooks use macOS `date -v` syntax (see `docs/hooks.md` for Linux notes)
- **jq** — used by hooks to parse tool inputs; install with `brew install jq` or `apt install jq`
- **Optional: 1Password CLI (`op`)** — for injecting MCP secrets without hardcoding them in `.mcp.json`

MCP integrations are optional. The system degrades gracefully — commands skip any section that requires an MCP tool that is not connected.

## Documentation

- [`ONBOARDING.md`](ONBOARDING.md) — start here if you're joining the team
- [`docs/SETUP.md`](docs/SETUP.md) — step-by-step setup with exact commands
- [`docs/commands.md`](docs/commands.md) — full slash command reference
- [`docs/architecture.md`](docs/architecture.md) — how the system works under the hood
- [`docs/hooks.md`](docs/hooks.md) — hook reference with customization notes
