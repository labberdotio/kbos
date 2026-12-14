# KB KBOS
KB KBOS

## KBOS (web desktop)

`kbos` is a React (Vite) front-end that turns the knowledge bases into a
small operating system, served by the Spring app at `/llm/kbos/`:

- **Desktop** with a menu bar, dock (bottom, left or right — the
  desktop icons keep the opposite edge), launcher (`Ctrl+Space`),
  notifications and a right-click context menu; free-floating,
  resizable windows; a
  folder per recent chat that cited documents, opening a Files view of
  exactly the cited documents; and a folder per registered tag
  (`GET /api/kbs/tags`), opening a Files view filtered to the
  documents carrying that tag.
- **Files** — knowledge bases as drives, their documents Finder-style with
  their lifecycle status; open, delete, or ask a KB, or open a document
  into the Editor or Vmax app (one window per document); the sidebar lists the
  tags found in the current document set and filters by them, and the
  document's context menu lists every tag in the KB with check marks,
  toggling a document's tags through the tags endpoint above.
- **Notes** — view and edit a document; saving uses the
  `PUT /api/kbs/{kb}/documents/{id}` lifecycle above. Opened with no
  document it composes one: the title bar turns into an editable
  field naming the new document, a KB picker chooses where it lands,
  and Save creates it through `POST /api/kbs/{kb}/documents`.
  Markdown is auto-detected and offered as a rendered preview (drafts
  open rendered); the toolbar toggle forces either view, and the
  renderer escapes its input so imported text can never inject HTML.
- **Editor** — the Monaco editor from VS Code, bound to one document
  per window (Files opens documents into it); saving runs the same
  lifecycle as Notes. Opened with no document it composes a new one
  like Notes does. Monaco is lazily loaded on first open.
- **Vmax** — a vi/vim clone: Monaco with the monaco-vim keybindings,
  modal editing with a mode status line and a `:` cmdline; `:w` and
  `Ctrl/Cmd+S` save through the same document lifecycle. One document
  per window like the Editor; opened empty it composes a new one.
- All three editors share one chrome: the document's title sits in
  the window title bar, next to the KB it lives in (a picker while
  composing), its lifecycle status pill and the Save button. Closing
  a window with unsaved changes asks first.
- **Terminal** — a chat interface: anything that is not a local command is
  streamed back from `POST /api/chat/stream`, resuming the chat by its id.
- **Agent** — the MUI X chat surface styled like a coding agent TUI: the
  answer streams under a collapsible reasoning block, the chat id is
  remembered per KB, and the KB selector picks what it answers from.
- **Messages** — a Messages browser of the stored chats:
  the picked conversation's thread (from `GET /api/chat/conversations`)
  in the MUI X chat window, the KB's session list in a sidebar; pick a
  conversation to continue it or compose a new one. Each conversation
  row carries the derive actions: summarize it or turn it into working
  notes (`POST /api/chat/conversations/{id}/derive`), opening the
  derived text in Notes as an editable draft that, when saved, becomes
  a derived document of the KB — full lifecycle, `derived` tag, and
  the source chat named in its description.
- **Calendar** — a Calendar month view of a KB's documents on the days
  they were created or modified; double-click a document to open it in
  Notes.
- **KB Manager** — the knowledge bases' store health (`GET
  /api/kbmgr/status`): one row per KB with its schema, the document,
  vector, link and orphaned-chunk counts and a verdict badge (OK /
  needs repair / missing tables); a row expands to its binding,
  verdict breakdown and the fix for whatever is wrong. The actions
  create a new KB in its own **New KB** window (a launch-only app the
  manager opens; its schema and lifecycle tables are built through
  `POST /api/kbmgr` and registered in the live config file), upgrade
  a store that has fallen behind the current schema, and repair
  broken document/chunk state without re-embedding.
- **Import** — populate a knowledge base: drop files, whole folders
  or `.zip` archives onto the window (archives are unpacked in the
  browser, folders become path-derived tags), and each file runs
  `POST /import/{kb}` — the full document lifecycle, deduplicated by
  content hash, so re-importing an unchanged file is skipped and a
  changed one is reconciled. The queue shows the verdict per file;
  the KB Manager's rows carry the same entry point with the KB
  preselected.
- **Settings** and **Guide** — session/look-and-feel and in-OS docs.
  Settings carries a light/dark theme switch and a dock-side
  switch (bottom, left or right; persisted per browser, applied
  live — including inside the Monaco editors and the MUI
  chat/table surfaces); the light palette is modelled on the macOS
  Calendar look: white surfaces, near-black text, soft pastel chips.

Building:

```sh
npm install
npm run build     # outputs into the Spring app's static resources
npm run dev       # dev server on :5173, proxying /llm/api to :8080
node scripts/smoke.mjs   # headless-Chrome smoke test (npm run dev first)
```

## Containers

Two podman images, both tagged `kbos`:

- **`Dockerfile.app`** — the dev image: the Vite dev server on :5173.
  Point its API proxy at the backend with `KBOS_PROXY_TARGET`
  (defaults to `http://localhost:8080`; from a container the backend on
  the host is `http://host.containers.internal:8080`):

  ```sh
  podman build -t kbos-dev -f Dockerfile.app .
  podman run --rm -p 5173:5173 kbos-dev
  ```

- **`Dockerfile.app.production`** — the standalone app image: the
  Vite build served by nginx under `/llm/kbos/`, with the `/llm` API
  paths proxied to the Spring backend via `KBOS_BACKEND`
  (defaults to `http://host.containers.internal:8080`):

  ```sh
  podman build -t kbos -f Dockerfile.app.production .
  podman run --rm -p 8081:80 -e KBOS_BACKEND=http://host.containers.internal:8080 kbos
  ```

`build.sh` builds the production image as `kbos` tagged with the
branch and commit, plus `latest`, and pushes both to
`LOCAL_REGISTRY` (default `buildregistry.localdomain`).

## Chat history

Every chat is a first-class entity like a document: a new chat gets a UUID,
the first SSE event (`event: chat-id`) reports it to the client, and sending
that UUID back as `"chatId"` resumes the chat. The whole exchange — user
prompt and assistant answer with its reasoning — is stored per message in
the `chat_message` table on the chat KB's datasource (`JdbcChatMemoryRepository`),
so the history survives restarts and the memory advisor rebuilds the prompt
context of a resumed chat from the database (windowed to the most recent
messages).

## Citations

Every answer knows where it came from. A `RecordingVectorStore` wraps the
retrieval of each request and records every chunk the search matches —
its document, its position in that document, its score, and an excerpt —
as a citation of the answer. The citations are emitted to the client as a
`sources` SSE event (a JSON array) before the stream ends and stored
alongside the exchange in the `chat_message_source` table, linked to the
stored assistant message; a restored conversation reads them back through
`GET /api/chat/conversations/{id}/sources`.

The KBOS chat apps carry the citations in the answer's message itself —
as `source-document` message parts — drawn as chips under the answer's
text: one per document, opening it in Notes, with a *show all* action
opening a Files window listing exactly the cited documents — and the
desktop grows a folder per recent conversation that cited documents
(`GET /api/chat/matches`), labelled with the conversation's first
question and opening that filtered Files view.
