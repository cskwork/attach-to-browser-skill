# Playwright CLI command reference

Verified against the official docs at <https://playwright.dev/agent-cli/>. This file is the full
command surface; [SKILL.md](../SKILL.md) covers the attach workflow you need most often.

## Attach flags

| Flag | Meaning |
|---|---|
| `--cdp=<channel>` | Connect by named browser channel (e.g. `chrome`, `msedge`). |
| `--cdp=<url>` | Connect via a CDP endpoint URL (e.g. `http://localhost:9222`). |
| `--endpoint=<url>` | Connect to a running Playwright server (e.g. `ws://localhost:3000`). |
| `--extension` | Connect via the Playwright browser extension. |
| `--extension=<channel>` | Extension on a specific channel (e.g. `chrome-canary`, `msedge`). |
| `-s=<name>` | Name the session (equals sign, no space). |

Channels: `chrome`, `chrome-beta`, `chrome-dev`, `chrome-canary`, `msedge`, `msedge-beta`,
`msedge-dev`, `msedge-canary`.

## Session flag

The session flag is `-s=<name>` (short form only — there is no `--session` long form). Apply it to
`attach` and to every later command, or set `PLAYWRIGHT_CLI_SESSION=<name>` once in the environment.

## Subcommands

Run these against an attached session (prefix each with `-s=<name>` unless the env var is set).

### Page interaction
`open`, `goto`, `close`, `click`, `dblclick`, `fill`, `type`, `select`, `check`, `uncheck`,
`hover`, `drag`, `upload`

### Navigation
`go-back`, `go-forward`, `reload`

### Keyboard / mouse
`press`, `keydown`, `keyup`, `mousemove`, `mousedown`, `mouseup`, `mousewheel`

### Capture / inspect
`snapshot`, `screenshot`, `pdf`, `eval`, `run-code`

### Dialogs
`dialog-accept`, `dialog-dismiss`

### Viewport
`resize`

### Tabs
`tab-list`, `tab-new`, `tab-select`, `tab-close`

### Storage
`state-save`, `state-load`, `cookie-list`, `cookie-get`, `cookie-set`, `cookie-delete`,
`cookie-clear`, `localstorage-list`, `localstorage-get`, `localstorage-set`,
`localstorage-delete`, `localstorage-clear`, `sessionstorage-list`, `sessionstorage-get`,
`sessionstorage-set`, `sessionstorage-delete`, `sessionstorage-clear`

### Network
`network`, `route`, `route-list`, `unroute`

### DevTools / recording
`console`, `tracing-start`, `tracing-stop`, `video-start`, `video-chapter`, `video-stop`, `show`

### Session management
`list`, `close-all`, `kill-all`, `delete-data`

### Top-level
`attach`, `install`, `config-print`, `open`

## Source

- Attach: <https://playwright.dev/agent-cli/commands/attach>
- Introduction: <https://playwright.dev/agent-cli/introduction>
- Sessions: <https://playwright.dev/agent-cli/sessions>
- Coding agents: <https://playwright.dev/docs/getting-started-cli>
