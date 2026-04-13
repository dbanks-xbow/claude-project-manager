# Setup Guide

This guide walks through installing and configuring the Claude Project Manager from scratch. It assumes you are comfortable with the terminal.

---

## Prerequisites

### Required

**Claude Code** — the CLI for Claude. Install it with npm:

```bash
npm install -g @anthropic-ai/claude-code
```

Or download the binary from [claude.ai/code](https://claude.ai/code). After installing, make sure API billing is enabled on your Anthropic account — the system uses Claude Sonnet by default and will consume API credits during sessions.

**git** — built into macOS. On Linux:

```bash
# Debian/Ubuntu
sudo apt install git

# Homebrew
brew install git
```

**bash** — built into macOS and Linux. Hooks require bash 3.2+, which ships with macOS.

**jq** — used by hooks to parse tool inputs from Claude. Install it:

```bash
# macOS
brew install jq

# Debian/Ubuntu
sudo apt install jq
```

### Optional

**1Password CLI (`op`)** — lets you inject MCP secrets at session time without hardcoding them in `.mcp.json`. Install from [developer.1password.com/docs/cli](https://developer.1password.com/docs/cli). If you are not using 1Password, you will fill in secrets directly in `.mcp.json`.

---

## Step 1 — Clone the Repo

The repo must live at `~/Projects/project-manager`. The hooks use `$CLAUDE_PROJECT_DIR` to resolve paths, which Claude sets to the project root — this works regardless of where you put the repo. However, the system also scans `~/Projects/` for git repos to integrate with, so keeping everything under `~/Projects/` is strongly recommended.

```bash
git clone https://github.com/YOUR_USERNAME/claude-project-manager ~/Projects/project-manager
cd ~/Projects/project-manager
```

Make all hook scripts executable:

```bash
chmod +x .claude/hooks/*.sh
```

---

## Step 2 — Initialize Your Goals

The `goals.yaml` file is how Claude knows what you are trying to accomplish this quarter. It is referenced in every morning briefing, every dashboard, and whenever the advisor evaluates whether your tasks are aligned with your priorities.

Copy the example file:

```bash
cp goals.example.yaml goals.yaml
```

Open `goals.yaml` and fill in your objectives. The format:

```yaml
quarter: "Q2 2026"
last_updated: "2026-04-01"

objectives:
  - name: "Standardize endpoint management"
    target: "Unified MDM across all devices by end of Q2"
    priority: 1
    key_results:
      - "Evaluate and select MDM platform"
      - "Enroll 100% of corporate devices"
      - "Automate provisioning for new hires"
    progress: 0.0        # 0.0 to 1.0
    status: "on_track"   # on_track | at_risk | behind | done
    notes: ""

  - name: "Improve security posture"
    target: "Pass internal security audit with zero critical findings"
    priority: 2
    key_results:
      - "Implement SSO across all SaaS apps"
      - "Deploy EDR to all endpoints"
    progress: 0.0
    status: "on_track"
    notes: ""
```

**Key fields:**

| Field | Purpose |
|-------|---------|
| `quarter` | Label shown in briefings — e.g., "Q2 2026" |
| `last_updated` | Date in YYYY-MM-DD — the advisor nudges you if this is 14+ days stale |
| `priority` | Integer — 1 is highest — used to sort goals in `/gm` output |
| `progress` | Float 0.0–1.0 — update this manually as you make progress |
| `status` | `on_track`, `at_risk`, `behind`, or `done` — `at_risk`/`behind` trigger advisor nudges |

You can have as many objectives as you like. Update `last_updated` whenever you review the file.

---

## Step 3 — Configure MCP Integrations (Optional)

MCP servers connect Claude to external tools: Slack, Gmail, Google Calendar, Notion, and more. The system works without any of them — commands simply skip sections that require tools that are not connected.

Copy the example config:

```bash
cp .mcp.json.example .mcp.json
```

Open `.mcp.json` and fill in whichever integrations you want. Each integration has its own setup guide:

| Integration | Guide | What it enables |
|-------------|-------|----------------|
| Slack | [`docs/integrations/slack.md`](integrations/slack.md) | Post standups, capture threads, scan inbox |
| Google Workspace | [`docs/integrations/google-workspace.md`](integrations/google-workspace.md) | Calendar in `/gm`, Gmail in `/triage`, Drive search |
| Notion | [`docs/integrations/notion.md`](integrations/notion.md) | Notion docs in briefings and `/triage` |

**Important:** `.mcp.json` contains secrets. It is already in `.gitignore`. Do not commit it.

If you are using 1Password CLI, the example config shows how to use `op://vault/item/field` references so you never store raw secrets in the file.

### Verifying connections

After configuring `.mcp.json`, open Claude Code and run:

```bash
/setup
```

This checks every MCP server, prints a health table, and tells you what is connected, what needs authentication, and what is missing.

---

## Step 4 — Open Claude Code

```bash
cd ~/Projects/project-manager
claude
```

When Claude Code starts, seven hook scripts run automatically. You will see status messages as they execute:

- `Loading project status...` — reads the registry, prints project counts
- `Reviewing recent activity...` — reads boards and logs from the last 48 hours
- `Checking for advisor nudges...` — runs 7 automated checks (WIP, overdue, blockers, dormancy, goals)
- `Checking end-of-day status...` — only fires after 4pm; prompts for `/eod` if you have completed tasks
- `Checking weekly report status...` — only fires on Fridays and Mondays; prompts for `/weekly`
- `Checking for archivable projects...` — suggests archiving projects marked done or dormant 30+ days
- `Scanning workspace...` — lists active worktrees and repos with uncommitted changes

After the hooks, Claude reads the output and gives you a conversational brief: where you left off, what is in progress, and anything that needs attention.

---

## Step 5 — Create Your First Project

```bash
/new-project "My First Project" --priority P2 --description "Tracking my work"
```

This creates three files in `projects/my-first-project/`:

- `README.md` — goals, milestones, status, risks, and repo link
- `board.md` — kanban board with Backlog, Research, In Progress, Review, and Done columns
- `log.md` — reverse-chronological structured log, empty to start

And adds a row to `projects/_registry.md`, the master index.

To use a template:

```bash
# For an incident response project
/new-project "AWS Outage 2026-04-08" --priority P0 --template incident

# For a vendor evaluation
/new-project "EDR Vendor Eval" --template vendor-eval

# For a system migration
/new-project "Migrate to Jamf Pro" --priority P1 --template migration
```

Templates pre-populate the board with phase-appropriate tasks so you are not starting from scratch.

---

## Step 6 — Run Your First Briefing

```bash
/gm
```

This is the morning briefing command. On day one with no calendar connected, it will show your projects, tasks, and goals. Once you connect Google Workspace, it will also show your calendar, Gmail inbox, and any Notion pages relevant to active projects.

---

## Step 7 — Set Up Automation (Optional)

If you want scheduled tasks — daily Slack digests, recurring PR reviews, 1:1 prep — `schedules.example.yaml` documents the patterns. These use Claude Code's built-in cron scheduling via `CronCreate`. Because Claude Code sessions are ephemeral, crons must be re-registered each session; the example file shows how to configure this.

Copy the example and review it:

```bash
cp schedules.example.yaml schedules.yaml
```

---

## Directory Layout After Setup

```
~/Projects/project-manager/
├── CLAUDE.md                     # System brain — all conventions and rules
├── goals.yaml                    # Your quarterly objectives
├── .mcp.json                     # MCP server config (gitignored)
├── .claude/
│   ├── settings.json             # Hook configuration
│   ├── commands/                 # One .md file per slash command
│   ├── hooks/                    # Bash scripts that run automatically
│   └── agents/                   # Agent role definitions
├── projects/
│   ├── _registry.md              # Master index of all projects
│   └── my-first-project/
│       ├── README.md
│       ├── board.md
│       └── log.md
├── contacts/                     # Vendor CRM files
├── templates/                    # Project scaffolding templates
│   ├── default/
│   ├── incident/
│   ├── migration/
│   ├── security-audit/
│   └── vendor-eval/
└── scripts/                      # Utility scripts (1:1 prep, digest, etc.)
```

---

## Troubleshooting

**Hooks do not run at session start**

Check that hook files are executable:

```bash
ls -la .claude/hooks/
chmod +x .claude/hooks/*.sh
```

**`date -v` errors on Linux**

The hooks use macOS `date -v` syntax for date arithmetic. On Linux, this needs to be `date -d`. See `docs/hooks.md` for details and the exact lines to change.

**MCP server not connecting**

Run `/setup` to see the connection status table with specific error messages per server. The most common issues are missing authentication (run `gws auth login` for Google Workspace) or a missing API token in `.mcp.json`.

**Progress percentage not updating**

The `sync-progress.sh` hook fires on every Edit or Write to a `board.md` file. If it is not firing, check that the hook is executable and that `jq` is installed.
