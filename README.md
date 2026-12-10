# KB KBOS
KB KBOS

## KBOS (web desktop)

`kbos` is a React (Vite) front-end that turns the knowledge bases into a
small operating system, served by the Spring app at `/llm/kbos/`:

- **Desktop** with a menu bar, dock, launcher (`Ctrl+Space`), notifications
  and a right-click context menu; free-floating, resizable windows.
- **Files** — knowledge bases as drives, their documents Finder-style with
  their lifecycle status; open, delete, or ask a KB.
- **Notes** — view and edit a document; saving uses the
  `PUT /api/kbs/{kb}/documents/{id}` lifecycle above.
- **Editor** — the Monaco editor from VS Code on a KB's documents,
  with extension-based syntax highlighting; saving runs the same
  lifecycle as Notes. Monaco is lazily loaded on first open.
- **Vmax** — a vi/vim clone: Monaco with the monaco-vim keybindings,
  modal editing with a mode status line and a `:` cmdline; `:w` and
  `Ctrl/Cmd+S` save through the same document lifecycle.
- **Terminal** — a chat interface: anything that is not a local command is
  streamed back from `POST /api/chat/stream`, resuming the chat by its id.
- **Agent** — the MUI X chat surface styled like a coding agent TUI: the
  answer streams under a collapsible reasoning block, the chat id is
  remembered per KB, and the KB selector picks what it answers from.
- **Messages** — a Messages browser of the stored chats:
  the picked conversation's thread (from `GET /api/chat/conversations`)
  in the MUI X chat window, the KB's session list in a sidebar; pick a
  conversation to continue it or compose a new one.
- **Calendar** — a Calendar month view of a KB's documents on the days
  they were created or modified; double-click a document to open it in
  Notes.
- **Settings** and **Guide** — session/look-and-feel and in-OS docs.

Building:

```sh
npm install
npm run build     # outputs into the Spring app's static resources
npm run dev       # dev server on :5173, proxying /llm/api to :8080
node scripts/smoke.mjs   # headless-Chrome smoke test (npm run dev first)
```
