# Front Integration

Connects the project manager to Front so Claude can triage conversations, search tickets, look up contacts, draft replies, and surface urgent items during morning briefings.

## What it enables

- `/triage` — reads your Front inbox, categorizes conversations by urgency and type, and drafts replies for your review
- `/gm` — surfaces unread or urgent Front conversations in the morning briefing alongside Slack and email
- Conversation search — find tickets by keyword, tag, teammate, or status without leaving your terminal
- Contact lookup — look up vendor or user contact details from Front's address book
- Drafting — Claude drafts replies that you review and approve before sending

## Prerequisites

- A Front account with API access (any plan that supports API tokens)
- The Front MCP server built from source (`mcp-servers/frontapp/` in `it-automation-code`)
- 1Password CLI (`op`) installed and signed in — the API token is stored in 1Password

## Step-by-step setup

### 1. Create a Front API token

1. In Front, go to **Settings** (gear icon, bottom-left) → **Developers** → **API Tokens**
2. Click **Create token**
3. Name it something descriptive: `Claude MCP`
4. Select the scopes your workflow needs:

   **Read-only** (minimum for `/triage` and `/gm`):
   - `conversations:read`
   - `contacts:read`
   - `teammates:read`
   - `inboxes:read`
   - `tags:read`

   **Write** (add these if you want Claude to draft replies, add comments, or update conversations):
   - `conversations:write`
   - `contacts:write`

5. Click **Create** and copy the token — you won't see it again

### 2. Store the token in 1Password

1. Open 1Password
2. Navigate to the **Shared** vault (or whichever vault your team uses for service credentials)
3. Create a new item named `Front App MCP`
4. Add a field named `token` with the API token value

The `.mcp.json` config references this as `op://Shared/Front App MCP/token`.

### 3. Build the Front MCP server

The server lives in `it-automation-code/mcp-servers/frontapp/`. It's a TypeScript project — if it's already been built (the `dist/` directory exists), you can skip the build step.

To build:

```bash
cd /path/to/it-automation-code/mcp-servers/frontapp
npm install
npm run build
```

This produces `dist/index.js`, which is the server entry point.

### 4. Update `.mcp.json`

Add this block to your project's `.mcp.json`:

```json
{
  "mcpServers": {
    "frontapp": {
      "type": "stdio",
      "command": "op",
      "args": [
        "run", "--",
        "node", "/path/to/it-automation-code/mcp-servers/frontapp/dist/index.js"
      ],
      "env": {
        "FRONTAPP_API_TOKEN": "op://Shared/Front App MCP/token"
      }
    }
  }
}
```

Replace `/path/to/it-automation-code` with the actual absolute path on your machine. The `op run --` prefix injects the 1Password secret at runtime so the token is never stored in plaintext.

### 5. Verify the connection

Start a new Claude Code session and ask:

```
List my Front inboxes.
```

Claude should return your inboxes. If you get an auth error, check that the 1Password item name and field name exactly match `Front App MCP` and `token`.

## Available tools

| Tool | What it does |
|------|-------------|
| `search_conversations` | Search conversations by keyword, tag, status, or inbox |
| `get_conversation` | Fetch full details for a specific conversation |
| `update_conversation` | Change status, assignee, or tags on a conversation |
| `list_messages` | List all messages in a conversation |
| `send_reply` | Send a reply to a conversation (requires `conversations:write`) |
| `add_comment` | Add an internal note/comment to a conversation |
| `list_comments` | List internal comments on a conversation |
| `search_contacts` | Search contacts by name or email |
| `get_contact` | Fetch full details for a specific contact |
| `create_contact` | Create a new contact (requires `contacts:write`) |
| `list_teammates` | List all teammates in your Front workspace |
| `list_inboxes` | List all inboxes you have access to |
| `list_tags` | List all available tags |

## Commands that use this integration

| Command | What it does in Front |
|---------|----------------------|
| `/triage` | Reads assigned/open conversations, categorizes by urgency, drafts replies |
| `/gm` | Surfaces unread or urgent conversations in morning briefing |

## Notes

- Claude will never send a reply or post a comment without showing you the draft first and getting explicit approval
- The `send_reply` tool requires the `conversations:write` scope — if you only added read scopes during setup, sending will fail with a 403
- The MCP server uses the Front v2 REST API (`https://api2.frontapp.com/`)
- Token-based auth means no OAuth flow needed — just the API token from step 1
- If you rotate the API token in Front, update the `token` field in the 1Password item — no changes needed to `.mcp.json`
- The `op run --` wrapper requires 1Password CLI to be unlocked; if it times out, run `op signin` before starting Claude Code
