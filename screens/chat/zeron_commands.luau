-- Zeron's own `/` commands, beside the agent's (crates/ui/src/composer.rs
-- `WorkspaceCommand`, run by shell.rs): each does something in the window
-- rather than going to the agent. Taken from the list, a command runs at
-- once and its token goes, the rest of the draft staying (nothing is sent);
-- a draft that is only the command (`/model`) runs it as it's sent. Where
-- the agent has a command of the same name, the agent's keeps it and
-- Zeron's is `/zeron:name`. Those for a chat (files, terminal, rename,
-- stop) are offered only in one.
--
-- (`/diff` is left out until the panel has a changes tab.)

local locale = require("@ds/locale")

local M = {}

export type Command = { name: string, detail: string, chat: boolean }

M.CATALOG = {
	{ name = "model", detail = "Zeron: choose agent, model, and reasoning", chat = false },
	{ name = "new", detail = "Zeron: start a new conversation", chat = false },
	{ name = "resume", detail = "Zeron: search and open conversations", chat = false },
	{ name = "settings", detail = "Zeron: open settings", chat = false },
	{ name = "files", detail = "Zeron: open project files", chat = true },
	{ name = "terminal", detail = "Zeron: open a terminal", chat = true },
	{ name = "rename", detail = "Zeron: rename this conversation (/rename New title)", chat = true },
	{ name = "stop", detail = "Zeron: stop the active run", chat = true },
	-- workbench: `/effort` alone opens the picker; `/effort high` sets it.
	{ name = "effort", detail = "Zeron: set reasoning effort (/effort high)", chat = true },
} :: { Command }

-- workbench: these keep their own name even when the agent lists one too.
-- Claude Code's /rename, /model, /effort... only work in its terminal UI;
-- sent as words they do nothing, so Zeron's does the job instead.
local WINS: { [string]: boolean } = { rename = true, model = true, stop = true, new = true, resume = true, effort = true }

-- The rows the `/` list ends with: Zeron's commands, named clear of the
-- agent's (`taken`: the names it uses), in a chat or not. (Each `detail`
-- in the locale shown, chat.zeron_commands.<name>; the catalog keeps the
-- English.)
function M.rows(taken: { [string]: boolean }, in_chat: boolean): { any }
	local out = {}
	for _, c in M.CATALOG do
		if c.chat and not in_chat then
			continue
		end
		local name = c.name
		while taken[name] and not WINS[c.name] do -- workbench: WINS keep their name
			name = `zeron:{name}`
		end
		table.insert(out, {
			value = name,
			label = `/{name}`,
			detail = if c.name == "effort" or c.name == "rename" then c.detail else locale.s(`chat.zeron_commands.{c.name}`), -- workbench: no locale key
			icon = "command",
			-- (Taken, its token goes: ds/mention_tokens.)
			consume = true,
			zeron = c.name,
		})
	end
	return out
end

-- The command a whole draft is, if any: its own token, nothing before it
-- (a draft indented is words, as Zeron's reads it), only space after.
function M.of_text(text: string, rows: { any }): string?
	-- workbench: `/effort high` and `/rename A title` carry their words:
	-- "effort high", "rename A title" go to run.
	local token, arg = string.match(text, "^/([%w%./_:%-]+)%s*(.-)%s*$")
	if not token then
		return nil
	end
	for _, r in rows do
		if r.zeron and r.value == token then
			if r.zeron == "effort" and string.match(arg, "^%w+$") then
				return `effort {string.lower(arg)}`
			end
			if r.zeron == "rename" and arg ~= "" and not string.find(arg, "\n") then
				return `rename {arg}`
			end
			return if arg == "" then r.zeron else nil
		end
	end
	return nil
end

-- workbench: a session's effort set to `level` if its model offers it.
-- True if it did; false sends the caller to the picker.
local function set_effort(session: string, level: string): boolean
	local store: any = (require :: any)("@app/screens/chat/store")
	local s = store.session:peek()
	if not s or s.id ~= session or not s.model then
		return false
	end
	for _, m in store.catalog:peek().models do
		if m.value == s.model then
			for _, e in m.efforts or {} do
				if e.value == level then
					store.configure(session, { effort = level })
					return true
				end
			end
		end
	end
	return false
end

-- Runs Zeron's command `name` for the chat `session` (if one is open).
-- (Its modules looked up as it runs: the shell's and the panel's require
-- the chat page's.)
function M.run(name: string, session: string?)
	local req: any = require
	-- workbench: "effort <level>" from of_text.
	local level = string.match(name, "^effort (%w+)$")
	-- workbench: "rename <title>" renames at once, as Claude Code's terminal does.
	local title = string.match(name, "^rename (.+)$")
	if title and session then
		req("@account/sessions").rename(session, string.sub(title, 1, 200))
		return
	end
	if level and session and set_effort(session, level) then
		return
	end
	if name == "model" or name == "effort" or level then
		req("@app/screens/chat/shared").open_model_picker()
	elseif name == "new" then
		req("@app/screens/shell/route").new_chat()
	elseif name == "resume" then
		req("@app/screens/shell/view").palette:set(true)
	elseif name == "settings" then
		req("@app/screens/shell/route").settings()
	elseif name == "files" then
		req("@app/screens/panel").show_files()
	elseif name == "terminal" then
		req("@app/screens/panel").show_terminal()
	elseif name == "rename" and session then
		req("@app/screens/shell/sidebar").rename(session)
	elseif name == "stop" and session then
		req("@app/screens/chat/store").interrupt(session)
	end
end

return M
