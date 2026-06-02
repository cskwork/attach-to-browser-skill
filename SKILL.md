---
name: playwright-agent-cli-attach
description: Use when the user wants Playwright Agent CLI to attach to an existing logged-in Chrome or Edge browser session and automate current tabs.
---

# Playwright Agent CLI Attach

Use this skill when browser work must happen in the user's real logged-in browser session.

Official source:

https://playwright.dev/agent-cli/commands/attach

## Verified Command

```bash
playwright-cli attach --cdp=chrome --session korea
```

Then run commands through that session:

```bash
playwright-cli --s=korea tab-list
playwright-cli --s=korea snapshot
playwright-cli --s=korea goto https://www.wishket.com/project/
```

## Browser Setup

In Chrome:

1. Open `chrome://inspect/#remote-debugging`.
2. Turn on `Allow remote debugging for this browser instance`.
3. Keep the target logged-in browser open.

## Attach Options

Prefer channel attach:

```bash
playwright-cli attach --cdp=chrome --session korea
```

Use endpoint attach only when Chrome was started with a classic CDP port:

```bash
playwright-cli attach --cdp=http://localhost:9222 --session korea
```

Use extension attach only when the Playwright browser extension is installed and the user asks for it:

```bash
playwright-cli attach --extension --session korea
```

## Rules

1. Do not ask for passwords, 2FA codes, payment data, or identity documents.
2. The user logs in manually.
3. Use `snapshot` before clicking or filling.
4. Use `tab-list` and `tab-select` to work with existing tabs.
5. Draft proposals/messages first.
6. Never submit proposals, send messages, upload files, accept contracts, or change profiles without explicit approval for that exact target.

## Korean Freelance Flow

1. Attach to Chrome.
2. Use or open Korean sites:
   - Wishket
   - Kmong
   - Soomgo
   - OKKY
   - Freelancer Korea
   - Wanted Gigs or contract pages
3. Filter for remote, part-time, fixed-scope backend/API/data/automation work.
4. Record each lead in the repo tracker.
5. Prepare Korean proposal text.
6. Stop at submission until approved.
