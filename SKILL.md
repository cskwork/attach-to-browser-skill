---
name: attaching-to-browser
description: Use when automating a user's existing, already-logged-in Chrome or Edge session with Playwright CLI (`playwright-cli attach`) instead of launching a fresh browser. Covers attaching by channel, CDP endpoint, server endpoint, or browser extension; driving existing tabs; and operating the attached session safely. Use when the user wants to reuse real cookies, SSO, or 2FA sessions, mentions `playwright-cli`, CDP attach, `chrome://inspect` remote debugging, or "attach to my open/logged-in browser".
---

# Attaching to a Browser

Use this skill when browser automation must run inside the user's real, already-logged-in
browser session — reusing their cookies, SSO, and 2FA — rather than a fresh automated browser.

The tool is **Playwright CLI** (`playwright-cli`), a token-efficient CLI for coding agents.
Its `attach` command connects to a browser the user already controls.

## Install

```bash
npm install -g @playwright/cli@latest
```

The binary is `playwright-cli` (invoke it directly, not via `npx`).

## Choose an attach method

| Method | Command | When to use |
|---|---|---|
| Channel | `playwright-cli attach --cdp=chrome -s=<name>` | Default. The user's normally-launched Chrome/Edge with remote debugging enabled. |
| CDP endpoint | `playwright-cli attach --cdp=http://localhost:9222 -s=<name>` | Browser started with `--remote-debugging-port=9222`. |
| Server endpoint | `playwright-cli attach --endpoint=ws://localhost:3000 -s=<name>` | Connect to a running Playwright server. |
| Extension | `playwright-cli attach --extension -s=<name>` | Playwright browser extension installed. Best for SSO/2FA; reuses the live profile. |

Channel values for `--cdp=<channel>` / `--extension=<channel>`: `chrome`, `chrome-beta`,
`chrome-dev`, `chrome-canary`, `msedge`, `msedge-beta`, `msedge-dev`, `msedge-canary`.

Prefer **channel attach** unless the user's setup requires another method.

## Browser setup (channel / CDP method)

In the target Chrome or Edge:

1. Open `chrome://inspect/#remote-debugging`.
2. Enable **Allow remote debugging for this browser instance**.
3. Keep the logged-in browser open.

The **extension** method needs the Playwright browser extension installed from the Chrome Web
Store instead — no `chrome://inspect` step.

## Session flag

Name the session once at attach, then reuse that name on every later command.

- Use `-s=<name>` (equals sign, **no space**). The long form `--session` does not exist.
- Or set `PLAYWRIGHT_CLI_SESSION=<name>` once to skip repeating the flag.

```bash
playwright-cli attach --cdp=chrome -s=work
playwright-cli -s=work tab-list
playwright-cli -s=work snapshot
playwright-cli -s=work goto https://example.com
```

## Operating an attached session

1. `tab-list`, then `tab-select` to land on the correct existing tab.
2. `snapshot` **before** any `click` / `fill` / `type` — never act on an unseen page.
3. Drive the page: `click`, `fill`, `type`, `goto`, etc.
4. Manage sessions when done: `list`, `close-all`, `kill-all`, `delete-data`.

Full command catalog: [reference/commands.md](reference/commands.md).

## Safety rules

These hold for every attached session, on any site.

1. Never ask for passwords, 2FA codes, payment details, or identity documents. The user logs in manually.
2. Run `snapshot` before every `click` or `fill`.
3. Use `tab-list` / `tab-select` to work with existing tabs; do not blindly open new ones.
4. Draft any outbound action (message, form submission, post) and show it first.
5. Never submit, send, upload, purchase, accept, or change account/profile settings without explicit approval for that exact target.
6. Prefer the least-privileged attach method, and close or `delete-data` the session when finished.
