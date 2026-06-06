# attaching-to-browser

A Claude Code [Agent Skill](https://code.claude.com/docs/en/skills) that teaches an AI agent to
automate the user's **real, already-logged-in** Chrome or Edge session with
[Playwright CLI](https://playwright.dev/agent-cli/) — reusing their cookies, SSO, and 2FA instead of
launching a fresh, signed-out browser.

> Landing page: <https://cskwork.github.io/attach-to-browser-skill/>

## Why

Most browser automation starts a clean browser with no session. That breaks the moment a task needs
the user to be logged in — internal tools, dashboards, accounts behind SSO/2FA. This skill uses
`playwright-cli attach` to drive a browser the user already controls, and it pairs that power with
safety rules so the agent never logs in, submits, or buys anything on its own.

## Install

**1. Prerequisite — the Playwright CLI:**

```bash
npm install -g @playwright/cli@latest
```

**2. The skill** — copy this folder into a skills directory:

```bash
# Personal (all your projects)
cp -r . ~/.claude/skills/attaching-to-browser

# or Project (this repo only)
cp -r . .claude/skills/attaching-to-browser
```

Keep `SKILL.md` at the skill root; the agent loads `reference/commands.md` on demand.

## Quick start

```bash
# 1. In Chrome/Edge: open chrome://inspect/#remote-debugging and enable
#    "Allow remote debugging for this browser instance". Stay logged in.

# 2. Attach, naming the session
playwright-cli attach --cdp=chrome -s=work

# 3. Operate the attached session (snapshot before you act)
playwright-cli -s=work tab-list
playwright-cli -s=work snapshot
playwright-cli -s=work goto https://example.com
```

> Note: the session flag is `-s=<name>` (equals sign, no space). There is no `--session` long form.

## Attach methods

| Method | Command | When to use |
|---|---|---|
| Channel | `playwright-cli attach --cdp=chrome -s=<name>` | Default. Normally-launched Chrome/Edge with remote debugging on. |
| CDP endpoint | `playwright-cli attach --cdp=http://localhost:9222 -s=<name>` | Browser started with `--remote-debugging-port=9222`. |
| Server endpoint | `playwright-cli attach --endpoint=ws://localhost:3000 -s=<name>` | Connect to a running Playwright server. |
| Extension | `playwright-cli attach --extension -s=<name>` | Playwright extension installed. Best for SSO/2FA. |

On **Chrome 136+**, the default profile is gated. The most reliable route is a dedicated debug
profile launched by the bundled cross-platform helper, which auto-selects a free remote-debugging
port (reuse / free-port fallback / pinned port) and prints the endpoint to attach to:
`scripts/launch-debug-chrome.sh` (macOS/Linux) or `scripts/launch-debug-chrome.ps1` (Windows).
See SKILL.md step 4.

## Safety model

The skill instructs the agent to:

- Never ask for passwords, 2FA codes, payment details, or identity documents — the user logs in.
- `snapshot` before every `click` or `fill`.
- Draft outbound actions and show them first.
- Never submit, send, upload, purchase, accept, or change account settings without explicit
  approval for that exact target.

## Files

| Path | Purpose |
|---|---|
| `SKILL.md` | The skill: attach workflow, session flag, safe operation, rules. |
| `reference/commands.md` | Full Playwright CLI command catalog (loaded on demand). |
| `scripts/launch-debug-chrome.sh` | macOS/Linux launcher: auto-selects a free debug port, then attaches. |
| `scripts/launch-debug-chrome.ps1` | Windows (PowerShell) launcher: same port logic via `Start-Process`. |
| `docs/index.html` | Landing page (served via GitHub Pages). |

## Source of truth

All commands are verified against the official docs:

- <https://playwright.dev/agent-cli/commands/attach>
- <https://playwright.dev/agent-cli/introduction>
- <https://playwright.dev/agent-cli/sessions>

## License

[MIT](LICENSE)
