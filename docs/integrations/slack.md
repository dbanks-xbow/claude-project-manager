# Slack Integration

Connects the project manager to your Slack workspace so Claude can read channels, send messages, and post automated briefings and status updates.

## What it enables

- `/gm` — reads `#team-it-internal-support` and other configured channels for overnight messages during morning briefings
- `/standup --slack` — posts the standup summary to a Slack channel
- `/dash --slack` — posts the project dashboard to a Slack channel
- Daily pulse — sends a detailed status DM to you at a configured time each day
- `/triage` — surfaces urgent Slack messages alongside email and Front tickets
- Direct messaging — Claude can draft and (with your approval) send DMs to specific people

## Prerequisites

- Access to a Slack workspace where you can create apps (admin or app-creation permission)
- 1Password CLI (`op`) installed and signed in — credentials are stored in 1Password vaults

## Step-by-step setup

### 1. Create the Slack app

1. Go to [api.slack.com/apps](https://api.slack.com/apps)
2. Click **Create New App** → **From scratch**
3. Name: `Project Manager Bot`
4. Select your workspace
5. Click **Create App**

### 2. Add OAuth scopes

1. In the left sidebar, go to **OAuth & Permissions**
2. Scroll to **Bot Token Scopes** and add:
   - `channels:read` — list public channels
   - `channels:history` — read messages in public channels
   - `chat:write` — post messages as the bot
   - `im:read` — list DM conversations
   - `im:write` — open DMs with users
   - `im:history` — read DM message history
   - `users:read` — look up user IDs and profiles

### 3. Install the app to your workspace

1. Still on **OAuth & Permissions**, scroll up and click **Install to Workspace**
2. Authorize the app
3. Copy the **Bot User OAuth Token** (starts with `xoxb-`)

### 4. Find your Team ID

Your Team ID is in the Slack URL when you're logged into the web app:

```
https://app.slack.com/client/T0XXXXXXXXX/...
                              ^^^^^^^^^^^
                              This is your Team ID
```

### 5. Find your DM channel ID

1. Open Slack in a browser
2. Click on your own name to open a DM with yourself (Slackbot works too)
3. Look at the URL — the channel ID starts with `D`:

```
https://app.slack.com/client/T0XXXXXXXXX/D0XXXXXXXXX
                                          ^^^^^^^^^^^
                                          Your DM channel ID
```

You can also find channel IDs for public channels the same way — click the channel, check the URL.

### 6. Store credentials in 1Password

1. Open 1Password
2. Create a new item in the **Employee** vault (or whichever vault your `.mcp.json` references)
3. Name the item: `Slack MCP`
4. Add a field named `token` with the Bot User OAuth Token (`xoxb-...`)
5. Add a field named `team_id` with your Team ID (`T0XXXXXXXXX`)

### 7. Update `.mcp.json`

Add this block to your project's `.mcp.json`:

```json
{
  "mcpServers": {
    "slack": {
      "command": "op",
      "args": [
        "run", "--",
        "npx", "-y", "@modelcontextprotocol/server-slack"
      ],
      "env": {
        "SLACK_BOT_TOKEN": "op://YOUR_VAULT/Slack MCP/token",
        "SLACK_TEAM_ID": "op://YOUR_VAULT/Slack MCP/team_id"
      }
    }
  }
}
```

Adjust the vault name (`Employee`) if you stored the item in a different vault.

### 8. Verify the connection

Start a new Claude Code session and ask:

```
What Slack channels am I a member of?
```

Claude should return a list of channels the bot has access to.

## Invite the bot to channels

For channels you want Claude to read or post to, invite the bot user:

```
/invite @Project Manager Bot
```

You need to do this for each channel — the bot can only read channels it's been invited to.

## Commands that use this integration

| Command | What it does |
|---------|-------------|
| `/gm` | Reads configured channels for context during morning briefing |
| `/standup --slack` | Posts standup summary to `#project-updates` (or configured channel) |
| `/dash --slack` | Posts project dashboard as a formatted Slack message |
| Daily pulse cron | Sends detailed DM at 4pm with project status and coding activity |
| `/triage` | Includes urgent Slack messages in the triage queue |
| `/log {project} blocker --slack` | Posts blocker log entries to Slack |
| `/log {project} milestone --slack` | Posts milestone completions to Slack |

## Notes

- Claude never posts to Slack without explicit approval or the `--slack` flag — there are no surprise automated posts
- Slack formatting uses `*bold*` and `_italic_` — not markdown `**bold**`
- Tables don't render in Slack — Claude automatically converts them to bullet lists when posting
- The bot token gives read access only to channels it's been invited to; it cannot read private channels it hasn't been added to
