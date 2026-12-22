---
name: fix-weak-cryptography
description: Fix the weak and quantum-vulnerable cryptography NightVision found in a target's source code, then rerun Source Intelligence to confirm the findings resolved. Use when a user asks to fix, migrate or work through weak cryptography, quantum readiness or "Fix now" findings, or asks what cryptography in their code NightVision flagged. Drives the NightVision MCP `list-source-findings` and `run-source-intelligence` tools.
allowed-tools: Bash, Read, Grep, Edit, Write, mcp__nightvision__auth-status, mcp__nightvision__find-target, mcp__nightvision__list-targets, mcp__nightvision__list-source-findings, mcp__nightvision__get-source-finding, mcp__nightvision__run-source-intelligence, mcp__plugin_nightvision_nightvision__auth-status, mcp__plugin_nightvision_nightvision__find-target, mcp__plugin_nightvision_nightvision__list-targets, mcp__plugin_nightvision_nightvision__list-source-findings, mcp__plugin_nightvision_nightvision__get-source-finding, mcp__plugin_nightvision_nightvision__run-source-intelligence
---

# Fix Weak Cryptography

NightVision's Source Intelligence reads the code and reports where it chooses weak or quantum-vulnerable cryptography: algorithms, modes, key sizes, JWT settings, committed keys and TLS configuration. Each finding has a readiness status, a file and line, and remediation text. This skill hands those findings to you, fixes them in code, and reruns the extraction to prove they are gone.

Use only what each finding says. Its `Remediation` text names the replacement (for post-quantum work that is ML-KEM for key establishment, ML-DSA or SLH-DSA for signatures, where the finding says so). Do not invent algorithm advice the finding does not give; if the remediation does not cover a case, say so and ask.

These are migration work items with deadlines, not exploitable vulnerabilities. Do not present them as live attacks, and do not mix them into a report of DAST findings as if they were.

## What you need

- The NightVision MCP server, signed in (`auth-status`), from CLI 0.37.0 or later: earlier releases have no `list-source-findings`, `get-source-finding` or `root_path` argument (`nightvision version` shows the release).
- The target the code was uploaded to, by name or ID, and its project if the name is not unique. If the user does not know it, `find-target` or `list-targets` will show it.
- The source directory, and the exact scope of the earlier extraction that uploaded to that target: `source_paths`, `root_path`, `langs` and `exclude`. A target matches its findings by their file path from the root, so a rerun with a different root resolves every finding and reports it again as new, and a different scope resolves findings it never looked at. If the earlier run was the CLI or a CI job, its `--root-path` is the `root_path`. If you cannot tell what the earlier run used, ask the user before rerunning.
- Whether that earlier run was a CLI or CI run that used `--no-default-excludes`, `--import-root`, `--import-package`, `--cnsa` or `--no-cnsa`. These are part of the scope too, and `run-source-intelligence` cannot pass them, so its rerun can resolve findings that are still in the code. Check the CI job or ask. If any was used, do not rerun with the tool: stop after step 4 and ask the user to rerun the original command or CI job, then confirm with step 6.
- If the target has no source findings because code was never extracted to it, run `run-source-intelligence` first (see `source-intelligence`), with `target` set and `no_target` false. Choose the `root_path` then (the repository's top level), and keep it for every later run.

## Workflow

1. **List the findings.** Call `list-source-findings` with the `target` (and `project` or `project_id` when several projects share the name) and `format: "text"`. The default `status` is open, and findings a person dismissed in the web app are left out. Note each finding's ID (`Finding: <rule> (<id>)`) for step 6. Work in this order:
   - `readiness_status: ["fix-now"]` first,
   - then findings with `reach` of `operations` or `application` (the target's API reaches them),
   - then the rest, by severity, as the user wants.

   Page with `page` until `More findings are available` stops appearing. Use `get-source-finding` with a finding's ID for its history.
2. **Understand each finding before editing.** Open the file at `Location` and read around the line. Read the issue's `Reason` and `Remediation`. The `Sink` lines show where the choice is consumed; a change that fixes the choice but not a sink that depends on its output (a stored hash, a key length a peer expects) is a breaking change, so look at them. `Default for` names settings or environment variables whose default is the weak choice: a deployment that sets one may use another algorithm, so fix the default and tell the user about the setting. `Credential finding ids` link hardcoded credentials used with the weak algorithm: the key itself must come out of the code and be rotated, which is the user's job; fix the algorithm and say so.
3. **Apply the remediation.** Make the smallest change the remediation describes. Keep behavior compatible with data already stored or exchanged where the finding's replacement would break it, and say when a migration of stored data (re-hashing on next login, re-encrypting, dual verification) is needed instead of silently switching algorithms.
4. **Run the project's tests** for the code you touched, and any test that covers the changed algorithm. A failing test caused by the change is part of the fix.
5. **Rerun Source Intelligence**, unless the earlier run used a flag the tool cannot pass (see What you need), with `run-source-intelligence` on the same target and the same `source_paths`, `root_path`, `langs` and `exclude` as the earlier run: `target` (and `project`), `no_target: false`, and an `output` path outside the repository's tracked files. The weak cryptography report is part of an extract unless the organization has quantum readiness off, when nothing is stored. Each complete upload replaces the target's previous source report and resolves findings it no longer contains; an incomplete one resolves nothing.
6. **Confirm.** Call `list-source-findings` again, for `status: "resolved"` and for `status: "open"`, and compare with the IDs you noted in step 1. `resolved` also lists findings resolved by earlier runs, so check the IDs you fixed, not the count. A fix is confirmed only when every one of these holds:
   - each finding ID you fixed is listed as resolved, and no open finding has the same rule and location;
   - every finding you did not touch is still open under the same ID it had, and nothing you did not fix is newly resolved.

   Not confirmed, whatever else the list shows:
   - Findings you did not touch resolved and came back open under new IDs. The rerun's root or scope differed from the upload's, so the old findings were all resolved and the code was reported again as new. Rerun with the original `root_path`, `source_paths`, `langs` and `exclude`, or ask the user to rerun the original command if it used a flag the tool cannot pass.
   - A fixed finding is still open. Either the code still makes the choice (another call site, a default, a dependency), or the extraction was incomplete: an incomplete report resolves nothing, so read the run's output and diagnostics for errors before blaming the scope.

   Report each finding as `Resolved: <rule> at <file:line>` or `Still open: <rule> at <file:line>` with the reason, and say "not confirmed" when either case above applies.

## What code cannot fix

Say so plainly instead of forcing a change:

- **A library or runtime itself** (`(library)` after the algorithm on the `Algorithm` line): the fix is a version upgrade or replacement of the dependency, which the user decides. Name the library, and the project when a `Library` line gives it. A `Library` line alone does not mean this: it also appears on the app's own code, naming the library that provides the algorithm (MD5 through `hashlib`, a JWT algorithm through PyJWT). Fix those in the code like any other finding.
- **Runtime or endpoint findings** (an `Endpoint` line instead of a file), if one appears: the choice is made by a server, load balancer or TLS configuration outside this repository.
- **Findings with no clear remediation text.**
- **Dismissing a finding** (won't fix, false positive, with a reason and review date) is a human decision made in the NightVision web app. Do not try to dismiss, and do not describe a dismissed finding as resolved.

## When quantum readiness is off

If `list-source-findings` begins with a note that quantum readiness is off for the organization, stop: extraction stores no weak cryptography findings for it, so the list may be empty or stale and a rerun cannot confirm a fix. NightVision support has to turn it on for the organization. Tell the user; do not work around it.

## Limits to state honestly

- The list holds only the findings extracted from code. The target's scan-side findings (TLS handshake, JWT, JWKS, SAML) are on the web app's Quantum readiness tab but not here, and a source rerun never resolves them.
- Only what the extraction saw is reported. Code in languages or directories outside the extraction's scope is not covered, and a clean list is not a statement about the rest of the code.
- Fixed in code but not yet re-extracted is "fixed in code, not yet verified". Say that until step 6 comes back clean.

## Related skills

`source-intelligence` runs the extraction and explains its scope rules. `scan-triage` covers DAST findings and where quantum readiness findings fit. `verify-fix` does the equivalent retest for DAST findings.
