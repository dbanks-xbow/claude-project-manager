# Notion Integration

Connects the project manager to your Notion workspace so Claude can search pages, read meeting notes, fetch database entries, and create or update pages as part of briefings and triage.

## What it enables

- `/gm` — searches recently updated Notion pages relevant to active projects and includes them in the morning briefing
- `/triage` — surfaces Notion pages with action items or follow-ups alongside email and Slack
- `/capture` — pulls Slack threads or meeting notes into a Notion page or a project log entry
- General queries — ask Claude to find, read, or create any Notion page without leaving your terminal

## Prerequisites

- A Notion account
- Access to the workspace you want to connect (personal workspaces and team workspaces both work)
- No API token needed — authentication is handled via OAuth through Notion's official MCP server

## Step-by-step setup

### 1. Authorize the Notion MCP connection

1. Go to [mcp.notion.com](https://mcp.notion.com)
2. Sign in with your Notion account
3. Select the workspace you want to connect
4. Click **Allow access** to authorize the MCP connection
5. Notion handles the OAuth token automatically — nothing to copy or store

### 2. Update `.mcp.json`

Add this block to your project's `.mcp.json`:

```json
{
  "mcpServers": {
    "notion": {
      "type": "http",
      "url": "https://mcp.notion.com/mcp"
    }
  }
}
```

That's it. The HTTP type means Claude Code connects to Notion's hosted MCP server directly — no local process to manage.

### 3. Verify the connection

Start a new Claude Code session and ask:

```
Search Notion for pages updated this week.
```

Claude should return a list of recently modified pages from your connected workspace.

## Available tools

The Notion MCP server exposes the following tools:

| Tool | What it does |
|------|-------------|
| `notion-search` | Full-text search across pages and databases |
| `notion-fetch` | Read the full content of any page by ID or URL |
| `notion-create-pages` | Create new pages in any parent page or database |
| `notion-update-page` | Update page properties or content |
| `notion-duplicate-page` | Duplicate an existing page |
| `notion-move-pages` | Move pages to a different parent |
| `notion-create-database` | Create a new database |
| `notion-query-data-sources` | Query database entries with filters |
| `notion-query-meeting-notes` | Query meeting notes databases |
| `notion-update-data-source` | Update database entries |
| `notion-create-view` | Create a new database view |
| `notion-update-view` | Modify an existing view |
| `notion-get-comments` | Read comments on a page |
| `notion-create-comment` | Add a comment to a page |
| `notion-get-users` | List workspace members |
| `notion-get-teams` | List workspace teams |

## Commands that use this integration

| Command | What it does in Notion |
|---------|----------------------|
| `/gm` | Searches for pages updated in the last 24h related to active projects |
| `/triage` | Scans for pages with action items or @-mentions |
| `/capture` | Creates or updates Notion pages from Slack threads |

## Notes

- The Notion MCP server searches across your entire connected workspace including any Slack, Drive, or GitHub content synced into Notion AI
- Search results are ranked by relevance and recency — Notion's own search algorithm
- Page access follows your existing Notion permissions — Claude can only see pages your account can see
- If you have multiple Notion workspaces, you connect one at a time through [mcp.notion.com](https://mcp.notion.com); switch by re-authorizing with a different workspace selected
- No local dependencies to install or maintain — the server is hosted by Notion
