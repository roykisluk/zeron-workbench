--!strict
-- workbench: the conversation's branches, as a tree on the panel's home.
-- A branch is a side chat YOU started (Fork chat, K; or New side chat):
-- `child_kind` nil. Side chats an agent made through Zeron's tools
-- ("subagent" | "side") are left out. The tree starts at the conversation's
-- root (walking up from the open chat), so it reads the same from any
-- branch; the open chat is marked. A row opens that chat as a tab in this
-- panel (lanes.open, as the panel's own side chats do). Nothing shows
-- until the conversation has a branch.
--
--   Branches.Tree(sid)   the part, or an empty node

local locale = require("@ds/locale")
local PanelHome = require("@ds/panel_home")
local sessions = require("@account/sessions")

local M = {}

-- How far each level sits in from its parent.
local INDENT = 14

type Row = { id: string, title: string, depth: number, status: string? }

-- The tree around `sid`, root first, depth-first, newest branch first (as
-- sessions.children lists them). Empty when the root has no branch.
local function rows(sid: string): { Row }
	local now = sessions.now:get()
	local children: { [string]: { any } } = now.children or {}
	local parent: { [string]: string } = {}
	for pid, kids in children do
		for _, k in kids do
			if k.child_kind == nil then
				parent[k.id] = pid
			end
		end
	end
	local root = sid
	local guard = 0
	while parent[root] and guard < 64 do
		root = parent[root]
		guard += 1
	end
	local title = root
	for _, c in now.chats or {} do
		if c.id == root then
			title = c.title
			break
		end
	end
	local out: { Row } = { { id = root, title = title, depth = 0 } }
	local function walk(id: string, depth: number)
		if depth > 16 then
			return
		end
		for _, k in children[id] or {} do
			if k.child_kind == nil then
				table.insert(out, { id = k.id, title = k.title, depth = depth, status = k.status })
				walk(k.id, depth + 1)
			end
		end
	end
	walk(root, 1)
	return if #out > 1 then out else {}
end

function M.Tree(sid: string): Node
	local list = ui.computed(function(): { Row }
		return rows(sid)
	end)
	return ui.show(
		function(): boolean
			return #list:get() > 0
		end,
		ui.column {
			id = "panel-home-branches",
			w_full = true,
			gap = "$zeron.list.gap",
			PanelHome.Heading { label = "Branches" },
			ui.each(list, function(r: Row, _i: number, row: State<Row>): Node
				-- (Keyed by id: a row's id and depth stay; its title and status
				-- are read through `row`, so they change in place.)
				local here = r.id == sid
				return ui.row {
					w_full = true,
					pl = r.depth * INDENT,
					PanelHome.Row {
						id = `panel-branch-{r.id}`,
						icon = if r.depth == 0 then "chat-round-line" else "git-branch",
						label = function(): string
							local t = row:get().title
							return if t ~= "" then t else locale.s("chat.lanes.side_chat")
						end,
						name = r.title,
						tone = if here then nil else "muted",
						tooltip = if here then "You are here" else "Open this branch",
						trail = if here
							then ui.text { "here", text_size = "$font.size.xs", color = "$accent" }
							else ui.text {
								function(): string
									return if row:get().status == "working" then "working" else ""
								end,
								text_size = "$font.size.xs",
								color = "$text.tertiary",
							},
						on_click = if here then nil else function()
							-- (Looked up as it runs: the panel loads lanes lazily.)
							local lanes: any = (require :: any)("@app/screens/chat/lanes")
							lanes.open(sid, { kind = "side_chat", id = r.id, title = row:peek().title })
						end,
					},
				}
			end, {
				key = function(r: Row): string
					return r.id
				end,
				direction = "column",
				gap = "$zeron.list.gap",
			}),
		}
	)
end

return M
