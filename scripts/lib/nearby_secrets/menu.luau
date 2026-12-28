--!strict
-- Nearby Secrets: his menu, a page in the look of the game's own settings (VISE's UI kit, see tools/ui.sh).
-- It only shows what `api` says and calls it back; everything is kept in nearby_secrets.luau.
local UI: any = require("nearby_secrets/ui_kit")
local Draw: any = require("nearby_secrets/ui_kit_draw")
local LETTERS: any = require("nearby_secrets/letters")

local Menu = {}
local page: any = nil
local api: any = nil
local letters: any = nil -- ours, once loaded

-- The game's letters have no Russian ones.
local function choose_letters(words: any)
	Draw.word_select, Draw.word_back = words.menu.select, words.menu.back
	if not string.find(words.name, "[\128-\255]") then
		Draw.use_letters(nil)
		return
	end
	if letters == nil then
		local ok, key, why = pcall((vise :: any).gameui.picture_load, LETTERS.file, LETTERS.name)
		if not ok or type(key) ~= "string" then
			api.log("no Russian letters for the menu: " .. tostring(if ok then why else key))
			return
		end
		letters = table.clone(LETTERS)
		letters.key, letters.hash = key, vise.joaat(LETTERS.name)
	end
	Draw.use_letters(letters)
end

local build: () -> any

-- Everything anew, with the same tab and row: the words may have changed, and what can be done.
local function refresh()
	if page == nil or not UI.is_open(page) then
		return
	end
	local tab, at = page.tab, page:list().selected
	local new = build()
	new.tab = tab
	local list = new:list()
	list.selected = math.clamp(at, 1, #list.rows)
	UI.replace(page, new)
	page = new
	list:select(list.selected)
end

local function choice(label: string, texts: any, values: { string }, value: string, set: (value: string) -> (), desc: string?): any
	local names = {}
	for i, v in values do
		names[i] = texts[v]
	end
	return UI.choice(label, names, table.find(values, value) or 1, function(_, i)
		set(values[i])
	end, { desc = desc })
end

function build(): any
	local words = api.words()
	local m = words.menu
	choose_letters(words)
	local about: { { any } } = { {}, {} } -- what is worth money, and what is collected
	for _, g in api.groups() do
		local text = m.groups[g.id]
		table.insert(about[if table.find(g.levels, "less") ~= nil then 2 else 1], choice(text[1], words.levels, g.levels, g.level, function(level)
			api.set_level(g, level)
		end, text[2] .. "\n\n" .. string.format(m.places, api.count(g))))
	end
	local settings = {}
	for _, s in api.settings() do
		table.insert(settings, choice(m[s.id][1], m[s.id][2], s.values, s.value, function(value)
			api.set(s.id, value)
			if s.id == "language" then
				refresh()
			end
		end, m[s.id][3]))
	end
	-- What can be done now with the last tip and the marks.
	local function action(text: any, act: () -> (), stays: boolean?)
		table.insert(settings, UI.action(text[1], function()
			act()
			if stays then
				refresh()
			else
				Menu.close()
			end
		end, { desc = text[2] }))
	end
	if api.can_mark() then
		action(m.mark, api.mark)
	end
	if api.can_cross() then
		action(m.cross, api.cross, true)
	end
	if api.can_clear() then
		action(m.clear, api.clear, true)
	end
	local sure = false
	local forget: any
	forget = UI.action(m.forget[1], function(_, row)
		if sure then
			api.forget()
			refresh()
			return
		end
		sure = true
		row.label = m.forget_sure
	end, { desc = m.forget[2] })
	table.insert(settings, forget)
	return UI.page({
		title = m.title,
		tabs = {
			{ name = m.tabs.money, rows = about[1] },
			{ name = m.tabs.finds, rows = about[2] },

			{ name = m.tabs.settings, rows = settings },
		},
	})
end

function Menu.setup(functions: any)
	api = functions
end
function Menu.open()
	if page ~= nil and UI.is_open(page) then
		return
	end
	page = build()
	page:open()
	api.log("menu opened")
end
function Menu.close()
	if page ~= nil and UI.is_open(page) then
		page:close()
	end
end
function Menu.is_open(): boolean
	return page ~= nil and UI.is_open(page)
end
-- A little longer than it is open: the press that closes it must not reach the game.
local rest = 0
function Menu.tick(dt: number)
	if Menu.is_open() then
		rest = 1
	end
	if rest > 0 then
		rest -= dt
		UI.tick(dt)
	end
end

return Menu
