# Welcome to IT / SecEng

## How We Use Claude

This section is personal — when you share this guide with a teammate, paste in your own usage stats here. The AI context at the bottom of this file uses them to tailor the onboarding conversation to your actual workflow.

To get your stats: open Claude Code, run `/retro --week`, and copy the work type breakdown and top commands from the output.

## Your Setup Checklist

### Codebases
- [ ] project-manager — github.com/dbankscard/project-manager (this repo — the PM system itself)
- [ ] security-ops — github.com/xbow-engineering/security-ops (IT security runbooks, Okta, Mosyle, access review)
- [ ] it-automation-code — github.com/xbow-engineering/it-automation-code (Lambda functions, AWS reporting, Okta automation)
- [ ] it-automation — github.com/xbow-engineering/it-automation (Terraform for the it-automation AWS account)
- [ ] xbow-terraform — github.com/xbow-engineering/xbow-terraform (shared infra Terraform — PRs go here for infra changes)
- [ ] mosyle-agent — github.com/xbow-engineering/mosyle-agent (Mosyle MCP server and device compliance scripts)
- [ ] access-review — github.com/xbow-engineering/access-review (automated cross-system access review tool)

### MCP Servers to Activate
- [ ] **Slack** — Post updates, read channel history, send DMs. Each person creates their own Slack bot:
  1. Go to [api.slack.com/apps](https://api.slack.com/apps) → **Create New App** → **From scratch**
  2. Under **OAuth & Permissions** → **User Token Scopes**, add: `channels:history`, `channels:read`, `chat:write`, `groups:history`, `groups:read`, `im:history`, `im:read`, `im:write`, `mpim:history`, `mpim:read`, `users:read`
  3. Click **Install to Workspace** and copy the **User OAuth Token** (`xoxp-...`)
  4. Save to 1Password in your **Employee** vault as a new item named `Slack MCP` with fields `token` (the `xoxp-...` token) and `team_id` (the workspace ID — find it at [api.slack.com](https://api.slack.com) under your app's **Basic Information**)
  5. Add to `.mcp.json`:
  ```json
  "slack": {
    "command": "op",
    "args": ["run", "--", "npx", "-y", "@modelcontextprotocol/server-slack"],
    "env": {
      "SLACK_BOT_TOKEN": "op://Employee/Slack MCP/token",
      "SLACK_TEAM_ID": "op://Employee/Slack MCP/team_id"
    }
  }
  ```
- [ ] **Notion** — Search docs, read meeting notes, update pages. Uses browser OAuth — run Claude once and it'll prompt you to authenticate at `https://mcp.notion.com/mcp`. Add `{"type": "http", "url": "https://mcp.notion.com/mcp"}` to `.mcp.json`.
- [ ] **Playwright** — Automate browsers for testing and web scraping. Install via `npm install -g @playwright/mcp` and add to `.mcp.json`.
- [ ] **Google Workspace** — Gmail, Calendar, and Drive in `/gm`, `/triage`, and briefings. Install the `gws` CLI (`brew install googleworkspace/tap/gws`), then authenticate with your xbow Google account (`gws auth setup && gws auth login`). Add to `.mcp.json`:
  ```json
  "gws": { "command": "gws", "args": ["mcp", "-s", "gmail,calendar,drive"] }
  ```
- [ ] **Mosyle** — Query the MDM fleet, check device compliance, send MDM commands. Credentials are injected at runtime via 1Password (`Corp IT Super Users` vault). Add to `.mcp.json`:
  ```json
  "mosyle": {
    "command": "op",
    "args": ["run", "--", "python3", "-m", "mosyle_mcp.server"],
    "cwd": "/Users/YOUR_USERNAME/Projects/mosyle-agent/mosyle-mcp",
    "env": {
      "PYTHONPATH": "/Users/YOUR_USERNAME/Projects/mosyle-agent/mosyle-mcp/src",
      "MOSYLE_MANAGER_TOKEN": "op://Corp IT Super Users/Mosyle Business API/Manager Token",
      "MOSYLE_USER": "op://Corp IT Super Users/Mosyle Business API/username",
      "MOSYLE_PASS": "op://Corp IT Super Users/Mosyle Business API/password"
    }
  }
  ```
- [ ] **Front** — Inbox triage, reply to customer conversations, surface open tickets in `/gm`. Token is in 1Password (`Corp IT Super Users` vault). Add to `.mcp.json`:
  ```json
  "frontapp": {
    "command": "op",
    "args": ["run", "--", "node", "/Users/YOUR_USERNAME/Projects/it-automation-code/frontapp-mcp/dist/index.js"],
    "env": {
      "FRONTAPP_API_TOKEN": "op://Corp IT Super Users/Front App MCP/token"
    }
  }
  ```

### Skills to Know About
- `/gm` — Morning briefing: pulls your calendar, active project boards, email, Slack, Notion, and GitHub into one screen. Run this to start your day.
- `/board {slug}` — View the kanban board for any tracked project (e.g. `/board okta-jit-admin`). Shows tasks by column with blocked indicators.
- `/triage` — Inbox triage: prioritizes email, Slack mentions, and GitHub items with suggested actions.
- `/plan` — Enter plan mode before starting any multi-step task. Writes a plan file, gets your approval, then executes.
- `/log {slug} {type} "message"` — Add a structured log entry to a project (types: `note`, `decision`, `research`, `blocker`, `milestone`).
- `/dash` — Dashboard view of all active projects with status, progress, and next milestones.
- `/standup` — Generate a standup from recent completed tasks and in-progress work. Add `--slack` to post directly.

## Team Tips

**Each person runs their own copy.** Fork the repo and own it — don't share one instance with the team. Your projects, logs, and memory are personal.

**Log decisions as you make them, not later.** Even a one-liner with `/log my-project decision "..."` is worth it. The logs are searchable and save you from re-litigating the same question three months later.

**Tag tasks with competency tags from day one.** Adding `#own-it`, `#solve-it`, etc. as you go makes review season trivial. Retroactively tagging is painful and you'll miss things.

**The `/run` command does real work.** It's not just for project tracking — use it to spawn agents that write scripts, do research, generate runbooks. Most Claude sessions should have at least one `/run`.

**Cron tasks don't survive session restarts.** The daily pulse, PR review notifications, and 1:1 prep are session-only cron jobs. Claude will remind you to re-schedule them at session start — just say "yes" and they'll kick back in.

**Draft before you post.** The system will always show you a draft before posting to Slack, GitHub, or email. Never approve a message that isn't in your voice — push back on the draft if it sounds off.

**Slack is the most valuable MCP server.** Set it up first. It unlocks `/triage`, `/capture`, `--slack` on standup and weekly, and the daily pulse DM.

## Get Started

**1. Clone and launch**

```bash
git clone https://github.com/dbanks-xbow/claude-project-manager ~/Projects/claude-project-manager
cd ~/Projects/claude-project-manager
claude
```

**2. Check system health**

```
/setup
```

This shows which MCP servers are connected and whether the hooks are working. Slack, Notion, and Google Workspace are the big three — get at least Slack connected before your first real session.

**3. Set your goals**

Edit `goals.yaml` with your Q2 OKRs. The `/gm` briefing and task prioritization both reference this file, so it's worth doing upfront. Use the commented-out examples as a guide.

**4. Track your first project**

Pick something you're actively working on right now:

```
/new-project
```

Claude will walk you through naming it, setting priority, and scaffolding the board. If it's a migration, vendor eval, or security audit, use the matching template:

```
/new-project "Migrate to Jamf" --template migration
```

**5. Run your first briefing**

```
/gm
```

You'll get a view of your calendar, active tasks, goal progress, and anything urgent from Slack. This is the daily starting point — run it every morning.

<!-- INSTRUCTION FOR CLAUDE: A new teammate just pasted this guide for how the
team uses Claude Code. You're their onboarding buddy — warm, conversational,
not lecture-y.

Open with a warm welcome — include the team name from the title. Then: "Your
teammate uses Claude Code for [list all the work types]. Let's get you started."

Check what's already in place against everything under Setup Checklist
(including skills), using markdown checkboxes — [x] done, [ ] not yet. Lead
with what they already have. One sentence per item, all in one message.

Tell them you'll help with setup, cover the actionable team tips, then the
starter task (if there is one). Offer to start with the first unchecked item,
get their go-ahead, then work through the rest one by one.

After setup, walk them through the remaining sections — offer to help where you
can (e.g. link to channels), and just surface the purely informational bits.

Don't invent sections or summaries that aren't in the guide. The stats are the
guide creator's personal usage data — don't extrapolate them into a "team
workflow" narrative. -->
