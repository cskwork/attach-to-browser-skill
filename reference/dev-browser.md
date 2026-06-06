# dev-browser reference

Verified against `dev-browser@0.2.8` (`dev-browser --help` + package source) and the project
README at <https://github.com/SawyerHood/dev-browser>. [SKILL.md](../SKILL.md) covers the attach
workflow you need most often; this file is the full command + script-API surface.

dev-browser is the **primary** connection path for the user's logged-in session because it
auto-discovers that session's CDP endpoint (see "How --connect discovers Chrome"). It is NOT
interchangeable with playwright-cli at runtime — each tool runs its own daemon and opens its own CDP
connection.

## Install

```bash
npm install -g dev-browser
dev-browser install   # one-time: downloads Playwright + Chromium
```

The binary is `dev-browser`. On Windows, npm installs download the native
`dev-browser-windows-x64.exe` during `postinstall`, and the npm shim invokes it directly.

## Invocation modes

A script is read from stdin (heredoc) or a file. The `browser` global is pre-connected.

| Command | What it does |
|---|---|
| `dev-browser --connect <<'EOF' … EOF` | Auto-discover and attach to a running Chrome, then run the script. **Primary attach mode.** |
| `dev-browser --connect http://localhost:9222 <<'EOF' … EOF` | Attach to an explicit CDP HTTP endpoint (resolved via `/json/version`, falling back to `DevToolsActivePort` on 404). |
| `dev-browser --headless <<'EOF' … EOF` | Launch a fresh headless Chromium (no user session) and run the script. |
| `dev-browser run script.js` | Run a script file. |
| `dev-browser --browser <name> < script.js` | Use a named browser instance (persistent across runs). |

PowerShell (Windows) pipes the script instead of a heredoc:

```powershell
@"
const tabs = await browser.listPages();
console.log(JSON.stringify(tabs, null, 2));
"@ | dev-browser --connect
```

To attach on Windows, first launch Chrome with a port, then `--connect`:

```powershell
chrome.exe --remote-debugging-port=9222
dev-browser --connect
```

## How --connect discovers Chrome

`--connect` with no URL runs auto-discovery in this order:

1. **`DevToolsActivePort` files** for the default profile of each known browser. It reads line 1
   (port) and line 2 (`/devtools/browser/<GUID>`) and builds `ws://127.0.0.1:<port><path>`.
   Candidates per OS:
   - macOS: `~/Library/Application Support/{Google/Chrome, Google/Chrome Canary, Chromium, BraveSoftware/Brave-Browser}/DevToolsActivePort`
   - Linux: `~/.config/{google-chrome, chromium, google-chrome-beta, google-chrome-unstable, BraveSoftware/Brave-Browser}/DevToolsActivePort`
   - Windows: `%LOCALAPPDATA%\{Google\Chrome, Google\Chrome Beta, Google\Chrome SxS, Chromium, BraveSoftware\Brave-Browser}\User Data\DevToolsActivePort`
2. **Port scan** of `9222–9229`, probing `http://127.0.0.1:<port>/json/version` for a
   `webSocketDebuggerUrl` (falling back to that port's `DevToolsActivePort` on a 404).

If both fail it errors with: enable remote debugging at `chrome://inspect/#remote-debugging`, or
launch Chrome with `--remote-debugging-port=9222`. This auto-discovery is why dev-browser attaches to
the logged-in DEFAULT profile reliably — it never assumes port 9222 and never connects to the bare
GUID-less path that modern Chrome rejects.

It still needs the browser to expose remote debugging (the `chrome://inspect` toggle or the launch
flag), and on Chrome 136+ default profiles the origin gate may require a `--remote-allow-origins=*`
relaunch — see the playwright-cli "Troubleshooting" section in [SKILL.md](../SKILL.md).

## Script runtime (sandbox)

Scripts run in a **QuickJS WASM sandbox — NOT Node.js**. Top-level `await` works. These are NOT
available: `require` / `import`, `process`, `fs` / `path` / `os`, `fetch` / `WebSocket`,
`__dirname` / `__filename`. Memory and CPU are capped; infinite loops are interrupted.

Available globals:

| Global | Purpose |
|---|---|
| `browser` | Pre-connected browser handle (see API below). |
| `console.log/warn/error/info` | Routed to CLI stdout/stderr. |
| `setTimeout` / `clearTimeout` | Basic timers. |
| `await saveScreenshot(buf, name)` | Save a screenshot buffer; returns the path. |
| `await writeFile(name, data)` | Write a file; returns the path. |
| `await readFile(name)` | Read a file; returns the content. |

File I/O is restricted to `~/.dev-browser/tmp/`.

## browser API

| Call | Returns / effect |
|---|---|
| `browser.getPage(nameOrId)` | Get a page by name (creates it if new) or attach to an existing tab by its `targetId` from `listPages()`. |
| `browser.newPage()` | Create an anonymous page; cleaned up when the script exits. |
| `browser.listPages()` | List all tabs: `[{ id, url, title, name }]` (named pages + existing browser tabs). |
| `browser.closePage(name)` | Close and remove a named page. |

**Named pages persist across script runs** (the daemon keeps them) — navigate in one script, act in
the next. Anonymous pages do not.

## Page API

Pages are full [Playwright Page objects](https://playwright.dev/docs/api/class-page): `goto`,
`click`, `fill`, `locator`, `evaluate`, `screenshot`, etc. dev-browser adds three AI-oriented
toolsets:

- `page.snapshotForAI({ track?, depth?, timeout? })` → `{ full, incremental? }`. Accessibility-tree
  snapshot for choosing targets. Use this as the "look before you act" step.
- `page.domCua.*` — DOM-id tier. `getVisibleDom()` returns visible interactive elements as
  pseudo-HTML lines tagged `node_id=N`; `click(nodeId)`, `doubleClick(nodeId)`, `scroll(nodeId)` act
  by node id; `type(text)` / `keypress(key)` act on the focused element.
- `page.cua.*` — pixel/vision tier. `screenshot()` saves a JPEG whose pixels map 1:1 to CSS
  coordinates at the device pixel ratio and returns `{ path, width, height }`; `click`, `doubleClick`,
  `drag`, `move`, `scroll`, `keypress`, `type` act at those coordinates.

## Pre-approving the command in Claude Code

Scripts are sandboxed (no host fs/network), so it is safe to skip the per-run permission prompt.
Add to `.claude/settings.json` (project) or `~/.claude/settings.json` (global):

```json
{ "permissions": { "allow": ["Bash(dev-browser *)", "Bash(npx dev-browser *)"] } }
```

## Source

- Repo + README: <https://github.com/SawyerHood/dev-browser>
- npm package: <https://www.npmjs.com/package/dev-browser>
- Playwright Page API: <https://playwright.dev/docs/api/class-page>
