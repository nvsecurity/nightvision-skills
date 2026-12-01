---
name: scan-configuration
description: Set up NightVision DAST scans through the NightVision MCP tools. Use before creating or changing any NightVision project, target, app login (Playwright script, header, cookie), crawler path, traffic recording or scope exclusion, when choosing a scan account and data for coverage, scanning production safely, or preparing a private network scan.
allowed-tools: Bash, mcp__nightvision__auth-status, mcp__nightvision__doctor, mcp__nightvision__preflight-app, mcp__nightvision__list-projects, mcp__nightvision__get-project-details, mcp__nightvision__list-targets, mcp__nightvision__find-target, mcp__nightvision__get-target-details, mcp__nightvision__create-target, mcp__nightvision__list-auth-credentials, mcp__nightvision__get-auth-credential, mcp__nightvision__save-playwright-script, mcp__nightvision__update-playwright-script, mcp__nightvision__login-help, mcp__nightvision__create-header-credential, mcp__nightvision__create-cookie-credential, mcp__nightvision__assign-credential-to-targets, mcp__nightvision__add-additional-paths, mcp__nightvision__list-additional-paths, mcp__nightvision__record-traffic, mcp__nightvision__list-traffic, mcp__nightvision__download-traffic, mcp__nightvision__get-scan-paths, mcp__plugin_nightvision_nightvision__auth-status, mcp__plugin_nightvision_nightvision__doctor, mcp__plugin_nightvision_nightvision__preflight-app, mcp__plugin_nightvision_nightvision__list-projects, mcp__plugin_nightvision_nightvision__get-project-details, mcp__plugin_nightvision_nightvision__list-targets, mcp__plugin_nightvision_nightvision__find-target, mcp__plugin_nightvision_nightvision__get-target-details, mcp__plugin_nightvision_nightvision__create-target, mcp__plugin_nightvision_nightvision__list-auth-credentials, mcp__plugin_nightvision_nightvision__get-auth-credential, mcp__plugin_nightvision_nightvision__save-playwright-script, mcp__plugin_nightvision_nightvision__update-playwright-script, mcp__plugin_nightvision_nightvision__login-help, mcp__plugin_nightvision_nightvision__create-header-credential, mcp__plugin_nightvision_nightvision__create-cookie-credential, mcp__plugin_nightvision_nightvision__assign-credential-to-targets, mcp__plugin_nightvision_nightvision__add-additional-paths, mcp__plugin_nightvision_nightvision__list-additional-paths, mcp__plugin_nightvision_nightvision__record-traffic, mcp__plugin_nightvision_nightvision__list-traffic, mcp__plugin_nightvision_nightvision__download-traffic, mcp__plugin_nightvision_nightvision__get-scan-paths
---

# NightVision Scan Configuration

Use this skill when helping users set up everything needed before running a NightVision DAST scan — targets, authentication, traffic recordings, projects, and scope control.

## Agent workflow

When a user asks to configure a scan:

1. **Check prerequisites** — call the MCP `auth-status` (or `doctor`) tool. If the NightVision MCP tools are not connected, say so and fall back to the CLI: verify it is available (`nightvision --help`) and logged in (`nightvision whoami`).
2. **Determine what exists** — use the MCP `list-projects`, `list-targets` and `list-auth-credentials` tools (CLI: `nightvision project list`, `nightvision target list -p <project>`, with `--format json` for structured parsing)
3. **Create the project** (if needed) — projects organize targets, scans, and auth resources
4. **Create the target** — web app or API, with the correct URL and spec
5. **Set up authentication** (if needed) — determine the method and guide the user through it. Log in as a dedicated scan account with realistic data, not an empty one (see [Set up for coverage](#set-up-for-coverage))
6. **Record traffic** (if needed) — for apps with complex workflows or dynamic identifiers
7. **Configure scope** — set exclusions to avoid scanning health checks, admin endpoints, etc., and protect data the scan can change
8. **Verify readiness** — confirm the target is reachable and the auth works (`--login-check`, below)

For an app with users and data, read [Set up for coverage](#set-up-for-coverage) before the first scan: an authenticated scan of an empty account, or of a single-page app without its API, completes and reports SUCCEEDED while testing a fraction of the app.

## Which tool to use

Do NightVision work through the NightVision MCP tools when they are connected. They validate input, keep secrets out of the conversation and fence content that came from the scanned app. Use the CLI only for a step no MCP tool covers, and tell the user which step that was. Never call the NightVision REST API directly with `curl` or a script: it skips those protections and puts tokens in shell history and transcripts.

| Task | MCP tool | CLI when no MCP tool covers it |
|------|----------|-------------------------------|
| Check login and setup | `auth-status`, `doctor`, `preflight-app` | `nightvision whoami` |
| See projects and targets | `list-projects`, `get-project-details`, `list-targets`, `find-target`, `get-target-details` | |
| Create a project | none | `nightvision project create` |
| Create a target | `create-target` | |
| Change a target's URL, spec or scope exclusions | none | `nightvision target update` |
| App login by script | `save-playwright-script`, `update-playwright-script`, `login-help` | `nightvision auth playwright create` (records in the user's browser) |
| App login by header or cookie | `create-header-credential`, `create-cookie-credential` | |
| Attach a login to targets | `assign-credential-to-targets` | |
| Check a login before scanning | none | `nightvision scan --login-check` |
| Pages the crawler should visit | `add-additional-paths`, `list-additional-paths` | |
| Traffic recordings | `record-traffic`, `list-traffic`, `download-traffic` | `nightvision traffic upload` |
| Start and watch a scan | `run-app-security-scan` (an app you build), `start-scan`, `wait-for-scan`, `get-scan-status` | `nightvision scan` |
| Check coverage after a scan | `get-scan-paths` | |

**Related skills:** Use `ci-cd-integration` for pipeline setup, `source-intelligence` for spec extraction, `scan-triage` for interpreting results.

## Projects

Projects are organizational containers for targets, scans, and auth resources. They can be shared with team members.

```bash
# Create a project
nightvision project create -n my-project

# List projects
nightvision project list

# Set default project (used when -p flag is omitted)
nightvision project set -p my-project

# Share — done through the web UI at app.nightviz.ai
```

## Targets

Two types: **Web** (URL only) and **API** (URL + OpenAPI/Postman spec).

### Creating targets

```bash
# Web target
nightvision target create my-web-app https://staging.example.com \
  --type WEB -p my-project

# API target with local spec file (.json, .yml, .yaml, .swagger, .postman)
nightvision target create my-api https://api.example.com \
  --type API -p my-project --spec-file openapi-spec.yml

# API target with remote spec URL
nightvision target create my-api https://api.example.com \
  --type API -p my-project --spec-url https://api.example.com/openapi.json

# Idempotent create-or-update (useful in automation)
nightvision target create my-api $URL --type API -p my-project --spec-file spec.yml \
  || nightvision target update my-api -p my-project --spec-file spec.yml
```

### Updating targets

```bash
# Update the spec file
nightvision target update my-api -p my-project --spec-file new-spec.yml

# Update the target URL
nightvision target update my-api -p my-project -u https://new-staging.example.com

# List targets in a project
nightvision target list -p my-project
```

### API spec sources

For API targets, the spec can come from:
- **Local file** (`--spec-file`) — JSON or YAML OpenAPI/Swagger or Postman collection
- **Remote URL** (`--spec-url`) — publicly accessible spec endpoint
- **Source Intelligence** (`nightvision openapi extract`) — extracted from source code (see the `source-intelligence` skill)
- **Postman conversion** — convert Postman collections to OpenAPI with `p2o` (npm: `postman-to-openapi`)

## Authentication

NightVision supports three auth methods. The agent should help the user choose the right one.

| Method | Use when | Agent can help? |
|--------|----------|----------------|
| Playwright (interactive login) | Form-based logins, OAuth flows, MFA | No — requires user's browser |
| Headers | API keys, bearer tokens, static auth headers | Yes — agent can construct the command |
| Cookies | Session cookies from a logged-in browser | Partially — user provides cookie values |

### Playwright authentication (user must run locally)

Records a browser-based login flow that NightVision replays during scans. This requires an interactive browser session — instruct the user to run this themselves.

```bash
# Create — opens Chrome, user logs in, closes window to finish
nightvision auth playwright create my-auth https://myapp.example.com

# Update an existing recording
nightvision auth playwright update my-auth https://myapp.example.com
```

NightVision stores the recording securely and replays it before each scan. Screenshots and video are captured to verify login success.

### Header authentication

For APIs using static auth headers (API keys, bearer tokens). The agent can help build this command.

```bash
# Single header
nightvision auth headers create my-auth \
  -H "Authorization: Bearer eyJhbGciOi..."

# Multiple headers
nightvision auth headers create my-auth \
  -H "Authorization: Bearer eyJhbGciOi..." \
  -H "X-API-Key: abc123"

# Update headers on existing auth
nightvision auth headers update my-auth \
  -H "Authorization: Bearer new-token..."
```

### Cookie authentication

```bash
nightvision auth cookies create my-auth \
  --cookie "session_id=abc123; Path=/; HttpOnly"
```

### Managing auth resources

```bash
# List all auth credentials
nightvision auth list -p my-project

# Delete auth credentials
nightvision auth delete my-auth -p my-project
```

### Using auth in scans

```bash
# By name
nightvision scan my-target -p my-project --auth my-auth

# By UUID
nightvision scan my-target -p my-project -C <credentials-uuid>

# Explicitly skip auth
nightvision scan my-target -p my-project --no-auth
```

### Verify the login before a full scan

A scan whose login silently failed still completes, but it only tests the public surface and reports far fewer findings. Check the login first, and gate CI on it:

```bash
# Run only the login script (no crawl, no engines); exits non-zero unless a session was captured
nightvision scan my-target -p my-project --auth my-auth --login-check

# Also probe a page that needs the session
nightvision scan my-target -p my-project --auth my-auth --login-check \
  --validation-url https://app.example.com/account \
  --validation-must-contain "Sign out"
```

Exit codes with `--validation-url`: `0` verified, `1` infrastructure problem or incomplete, `2` failed, `3` inconclusive. `--validation-status` sets the allowed HTTP codes (default exactly 200) and `--validation-must-not-contain` catches a login page served with 200.

### Writing a Playwright login script

When the login script is written or edited by hand (or saved through the MCP `save-playwright-script` tool) rather than recorded:

- Use only the Playwright sync API on `page` and locators. Do not depend on other imports such as `re` or `expect`: the script is run in a controlled runner, so a `NameError` for a module the script imported is a script problem, not a login failure.
- End the script by waiting for an element that only a signed-in user sees (an account menu, the organization name), not just a URL change, so a login that lands on an error page fails the check instead of passing it.
- Do not leave real passwords in a script kept in the repo; the stored credential keeps them as secrets.

## Set up for coverage

A scan that completes is not the same as a scan that tested the app. These are the setups that decide how much of an authenticated app NightVision actually reaches; check each one with the user before the first scan.

### Scan as a dedicated account with realistic data

- Create a dedicated scan user (and, in a multi-tenant app, its own organization or workspace). Never scan as a real person's account: the scan clicks through the UI and calls every API operation, and the account's data and settings may change.
- Give that account representative data: at least one of each main object the app manages (projects, records, orders, whatever the app is about), so list pages have rows, detail pages exist, and IDs are real. An empty account gives the crawler nothing behind its list pages, and an API scan of it gets 404s and validation errors on every operation that takes an ID.
- Give it the role whose access you want tested; an admin reaches more pages, a regular user tests what most users can do. Scan both when access control matters.

### Give API operations real IDs

An API scan fills path and query parameters from the spec. When a parameter has no `example`, the generated value (often the parameter's name, or `10`) fails validation, so the request never reaches the operation's logic and the operation is only tested for input handling.

- Add `example` values that hold real IDs from the scan account to the spec's path parameters (for `{id}`, `{projectId}` and similar), then upload the spec with `nightvision target update --spec-file`. Keep the examples in a scan-specific copy of the spec if the published one must stay generic.
- Or record traffic (below) while using the app as the scan account, so the scan replays requests with real identifiers.
- After the scan, check the response codes in the scan's paths (MCP `get-scan-paths`): mostly 400 and 404 means the IDs did not resolve.

### Single-page apps: scan the app and its API

When the web app's pages are served from one host and its data comes from another (`app.example.com` calling `api.example.com`), a WEB target on the app host tests the pages and headers but not the API requests the pages make. Create both:

- a WEB target for the app host, with the login script, and
- an API target for the API host, with the spec (from Source Intelligence where supported) and a header or script credential for the same scan account.

For a single-page app, the scan's path list shows requests to the server, mostly the page shell and its JavaScript and CSS files, not each route visited inside the browser. Judge web coverage by the pages and findings, and API coverage by the API target's paths.

### Protect data the scan can change

- **The crawler clicks buttons.** In dialogs and forms it may press Create, Save or Delete, which creates or removes real records. On any environment whose data matters, exclude destructive and membership controls with `--exclude-xpath` (for example `//button[normalize-space()='Delete']`, `//button[normalize-space()='Remove']`) and exclude pages that manage members, roles, billing and API keys with `--exclude-url`. Review the scan account's data after the first scan.
- **The API scan calls every operation in the spec,** including `PUT`, `PATCH` and `DELETE`. With a dedicated scan account, the changes stay inside that account; exclude operations that act outside it (invitations, email sending, billing, webhooks to third parties) with `--exclude-url`.
- Never point a scan at an account whose credentials, members or settings someone depends on.

### Scanning production

Prefer a staging copy with production-like data. When the scan must run against production (an annual scan for an audit, for example):

- Run it with the dedicated scan account and the exclusions above.
- Run the web and API scans one after the other, not at once: the API scan can change the scan account (its profile, organization, tokens) while the web scan relies on logging in as it.
- Expect a burst of load: the active scan of an API sends hundreds of requests per second for a few minutes. Schedule a quiet hour and tell whoever watches production alerts, because malformed inputs commonly trigger 5xx alerts (each 500 from bad input is a robustness bug worth fixing, even when nothing is exploitable).
- Afterwards, check the scan account for records the scan created and remove them.

## HTTP traffic recording

Recording HTTP traffic (HAR files) improves scan coverage for apps with:
- Pages behind complex business logic workflows
- Endpoints requiring valid UUIDs or dynamic identifiers not in the API spec

The HAR file is recorded once and replayed in all subsequent scans on that target.

```bash
# Record traffic — opens Chrome, user interacts with the app, then closes
nightvision traffic record my-recording https://myapp.example.com/workflow \
  --target my-target --output traffic.har

# Upload an existing HAR file
nightvision traffic upload traffic.har --target my-target

# List recorded traffic for a target
nightvision traffic list --target my-target

# Download a recording
nightvision traffic download my-recording --output traffic.har
```

Traffic recording requires a browser — instruct the user to run this locally.

## Scope control

Control which URLs and elements are included or excluded from scans.

```bash
# Exclude URL patterns (regex, comma-separated)
nightvision target update my-target -p my-project \
  --exclude-url "/health,/metrics,/admin.*,/api/internal.*"

# Exclude elements by XPath (for web targets)
nightvision target update my-target -p my-project \
  --exclude-xpath "//button[@id='delete'],//a[@class='logout']"

# Clear all exclusions
nightvision target update my-target -p my-project --exclude-url ""
nightvision target update my-target -p my-project --exclude-xpath ""
```

Common exclusion patterns:
- `/health`, `/healthz`, `/ready` — health check endpoints
- `/metrics`, `/prometheus` — monitoring endpoints
- `/admin.*` — admin panels (if not in scope)
- Logout buttons/links — prevents the scanner from logging itself out

## Private networks (Smart Proxy)

NightVision can scan targets that are not publicly accessible. The Smart Proxy is built into the CLI and activates automatically when the target is unreachable from the internet.

Supported environments: localhost, Docker containers, Kubernetes clusters, staging servers, corporate data centers.

```bash
# Smart Proxy activates automatically for private targets
nightvision scan my-target -p my-project

# Force Smart Proxy even if the target appears public
nightvision scan my-target -p my-project --force-private-scan
```

### Firewall whitelisting

If the target is behind a corporate firewall, whitelist these NightVision AWS NAT Gateway IPs:
- 44.210.184.14
- 3.210.133.44
- 18.210.3.10
- 52.207.103.176
- 52.201.44.112
- 50.17.248.188

## Listing scans

View scan history and status across projects.

```bash
# List scans in the current (or set) project
nightvision scan list

# Filter by one or more projects
nightvision scan list -p my-project
nightvision scan list -p project-a -p project-b

# List scans across all projects
nightvision scan list --all
```

Output includes scan ID, target name, status, start time, duration, and issue count.

## Scan duration

The CLI default is 30 minutes, which suits API targets with a spec. Web applications need longer to crawl: use `--max-duration-minutes 120` for a full web-app scan (allowed range 30 to 480). After a scan, compare the discovered path count (MCP `get-scan-paths`) with what you expect; a low count usually means a login or reachability problem, not a clean app.

```bash
nightvision scan my-webapp -p my-project --auth my-auth --max-duration-minutes 120
```

## Scan engine options

```bash
# Disable Nuclei (ZAP only)
nightvision scan my-target -p my-project --no-nuclei

# Disable ZAP (Nuclei only)
nightvision scan my-target -p my-project --no-zap

# Disable specific ZAP alert IDs
nightvision scan my-target -p my-project --disable-zap-active-alerts 40012,40014

# Disable specific Nuclei template folders
nightvision scan my-target -p my-project --disable-nuclei-folders cves/2021

# Skip some of the target's custom Nuclei templates for this scan (template IDs; CLI 0.22.8+)
nightvision scan my-target -p my-project --disable-nuclei-templates tmpl-id-1,tmpl-id-2
```

Through the MCP server (v0.4.0+), `start-scan` can also run **only** chosen custom Nuclei templates (`run_only_nuclei_templates`, by id or name) and turn ZAP off with `no_zap`; this needs CLI 0.22.8 or later.

## AI endpoints (LLM-backed routes)

Routes that send user input to an AI model need different testing: ordinary attack payloads cost model tokens and produce misleading results there. Each URL and API target has an **LLM Endpoints** tab in the web app:

- Endpoints found by Source Intelligence (routes tagged `llm-query` in an uploaded spec) are added and switched on automatically, labeled "from spec" (or "from spec, unsure" when the analysis guessed). Users can add paths by hand (write path parameters as `{name}`), switch any entry off, and delete the ones they added. A target holds up to 100.
- Every scan keeps the ordinary active checks off switched-on endpoints. In a scan's Paths tab, crawled paths matched to a listed endpoint carry an "LLM" chip.
- **Scan for AI endpoints** on the same tab runs a quick scan that finds model-backed endpoints the list is missing (reported as "LLM-backed Endpoint Detected") and adds them. The target's Last Scanned date does not count these scans.
- Regular scans run the AI-specific checks against AI endpoints, for example **LLM Cloud Metadata Exposure**.

For an agent: on an API target with supported source, upload the spec with `nightvision openapi extract . -t <target> -p <project>` so the list fills itself; otherwise the AI endpoint scan or a full scan finds them. Then point the user to the LLM Endpoints tab to review the list. For private (Smart Proxy) targets, run a normal CLI scan.

## Quantum readiness

Each target (except GitHub targets) has a **Quantum readiness** tab. Quantum readiness is on by default for organizations; NightVision support can switch it off for one. It is kept apart from the vulnerability list so readiness findings never bury exploitable issues.

- **From scans:** a TLS handshake probe on each in-scope host (records whether it negotiates hybrid post-quantum key exchange such as X25519MLKEM768, classical only, or legacy TLS), JWT signing algorithms seen in live traffic, and OIDC/JWKS discovery for in-scope issuers. Probes touch only hosts in the scan scope.
- **From source:** upload a `--weak-crypto` report with `nightvision openapi extract` (see `source-intelligence`).
- Each finding shows where it is (host, or file and line), the algorithm, the recommended replacement, the NIST deprecation and disallow years, and a status: Fix now, Migrate by 2030, Plan by 2035, Ready or Unknown.
- Export the inventory from the tab as CSV or as a CycloneDX CBOM.

## Verification checklist

Before running a scan, verify:

1. **Token** — `NIGHTVISION_TOKEN` is set (or user is logged in; `nightvision whoami` confirms it)
2. **Target** — exists and URL is correct (`nightvision target list -p my-project`)
3. **Spec** (API targets) — uploaded and processing complete (CLI auto-retries if not ready)
4. **Auth** (if needed) — recorded, associated with the project (`nightvision auth list -p my-project`), and passing `--login-check`
5. **Reachability** — target is accessible from the machine running the scan (or Smart Proxy will handle it)
6. **Scan account** (authenticated scans) — a dedicated account with representative data, not a real person's and not empty
7. **Coverage setup** — API path parameters have real `example` IDs (or traffic is recorded); a single-page app has both a WEB and an API target
8. **Data protection** — destructive buttons and member, billing and key pages excluded wherever the data matters
