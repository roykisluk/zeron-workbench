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
	{ name = "effort", detail = "Zeron: set reasoning effort (/effort high)", chat = false },
	-- workbench: Claude Code's terminal commands, done the Zeron way.
	{ name = "clear", detail = "Zeron: start a new conversation (as Claude Code's /clear)", chat = false },
	{ name = "copy", detail = "Zeron: copy the last reply", chat = true },
	{ name = "fork", detail = "Zeron: fork this chat into a side tab", chat = true },
	{ name = "btw", detail = "Zeron: ask a side question in a fork (/btw question)", chat = true },
} :: { Command }

-- workbench: these keep their own name even when the agent lists one too.
-- Claude Code's /rename, /model, /effort... only work in its terminal UI;
-- sent as words they do nothing, so Zeron's does the job instead.
local WINS: { [string]: boolean } = {
	rename = true, model = true, stop = true, new = true, resume = true, effort = true,
	clear = true, copy = true, fork = true, btw = true,
}
M.WINS = WINS -- workbench: read by screens/chat/completions
-- workbench: the commands this template added (no locale key: English).
local OWN: { [string]: boolean } = { effort = true, rename = true, clear = true, copy = true, fork = true, btw = true }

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
			detail = if OWN[c.name] then c.detail else locale.s(`chat.zeron_commands.{c.name}`), -- workbench: no locale key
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
			if r.zeron == "model" and string.match(arg, "^[%w%.%-]+$") then
				return `model {arg}`
			end
			if r.zeron == "btw" and arg ~= "" then
				return `btw {arg}`
			end
			if r.zeron == "rename" and arg ~= "" and not string.find(arg, "\n") then
				return `rename {arg}`
			end
			return if arg == "" then r.zeron else nil
		end
	end
	return nil
end

-- workbench: model and effort are a chat's drafted choices: the composer
-- shows its pick (shared.picks[chat]) over what the session runs with, and
-- the next message carries it, as the model picker's choice is. Writing the
-- session directly would be undone by that next message.
local function req_(m: string): any
	return (require :: any)(m)
end
-- The catalog's model a value names ("claude-code/x", or "x" alone).
local function model_of(value: string?): any
	for _, m in req_("@app/screens/chat/store").catalog:peek().models or {} do
		if value == nil and m.default then
			return m
		elseif value ~= nil and (m.value == value or string.sub(m.value, -#value - 1) == "/" .. value) then
			return m
		end
	end
	return nil
end
-- `patch` put into chat `session`'s pick, and the composer told to read it
-- again (it reads picks as the session changes).
local function pick(session: string, patch: { [string]: any })
	local shared = req_("@app/screens/chat/shared")
	local store = req_("@app/screens/chat/store")
	local all = table.clone(shared.picks:peek())
	local mine = table.clone(all[session] or {})
	for k, v in patch do
		mine[k] = v
	end
	all[session] = mine
	shared.picks:set(all)
	local s = store.session:peek()
	if s and s.id == session then
		store.session:set(table.clone(s))
	end
end
local function chosen_model(session: string): any
	local shared = req_("@app/screens/chat/shared")
	local p = shared.picks:peek()[session]
	if p and p.model then
		return model_of(p.model)
	end
	local s = req_("@app/screens/chat/store").session:peek()
	return model_of(if s and s.id == session then s.model else nil)
end
-- `/effort high`: true if the chat's model offers that level.
local function set_effort(session: string, level: string): boolean
	local m = chosen_model(session)
	for _, e in (m and m.efforts) or {} do
		if e.value == level then
			pick(session, { effort = level })
			return true
		end
	end
	return false
end
-- `/model fable`: the first model (newest, as the catalog lists them) of the
-- chat's agent whose name or id holds the word. True if one did.
local function set_model(session: string, word: string): boolean
	local cur = chosen_model(session)
	local w = string.lower(word)
	for _, m in req_("@app/screens/chat/store").catalog:peek().models or {} do
		if (cur == nil or m.harness == cur.harness)
			and (string.find(string.lower(m.label), w, 1, true) or string.find(string.lower(m.value), w, 1, true))
		then
			pick(session, { model = m.value })
			return true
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
	-- workbench: Claude Code's terminal commands.
	if name == "clear" then
		req("@app/screens/shell/route").new_chat()
		return
	elseif name == "copy" and session then
		local msgs = req("@app/screens/chat/store").messages:peek()
		for i = #msgs, 1, -1 do
			local m = msgs[i]
			if m.role == "assistant" and type(m.text) == "string" and m.text ~= "" then
				ui.clipboard.write(m.text)
				require("@ds").toast.show { title = "Copied the last reply" }
				return
			end
		end
		require("@ds").toast.show { title = "No reply to copy yet", tone = "warning" }
		return
	elseif name == "fork" and session then
		req("@app/screens/chat/lanes").fork(session)
		return
	end
	local question = string.match(name, "^btw (.+)$")
	if (question or name == "btw") and session then
		-- A fork (this chat up to its last reply) in a side tab, asked the
		-- question once it's made: the main chat's history stays as it was.
		local lanes = req("@app/screens/chat/lanes")
		if not question then
			lanes.fork(session)
			return
		end
		local id = lanes.new_id()
		lanes.open(session, { kind = "side_chat", id = id, title = "btw" })
		local forks = table.clone(lanes.forks:peek())
		forks[id] = { source = session, state = "forking" }
		lanes.forks:set(forks)
		local function settle(err: string?)
			local f = table.clone(lanes.forks:peek())
			f[id] = if err then { source = session, state = "failed", error = err } else nil
			lanes.forks:set(f)
		end
		req("@account/sessions").fork(session, nil, id):after(function()
			settle(nil)
			req("@app/screens/chat/store").send({ session = id, text = question })
		end, function(err: any)
			settle(if type(err) == "table" and err.message then tostring(err.message) else tostring(err))
		end)
		return
	end
	local level = string.match(name, "^effort (%w+)$")
	local wanted = string.match(name, "^model (.+)$")
	if wanted and session and set_model(session, wanted) then
		return
	end
	-- workbench: "rename <title>" renames at once, as Claude Code's terminal does.
	local title = string.match(name, "^rename (.+)$")
	if title and session then
		req("@account/sessions").rename(session, string.sub(title, 1, 200))
		return
	end
	if level and session and set_effort(session, level) then
		return
	end
	if name == "model" or name == "effort" or level or wanted then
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
