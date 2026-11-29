# Zeron Workbench — maintainer notes

Public repo (github.com/roykisluk/zeron-workbench). Never commit personal paths, names or
device names: the only per-person file is `screens/shell/workbench_config.luau`, and the repo
copy keeps `new_project_folder = nil`.

## Rules
- **The repo is the source; `~/.zeron/templates/workbench/` is an install.** Change files here,
  then `./install.sh` (it keeps the installed `workbench_config.luau`). Editing a kept template
  makes it a preview again: press Keep in Zeron after each install.
- **Regenerate `zeron.patch` after any change**, against the Zeron app's own files:
  eight overridden files (`screens/shell/{init,keys,split,palette,add_project}.luau`,
  `screens/panel/home.luau`, `screens/chat/{zeron_commands,completions}.luau`) as `diff -u --label a/F --label b/F $UI/F F`, plus the two new files
  (`screens/panel/branches.luau`, `screens/shell/workbench_config.luau`) against `/dev/null`.
  Check: copy Zeron's eight originals into a temp dir, `patch -p1`, `cmp` every file.
- Mark every change in Zeron's code with a `workbench:` comment.
- Check a change with Zeron's MCP (`zeron mcp`): `template_status {id: "workbench"}` must show
  no `file_errors`; `describe_elements` lists element ids the window has built
  (`#panel-home-branches`).
- Templates, not plugins: plugins can't reach splits (`@app/…`), can't fork a chat, and can't
  see a chat's parent. A template reads `sessions.now.children`.
- Releases: `export_template {id: "workbench"}` (signed with the maintainer's device key) →
  attach the `.zeron-template` file to a GitHub release.

## Lesson log
- **2026-11-29 — created** from the private `iterm-panes` template plus the Branches tree.
  Zeron facts found on the way: Fork chat (panel, K) copies a chat up to its LAST reply only
  (`sessions.fork(source, parent?, id?)`, no message argument); New side chat starts WITHOUT the
  conversation; a side chat's `child_kind` is nil when the person started it, "subagent"/"side"
  when an agent did through Zeron's tools. Zeron's interface code is MIT (Wing), so modified
  copies can be published with its notice.
- **2026-11-29 — tree rows opened in the main window** → `branches.luau` called
  `route.open_session`, which swaps the main chat. Fix: `lanes.open(sid, {kind="side_chat", …})`,
  the call the panel's own side-chat list makes (`screens/panel/init.luau` `open_side`); `lanes`
  is required lazily at click time, as the panel does. Related, not ours: typed `/rename` goes to
  the agent as plain words — Zeron renames its own command `/zeron:rename` when the agent lists
  one with that name, and only commands *picked* from the `/` list run
  (`screens/chat/zeron_commands.luau`, `invocations.luau`). Claude Code's `/rename` is TUI-only.
- **2026-11-29 — typed `/rename`, `/effort` did nothing** → Zeron renames its own command to
  `/zeron:name` when the agent lists that name, and Claude Code's `/rename`, `/model`, `/effort`
  are TUI-only, so typed they reach the agent as words. Fix: override `zeron_commands.luau` with a
  WINS set that keeps Zeron's name; `of_text` now also returns `effort <level>`, which `run` sets
  with `store.configure(id, {effort})` only if the session's catalog model lists that level (an
  unknown level could fail the next send), else opens the picker. Cosmetic leftover: the agent's
  own `/rename` row still shows in the `/` list, and picking *that* row sends words.
- **2026-11-29 — ⌘T and Ctrl+C.** Zeron keeps one tab for a chat alone (split.luau prune effect);
  ⌘T tabs are kept by key in `ui.persist("workbench_kept_tabs")`, skipped by the prune and by the
  replace-the-lone-tab effect, dropped in `close_tabs`. ⌘T reuses `split_new` (`side = "tab"`) so
  the chat exists before its first message. Browser New Tab's default moved to ⌘⇧T (browser.luau
  reads its key from `keys.key`). Ctrl+C is not `reserved`, so a focused terminal keeps it; it
  calls `store.interrupt` directly, not `store.escape` (that one obeys "Escape stops the agent").
- **2026-11-29 — open: "Your message didn't send" alert.** Not reproduced. The engine log showed no
  failed send around it (the network was flaky 11:00–11:03 UTC: edge.zeron.sh timeouts, os error
  49), so the send was refused before the engine. The generic text is shown by the main composer
  and by a lane tab (`lane_tab.luau` `failed`, which hides the reason unless the lane is unsent);
  forks opened from Branches are lanes since f40b95f, so check there first if it recurs.
- **2026-11-29 — `/rename New title`** → `of_text` takes the rest of the line (one line only) and
  returns `rename <title>`; `run` calls `@account/sessions`.rename(id, title≤200), the same call the
  sidebar's inline rename saves with. Bare `/rename` still opens the inline field.
- **2026-11-29 — tested live (System Events keystrokes + screencapture; Zeron has no AX tree).**
  Every `./install.sh` makes the template a **preview again**, and a preview refuses to send to
  agents: this is the likely cause of the "Your message didn't send" alert (failed send 2 min after
  an install). Press Keep after every install (toast, then the "Keep Workbench?" dialog).
- **`/effort high` set nothing** → `ui.state("chat_effort")` from another module is a *separate*
  state (debug toast showed mine "high", composer's still Low), and `store.configure` for
  model/effort is undone by the next send (they're DRAFTED). Fix: write `shared.picks[chat]`
  (what the picker does) and set `store.session` to a clone so the composer's follow-effect re-reads
  it. Catalog values are `claude-code/<id>`, sessions may hold either form: match by suffix.
- **Enter on `/clear` inserted the agent's chip** → with the `/` list open, Enter takes the top row,
  which was the agent's terminal-only `/clear`. Fix: override `completions.luau` to drop agent rows
  named in `zeron_commands.WINS`. (`/effort high` dodged it: the space closes the list.)
- **Ctrl+C never reached the panel terminal** → menu-key commands beat the terminal, and a command
  returning `false` does NOT pass the key on (tested: `sleep` ran to the end). Fix: Ctrl+C's `key` is
  a function returning "" while the panel is open with a terminal tab active (`view.files`,
  `panel/state` sessions[key].active). Zeron exposes no "which field has focus", so "in front" is
  the proxy. Also: Ctrl+C acts on the main chat even when typing in a side-chat tab (same cause).
- Verified working: `/effort high`, `/model haiku|sonnet`, `/rename X`, `/copy`, `/clear`, `/resume`,
  `/btw Q` (fork copies up to the last *finished* reply), `/compact` (agent's; Zeron's "Sending…"
  label lingers after it, Zeron's own), ⌘T, Ctrl+C clear/stop/terminal.
- **2026-11-29 — empty ⌘T/⌘D chats piled up** → `split_new` makes the session before its first
  message (Zeron's own new-chat page doesn't). Fix: ids it makes go in
  `ui.persist("workbench_made_empty")` (id → os.time()); an effect deletes one (`sessions.delete`)
  once it's no longer in any tab/pane nor the route, while still empty: no `turn`, status nil/idle,
  `updated <= created + 2` (both Unix seconds). Sent to → untracked. Not yet listed → kept 120 s.
  Tested: ⌘T then ⌘W deleted it; ⌘T, a message, ⌘W kept it. A delete is refused while the template
  is a preview, and the id is untracked anyway: rare leftover.
