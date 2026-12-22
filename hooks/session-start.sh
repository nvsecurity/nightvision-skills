#!/usr/bin/env bash
# SessionStart hook for the NightVision plugin (Claude Code).
#
# Prints a short note that Claude Code adds to the session context:
# - the secure-build and ship-check skills apply to app work in this session;
# - with NIGHTVISION_ENFORCE=1, ship-check is required before app work is
#   complete, and the Stop hook checks for it;
# - the NightVision CLI (which provides the MCP server the plugin registers) is
#   missing, has no `nightvision mcp`, or is older than the supported minimum;
# - a user-level NightVision MCP server duplicates the plugin's.
#
# With NIGHTVISION_ENFORCE=1 it also records when the session started, so the
# Stop hook only counts files changed during the session, not ones already
# uncommitted before it.
#
# It runs only `nightvision mcp --help`, `nightvision version`, jq (when present)
# and file operations in the plugin's data
# directory, and always exits 0 so a problem here can never block a session.

MIN_CLI_VERSION="0.26.0"

# True when $1 is strictly older than $2 (both major.minor.patch).
version_below() {
  local IFS=.
  local -a a=($1) b=($2)
  local i
  for i in 0 1 2; do
    local x=${a[i]:-0} y=${b[i]:-0}
    if ((10#$x < 10#$y)); then return 0; fi
    if ((10#$x > 10#$y)); then return 1; fi
  done
  return 1
}

if [ "${NIGHTVISION_ENFORCE:-}" = "1" ]; then
  input=""
  [ -t 0 ] || input=$(cat 2>/dev/null)
  session=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
  state_dir="${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/nightvision-$(id -u 2>/dev/null)}/nightvision-stop-gate"
  if [ -n "$session" ] && mkdir -p "$state_dir" 2>/dev/null; then
    # Keep the first start time when a session resumes or compacts.
    [ -f "$state_dir/$session.start" ] || date +%s > "$state_dir/$session.start" 2>/dev/null
    # Drop state from sessions older than a week.
    find "$state_dir" -type f -mtime +7 -exec rm -f {} + 2>/dev/null
  fi

  echo "NightVision enforcement is on: when this session creates or materially changes a web app, API, route handler, auth logic or data access, follow the secure-build skill while writing it and run the ship-check skill before you tell the developer the work is done. Work is not complete until the app's .nightvision/ directory records a scan run after the change (manifest.json from a scan, or retest.json from verify-fix), or you have stated the concrete blocker that prevented the scan."
else
  echo "NightVision: when this session creates or materially changes a web app, API, route handler, auth logic or data access, follow the secure-build skill while writing it, and before you tell the developer it is done, offer to run the ship-check skill (a NightVision scan of the running app, with fixes verified by retest)."
fi

echo "NightVision tools: for any NightVision task (projects, targets, app logins, scope, starting or watching scans, triaging findings, reports), load the matching NightVision skill before the first NightVision call (scan-configuration for setup, app-security-scan to scan an app, scan-triage for results, scan-report for a shareable report, source-intelligence for specs, verify-fix for retests, fix-weak-cryptography for weak cryptography findings in code), and do the work through the NightVision MCP tools (named mcp__nightvision__* when the server is configured directly, mcp__plugin_nightvision_nightvision__* when it comes with a plugin) when they are connected; if they are not, tell the developer to check that the NightVision CLI is installed and logged in ('nightvision login') and to restart the session, because this plugin registers the server. Use the nightvision CLI only for a step the MCP tools do not cover, and say which step. Never call the NightVision REST API directly with curl or a script."

if ! command -v nightvision >/dev/null 2>&1; then
  echo "NightVision CLI not found on PATH, so the NightVision MCP tools (which this plugin registers as 'nightvision mcp') and NightVision scans will fail. If the developer asks for a scan or ship-check, tell them to install the CLI first (https://docs.nightviz.ai/welcome/tutorials-and-guides/installing-the-cli/), run 'nightvision login', and restart the session."
  exit 0
fi

# The plugin registers the MCP server as `nightvision mcp`. An older CLI answers
# an unknown command with its general usage and exit 0, so look for the
# command's own help text rather than the exit code.
if ! nightvision mcp --help 2>&1 | grep -q "NightVision MCP server"; then
  echo "This NightVision CLI has no MCP server (nightvision mcp), so the NightVision MCP tools are unavailable. Suggest the developer upgrade the CLI and restart the session."
fi

# A user-level server named nightvision (from an earlier 'nightvision mcp
# install') shows every tool twice next to the plugin's. Only checked with jq;
# without it the check is skipped rather than guessed.
claude_json="${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json"
if command -v jq >/dev/null 2>&1 && [ -f "$claude_json" ] \
  && jq -e '.mcpServers.nightvision' "$claude_json" >/dev/null 2>&1; then
  echo "A user-level NightVision MCP server is also configured, so the NightVision tools appear twice (mcp__nightvision__* and mcp__plugin_nightvision_nightvision__*). Suggest the developer remove it with 'claude mcp remove nightvision --scope user', since the plugin provides the server."
fi

# The CLI prints its version on stderr.
version_output=$(nightvision version 2>&1)
if [[ $version_output =~ [Vv]ersion[[:space:]]+v?([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
  cli_version="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}.${BASH_REMATCH[3]}"
  if version_below "$cli_version" "$MIN_CLI_VERSION"; then
    echo "NightVision CLI $cli_version is older than the supported minimum $MIN_CLI_VERSION, so some NightVision tools may fail. Suggest the developer upgrade it before scanning."
  fi
fi

exit 0
