# Google Workspace Integration

Connects the project manager to Gmail, Google Calendar, and Google Drive so Claude can triage email, pull calendar events into morning briefings, and search Drive for relevant documents.

## What it enables

- `/gm` — pulls today's calendar events and overnight email into the morning briefing
- `/triage` — reads Gmail inbox, categorizes messages, and drafts replies
- 1:1 prep script — checks your calendar for upcoming syncs and meetings, then pulls relevant context
- Drive search — find documents, spreadsheets, or slides referenced in project work
- General queries — ask about meetings, emails, or files without leaving your terminal

## Prerequisites

- A Google Workspace account (personal Gmail works too)
- `gws` CLI — the `@googleworkspace/cli` npm package
- `gcloud` CLI — Google Cloud SDK for application default credentials
- A GCP project with Gmail API, Calendar API, and Drive API enabled

## Step-by-step setup

### 1. Install the `gws` CLI

```bash
npm install -g @googleworkspace/cli
```

Verify: `gws --version`

### 2. Install the gcloud CLI

Download and install from [cloud.google.com/sdk](https://cloud.google.com/sdk/docs/install).

On macOS with Homebrew:

```bash
brew install --cask google-cloud-sdk
```

Verify: `gcloud --version`

### 3. Create a GCP project and enable APIs

1. Go to [console.cloud.google.com](https://console.cloud.google.com)
2. Create a new project (or use an existing one)
3. Note the **Project ID** — you'll need it later (e.g., `my-project-123456`)
4. Enable the required APIs — go to **APIs & Services → Library** and enable:
   - **Gmail API**
   - **Google Calendar API**
   - **Google Drive API**

### 4. Set up OAuth credentials

1. In your GCP project, go to **APIs & Services → OAuth consent screen**
2. Choose **External** (or Internal if your org is on Google Workspace)
3. Fill in app name (e.g., `GWS MCP`), support email, and developer contact
4. On the **Scopes** step, add the Gmail, Calendar, and Drive scopes you need
5. Add your email as a test user
6. Go to **APIs & Services → Credentials → Create Credentials → OAuth client ID**
7. Application type: **Desktop app**
8. Download the JSON credentials file

### 5. Authenticate with `gws`

```bash
gws auth setup
```

Follow the prompts — it will ask for your credentials JSON and open a browser for OAuth consent.

Then log in:

```bash
gws auth login
```

Complete the browser OAuth flow. Credentials are stored securely in your OS keyring.

### 6. Note your GCP project ID

Find your Project ID in the GCP Console header or with:

```bash
gcloud config get-value project
```

You'll need this for API calls — all Google Workspace API requests require the `X-Goog-User-Project` header set to your project ID.

### 7. Update `.mcp.json`

Add this block to your project's `.mcp.json`:

```json
{
  "mcpServers": {
    "gws": {
      "command": "gws",
      "args": [
        "mcp",
        "-s",
        "gmail,calendar,drive"
      ]
    }
  }
}
```

To add more services (Docs, Sheets, etc.), extend the `-s` list:

```json
"args": ["mcp", "-s", "gmail,calendar,drive,docs,sheets"]
```

### 8. Verify the connection

Start a new Claude Code session and ask:

```
What's on my calendar today?
```

Claude should return your calendar events for today.

## Important: quota project header

All Google Workspace API calls internally require the `X-Goog-User-Project` header set to your GCP project ID. The `gws` MCP server handles this automatically once authenticated, but if you're making raw API calls (e.g., via `curl` for debugging), include:

```bash
TOKEN=$(gcloud auth application-default print-access-token)
curl -H "Authorization: Bearer $TOKEN" \
     -H "X-Goog-User-Project: YOUR_GCP_PROJECT_ID" \
     "https://www.googleapis.com/calendar/v3/calendars/primary/events"
```

## Configuring which services are exposed

The `-s` argument to `gws mcp` controls which Google services the MCP server exposes. Available services:

| Service | `-s` value | What it provides |
|---------|-----------|-----------------|
| Gmail | `gmail` | Read/search/draft email |
| Calendar | `calendar` | Read events, check schedules |
| Drive | `drive` | Search and read files |
| Docs | `docs` | Read and edit Google Docs |
| Sheets | `sheets` | Read and write spreadsheets |

Only enable the services you need — each additional service slightly expands the tool surface.

## Commands that use this integration

| Command | What it does |
|---------|-------------|
| `/gm` | Pulls today's calendar events and unread email for morning briefing |
| `/triage` | Reads Gmail inbox, categorizes, surfaces action items, drafts replies |
| 1:1 prep script | Checks calendar for upcoming meetings, pulls project context |
| `/search --gmail` | Searches Gmail alongside project logs |

## Notes

- OAuth tokens are stored in your OS keyring by `gws` — not in plaintext files
- The `gcloud` application default credentials (`gcloud auth application-default login`) are separate from your `gws` auth — both may be needed depending on how you're calling the APIs
- If you rotate or revoke credentials, run `gws auth login` again to re-authenticate
- Calendar events are fetched for the current day and the next few days during `/gm`; the time window can be adjusted in your CLAUDE.md preferences
- Gmail read access is used to surface email — Claude will not send email without explicit approval
