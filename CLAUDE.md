# Zeron Workbench — maintainer notes

Public repo (github.com/roykisluk/zeron-workbench). Never commit personal paths, names or
device names: the only per-person file is `screens/shell/workbench_config.luau`, and the repo
copy keeps `new_project_folder = nil`.

## Rules
- **The repo is the source; `~/.zeron/templates/workbench/` is an install.** Change files here,
  then `./install.sh` (it keeps the installed `workbench_config.luau`). Editing a kept template
  makes it a preview again: press Keep in Zeron after each install.
- **Regenerate `zeron.patch` after any change**, against the Zeron app's own files:
  six overridden files (`screens/shell/{init,keys,split,palette,add_project}.luau`,
  `screens/panel/home.luau`) as `diff -u --label a/F --label b/F $UI/F F`, plus the two new files
  (`screens/panel/branches.luau`, `screens/shell/workbench_config.luau`) against `/dev/null`.
  Check: copy Zeron's six originals into a temp dir, `patch -p1`, `cmp` every file.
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
