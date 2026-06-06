# attaching-to-browser

A Claude Code [Agent Skill](https://code.claude.com/docs/en/skills) that teaches an AI agent to
automate the user's **real, already-logged-in** Chrome or Edge session — reusing their cookies, SSO,
and 2FA instead of launching a fresh, signed-out browser.

The primary tool is [dev-browser](https://github.com/SawyerHood/dev-browser)
(`dev-browser --connect`), which auto-discovers the logged-in profile's debug endpoint for a stable
attach. [Playwright CLI](https://playwright.dev/agent-cli/) (`playwright-cli attach`) is the fallback
for a stateful, subcommand-driven session.

> Landing page: <https://cskwork.github.io/attach-to-browser-skill/>

## Why

Most browser automation starts a clean browser with no session. That breaks the moment a task needs
the user to be logged in — internal tools, dashboards, accounts behind SSO/2FA. This skill attaches
to a browser the user already controls, and pairs that power with safety rules so the agent never
logs in, submits, or buys anything on its own.

Attaching to the logged-in DEFAULT profile is fragile by hand: you must read its `DevToolsActivePort`
(a random high port + a `/devtools/browser/<GUID>` path) and connect to that exact URL. `dev-browser`
does this automatically, which is why it is the more stable connection — and why it leads here.

## Install

**1. Primary — dev-browser:**

```bash
npm install -g dev-browser
dev-browser install   # one-time: downloads Playwright + Chromium
```

**2. Fallback — the Playwright CLI** (only if you want the subcommand-driven session):

```bash
npm install -g @playwright/cli@latest
```

**3. The skill** — copy this folder into a skills directory:

```bash
# Personal (all your projects)
cp -r . ~/.claude/skills/attaching-to-browser

# or Project (this repo only)
cp -r . .claude/skills/attaching-to-browser
```

Keep `SKILL.md` at the skill root; the agent loads `reference/dev-browser.md` and
`reference/commands.md` on demand.

## Quick start (dev-browser)

```bash
# 1. In Chrome/Edge: open chrome://inspect/#remote-debugging and enable
#    "Allow remote debugging for this browser instance". Stay logged in.

# 2. Connect and list tabs — verify you hit the logged-in profile
dev-browser --connect <<'EOF'
const tabs = await browser.listPages();
console.log(JSON.stringify(tabs, null, 2));
EOF

# 3. Operate a page — snapshot before you act
dev-browser --connect <<'EOF'
const page = await browser.getPage("work");
await page.goto("https://example.com", { waitUntil: "domcontentloaded" });
console.log((await page.snapshotForAI()).full);
EOF
```

`--connect` auto-discovers the running Chrome (default profile's `DevToolsActivePort`, then ports
9222–9229). Scripts run in a sandboxed QuickJS runtime — full surface in
[reference/dev-browser.md](reference/dev-browser.md).

## Fallback quick start (playwright-cli)

```bash
playwright-cli attach --cdp=chrome -s=work   # name the session
playwright-cli -s=work tab-list
playwright-cli -s=work snapshot
playwright-cli -s=work goto https://example.com
```

> The session flag is `-s=<name>` (equals sign, no space). There is no `--session` long form.

## Attach methods

| Tool | Command | When to use |
|---|---|---|
| **dev-browser** | `dev-browser --connect <<'EOF' … EOF` | Primary. Auto-discovers the logged-in default profile; most stable. |
| playwright-cli — Channel | `attach --cdp=chrome -s=<name>` | Normally-launched Chrome/Edge with remote debugging on (older Chrome). |
| playwright-cli — CDP endpoint | `attach --cdp=http://localhost:9222 -s=<name>` | Browser started with `--remote-debugging-port=9222`. |
| playwright-cli — Server endpoint | `attach --endpoint=ws://localhost:3000 -s=<name>` | Connect to a running Playwright server. |
| playwright-cli — Extension | `attach --extension -s=<name>` | Playwright extension installed. Good for SSO/2FA. |

On **Chrome 136+**, the default profile is gated for playwright-cli channel attach. dev-browser's
auto-discovery sidesteps the most failure-prone step; if you stay on playwright-cli, the most
reliable route is a dedicated debug profile launched by the bundled cross-platform helper, which
auto-selects a free remote-debugging port and prints the endpoint to attach to:
`scripts/launch-debug-chrome.sh` (macOS/Linux) or `scripts/launch-debug-chrome.ps1` (Windows).
See SKILL.md "Troubleshooting".

## Safety model

The skill instructs the agent to (for both tools):

- Never ask for passwords, 2FA codes, payment details, or identity documents — the user logs in.
- Capture the page (`snapshotForAI` / `domCua.getVisibleDom` or `snapshot`) before every `click` or `fill`.
- Draft outbound actions and show them first.
- Never submit, send, upload, purchase, accept, or change account settings without explicit
  approval for that exact target.

## Files

| Path | Purpose |
|---|---|
| `SKILL.md` | The skill: dev-browser primary path, playwright-cli fallback, safe operation, rules. |
| `reference/dev-browser.md` | dev-browser command + script API surface (loaded on demand). |
| `reference/commands.md` | Full Playwright CLI command catalog (loaded on demand). |
| `scripts/launch-debug-chrome.sh` | macOS/Linux launcher: auto-selects a free debug port, then attaches (playwright-cli path). |
| `scripts/launch-debug-chrome.ps1` | Windows (PowerShell) launcher: same port logic via `Start-Process`. |
| `docs/index.html` | Landing page (served via GitHub Pages). |

## Source of truth

- dev-browser: <https://github.com/SawyerHood/dev-browser>
- Playwright CLI attach: <https://playwright.dev/agent-cli/commands/attach>
- Playwright CLI introduction: <https://playwright.dev/agent-cli/introduction>
- Playwright CLI sessions: <https://playwright.dev/agent-cli/sessions>

## License

[MIT](LICENSE)
