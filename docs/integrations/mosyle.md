# Mosyle Integration

Connects the project manager to Mosyle Business MDM so Claude can query your Apple device fleet, run compliance reports, manage device groups, and send MDM commands — all through natural language.

## What it enables

- Fleet inventory — list all enrolled devices, search by name, email, or serial number
- Compliance checks — FileVault escrow, SCEP certificate status, OS update compliance
- MDM commands — lock, wipe (with confirmation), restart, lost mode, clear passcode
- Device groups — add/remove devices from groups to trigger profile pushes
- App inventory — see what's installed across the fleet, cross-check against approved vendor list
- Stale device detection — find devices that haven't checked in
- `/run` — spawn a fleet report as a background task and save output to the project artifacts directory

## Prerequisites

- Mosyle Business account with API access enabled
- A service account in Mosyle (must be an Okta/SSO user in your org)
- Python 3.10 or later
- The Mosyle MCP server from `it-automation-code/mcp-servers/mosyle/`

## Step-by-step setup

### 1. Get your Mosyle API credentials

You need three things:

**Org API token**:
1. In Mosyle, go to **Organization → Integrations** (or **Settings → API**)
2. Generate or copy your **API Access Token**

**Service account credentials**:
- Create a dedicated service account in your identity provider (Okta or Google) that is also provisioned in Mosyle as an admin
- Use that account's email and password — these are what Mosyle uses to issue a JWT for API calls

Store all three in a `.env` file or in your secrets manager. See step 3.

### 2. Clone or locate the server

The Mosyle MCP server is at `it-automation-code/mcp-servers/mosyle/` — it's a Python package.

```bash
cd /path/to/it-automation-code/mcp-servers/mosyle
```

### 3. Install dependencies

With a virtual environment (recommended):

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -e .
```

Or with `uv` (faster):

```bash
uv venv && uv pip install -e .
```

### 4. Configure credentials

Create a `.env` file in `mcp-servers/mosyle/`:

```bash
cp .env.example .env
```

Edit `.env`:

```env
MOSYLE_TOKEN=<org API token from Mosyle → Organization → Integrations>
MOSYLE_USER=<service account email — must be provisioned in Okta>
MOSYLE_PASS=<service account password>
```

Do not commit `.env` to version control — add it to `.gitignore`.

### 5. Test the connection

```bash
source .venv/bin/activate
python -c "
import sys; sys.path.insert(0, 'src')
from dotenv import load_dotenv; load_dotenv()
from mosyle_mcp.client import post
data = post('devices', {'operation': 'list', 'options': {'os': 'mac'}, 'page': 1})
print('Connected! Status:', data.get('status'))
"
```

If you see `Connected! Status: OK`, you're good.

### 6. Update `.mcp.json`

Add this block to your project's `.mcp.json`:

```json
{
  "mcpServers": {
    "mosyle": {
      "command": "/path/to/it-automation-code/mcp-servers/mosyle/.venv/bin/python",
      "args": ["-m", "mosyle_mcp.server"],
      "cwd": "/path/to/it-automation-code/mcp-servers/mosyle/src",
      "env": {
        "MOSYLE_TOKEN": "your_org_api_token",
        "MOSYLE_USER": "service-account@yourcompany.com",
        "MOSYLE_PASS": "service_account_password"
      }
    }
  }
}
```

Replace all paths and credentials with your actual values. If you're using 1Password CLI, you can reference secrets as `op://Vault/Item/field` and wrap the command with `op run --`.

### 7. Verify the connection

Start a new Claude Code session and ask:

```
Give me a fleet summary for our Mosyle MDM.
```

Claude should return a count of enrolled devices broken down by OS type, stale device count, and compliance overview.

## Available tools

### Device inventory

| Tool | What it does |
|------|-------------|
| `list_devices` | All enrolled devices across mac/ios/ipad/tvos |
| `get_device` | Full details for one device by serial number |
| `search_devices` | Find devices by name, email, username, or serial |
| `get_fleet_summary` | High-level dashboard — totals, stale counts, OS breakdown |
| `get_device_detail_report` | Full health and compliance report for one device |

### App inventory

| Tool | What it does |
|------|-------------|
| `list_device_apps` | All apps across the fleet, aggregated by bundle ID |
| `get_device_apps` | Apps on a specific device |
| `get_app_compliance` | Cross-reference fleet apps against approved vendor list |

### Compliance

| Tool | What it does |
|------|-------------|
| `get_filevault_compliance` | Devices missing FileVault recovery key escrow |
| `get_scep_compliance` | Devices missing SCEP certificate |
| `get_os_compliance` | Devices with pending OS updates |
| `get_stale_devices` | Devices not checked in within configurable threshold |

### MDM commands (device actions)

| Tool | What it does |
|------|-------------|
| `lock_device` | Remotely lock a device with optional lock screen message |
| `wipe_device` | Remote wipe — **requires explicit `confirm=True`** |
| `restart_device` | Restart a supervised device |
| `shutdown_device` | Shut down a supervised device |
| `clear_passcode` | Clear the screen lock on a supervised device |
| `enable_lost_mode` | Enable Lost Mode on a supervised iOS device |
| `disable_lost_mode` | Disable Lost Mode |
| `play_lost_mode_sound` | Play an audible alert on a device in Lost Mode |
| `request_device_location` | Request GPS location from a device in Lost Mode |
| `force_inventory_update` | Force immediate MDM check-in and inventory refresh |
| `clear_pending_commands` | Clear backlogged MDM commands from a device queue |

### Device groups

| Tool | What it does |
|------|-------------|
| `list_device_groups` | All device groups with IDs and device counts |
| `add_device_to_group` | Add a device to a group (triggers profile push) |
| `remove_device_from_group` | Remove a device from a group |
| `cycle_device_group_membership` | Remove then re-add to force profile re-push |

### User management

| Tool | What it does |
|------|-------------|
| `list_users` | List all Mosyle users |
| `get_user` | Look up a user by email |
| `list_user_groups` | List all user groups |

### Remediation and utilities

| Tool | What it does |
|------|-------------|
| `remediate_scep_batch` | Cycle group membership for all SCEP-non-compliant devices (dry-run by default) |
| `check_connection` | Verify API connectivity and authentication |
| `get_raw_api_response` | Send a raw request to any Mosyle endpoint |

## Commands that use this integration

| Command | What it does |
|---------|-------------|
| `/run` | Generate fleet reports, compliance summaries, stale device audits — output saved to `projects/{slug}/artifacts/` |
| Direct tool calls | Ask Claude directly: "Lock device ABC123", "Show SCEP compliance", "Which Macs need an OS update?" |

## Example prompts

```
Show me all Mac devices that haven't checked in for more than 14 days.

Is Jane Smith's MacBook Pro enrolled? What's the SCEP status?

How many devices are running an outdated version of macOS?

Lock device with serial XYZ789 and show "Contact IT: x1234" on the screen.

Run a SCEP remediation dry run — what devices would be affected?

What unapproved high-risk apps are installed across the fleet?

Give me a full health report for device serial ABC123.
```

## Notes

- **Destructive commands require confirmation**: `wipe_device` requires `confirm=True` in the tool call. Claude will always show you what it's about to do and ask for approval before executing lock, wipe, lost mode, or shutdown
- MDM commands are queued in Mosyle and executed on the device's next check-in — typically within minutes if the device is online
- The server JWT token is cached for 23 hours and automatically refreshed — you won't be prompted to re-authenticate during a session
- SSL verification is disabled in the client to handle corporate TLS proxies — this is expected on managed networks
- The `listapps` permission must be enabled for your service account in Mosyle for app inventory tools to return data
- Custom attribute fields (FileVault status, SCEP status) show "Not Reported" until the corresponding scripts are deployed and have run on each device in Mosyle
- All requests go to `https://businessapi.mosyle.com/v1`
