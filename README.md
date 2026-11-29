# Zeron Workbench

A Zeron template that adds iTerm-style panes and a tree of your forks. Everything else is Zeron's own interface, so it stays current as Zeron updates.

Made for Zeron 0.3.21.

## What it adds

- **Split with a new chat:** ⌘D opens a new, empty chat to the right of the focused one; ⌘⇧D opens it below. It uses the same project, device and folder. Dictation's ⌘D shortcut is cleared for this; the mic button still works.
- **Maximize a pane:** ⌘⇧↩ makes the focused pane fill the window and back. ⌘W while maximized closes just that pane.
- **Finished chats open beside you:** when a chat finishes a turn, it opens as a pane next to the one you're in, without taking focus.
- **Devices in ⌘K:** *New chat in…* shows each project's device, and you can search by it. Useful when the same project lives on a laptop and a devbox.
- **Branches tree:** the side panel's home shows the conversation and every fork you made from it (Fork chat, **K**), nested, with the chat you're in marked. Click a branch to open it and write the next message there. Forks made by agents are left out.
- **Tabs like iTerm:** ⌘T opens a new chat (same project, device and folder) in a tab of its own. Tabs made this way, and the one you pressed ⌘T in, stay open until you close them; Zeron otherwise keeps only one tab for a chat alone. The browser's New Tab moves to ⌘⇧T.
- **Empty chats clean themselves up:** a chat ⌘T or ⌘D made and you left without sending anything is deleted when its tab or pane closes or you go elsewhere. Once you send a message it is a normal chat.
- **Ctrl+C like Claude Code's terminal:** clears the draft; with an empty draft it stops the focused chat's run. While a terminal tab is in front in the panel, Ctrl+C goes to the terminal instead.
- **Claude Code's slash commands, typed as in the terminal:**

  | Type | Does |
  |---|---|
  | `/effort high` (any level the model offers, `ultracode` too) | sets this chat's reasoning; the next message carries it. On a new chat's page, opens the picker |
  | `/model fable` / `opus` / `sonnet` / `haiku` | switches to the newest model of that name |
  | `/rename New title` | renames the chat (`/rename` alone edits it in the sidebar) |
  | `/clear`, `/new` | a new chat |
  | `/copy` | copies the last reply |
  | `/resume` | session search |
  | `/fork` | forks the chat into a side tab |
  | `/btw question` | forks the chat and asks there, leaving this chat's history alone |
  | `/stop` | stops the run |

  The agent's own versions of these are hidden from the `/` list (they only work in Claude Code's terminal UI). Other agent commands and your skills (`/compact`, …) go to the agent as before; terminal-only ones such as `/config` or `/doctor` can't work here.
- **Optional New-project folder:** set `new_project_folder` in `screens/shell/workbench_config.luau` and ⌘⇧N → *a device* opens that folder directly.

Zeron forks from a chat's latest reply; forking from an older reply isn't something Zeron offers.

## Install

**From a release (signed):** in Zeron, open Settings → Templates → Install, paste this repository's latest release link, allow it, then press **Keep** on the preview bar.

**From source:**

```sh
git clone https://github.com/roykisluk/zeron-workbench
cd zeron-workbench && ./install.sh
```

Then pick **Workbench** in Settings → Templates and press **Keep**. `install.sh` keeps your `workbench_config.luau` when you update.

To go back to Zeron's own interface at any time: View → Use Zeron v3.

## After a Zeron update

If Zeron's Templates page (or the `template_status` tool) says the template is out of date, Zeron changed one of the files it overrides. Rebuild them from Zeron's new copies:

```sh
cd ~/.zeron/templates/workbench
UI=/Applications/Zeron.app/Contents/Resources/ui
for f in shell/init shell/keys shell/split shell/palette shell/add_project panel/home chat/zeron_commands chat/completions; do cp "$UI/screens/$f.luau" "screens/$f.luau"; done
rm screens/panel/branches.luau
cp screens/shell/workbench_config.luau /tmp/workbench_config.luau && rm screens/shell/workbench_config.luau
patch -p1 < .workbench.patch && cp /tmp/workbench_config.luau screens/shell/
```

A hunk that no longer applies means Zeron changed that spot; fix it by hand or open an issue.

## Files

| File | What |
|---|---|
| `screens/shell/{init,keys,split,palette,add_project}.luau` | Zeron's own files with the pane, key and palette changes (marked `workbench:`) |
| `screens/chat/zeron_commands.luau` | Zeron's `/` commands: its own win typed, plus Claude Code's terminal ones |
| `screens/chat/completions.luau` | The `/` list without the agent's rows Zeron's commands replace |
| `screens/panel/home.luau` | Zeron's panel home plus two lines that place the Branches tree |
| `screens/panel/branches.luau` | The Branches tree |
| `screens/shell/workbench_config.luau` | Your settings |
| `zeron.patch` | Every change above as one patch against Zeron 0.3.21 |

## License

MIT. Most files are modified copies of Zeron's interface code, which is MIT-licensed by Wing; both notices are in [LICENSE](LICENSE).
