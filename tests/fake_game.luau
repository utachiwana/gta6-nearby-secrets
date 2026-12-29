-- A stand-in for the game and VISE. run.sh puts the mod's files after it as modules and then the tests.
local G = { now = 100, timer = 0, x = 0, y = 0, z = 0, wheels = false, cam = true, cinema = false, faded = false, mission = false, stars = 0,
	room = 0, buildings = true, sets = true, who = "player_jason", taken = {}, locs = {}, keys = {}, counts = {}, nodes = {}, cars = {}, mine = nil, frozen = false, ped = "0x1", held = {}, lang = "ru", clock = 1800000000, phone = false }
local OUT = { notices = {}, shakes = {}, logs = {}, circles = {}, removed = {}, texts = {}, sent = {}, hints = {}, contact = nil, list = nil, gone = false }
local store = {}
local on_tick, on_unload, events
local function joaat(s)
	local h = 0
	for i = 1, #s do
		h = bit32.band(h + string.byte(s, i), 0xFFFFFFFF)
		h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
		h = bit32.bxor(h, bit32.rshift(h, 6))
	end
	h = bit32.band(h + bit32.lshift(h, 3), 0xFFFFFFFF)
	h = bit32.bxor(h, bit32.rshift(h, 11))
	return bit32.band(h + bit32.lshift(h, 15), 0xFFFFFFFF)
end
local NATIVES = {}
local function call(h, sig, ...)
	local f = NATIVES[h] or error("unknown native " .. tostring(h))
	local want = string.match(sig, "^(.-)%->")
	local n = if want == "" then 0 else select(2, string.gsub(want, ",", "")) + 1
	n += 2 * select(2, string.gsub(want, "v3", ""))
	assert(select("#", ...) == n, h .. ": " .. select("#", ...) .. " arguments for " .. sig)
	return f[2](...)
end
local function native(name, hash, fn) NATIVES[hash] = { name, fn } end
local subs = {}
local PLUGIN = { on = true, answer = "ok", defined = {}, picked = {}, words = nil, save = {}, tends = 0 }
local function deliver(name, payload) for _, fn in subs[name] or {} do fn(payload) end end
-- The words on a place without how far it is; that has a test of its own.
local function plain(card) return if card == nil then nil else (string.gsub(string.gsub(card, " %([%d.,]+ [^%s%),]+%)$", ""), "%([%d.,]+ [^%s%),]+, ", "(")) end
-- What plugins/nearby-secrets.asi does with the events.
local function plugin(name, text)
	if PLUGIN.off and name == "nearby-secrets:hello" then deliver("nearby-secrets:off", PLUGIN.off) end
	if not PLUGIN.on then return end
	assert(#text <= 4096, "an event carries 4 KB")
	if name == "nearby-secrets:hello" then deliver("nearby-secrets:ready", "1.1.0")
	elseif name == "nearby-secrets:words" then assert(string.match(text, "^%d+ %d+ %x+$")) PLUGIN.words = text
	elseif name == "nearby-secrets:define" then
		for one in string.gmatch(text, "[^;]+") do
			local hash, label, card, shown, x, y, z, on = string.match(one, "^(%d+) (%d+) (%d+) (%d+) (%S+) (%S+) (%S+) ([01])$")
			if hash == nil then hash, label = string.match(one, "^(%d+) (%d+)$") end
			assert(hash, "not understood: " .. one)
			local h = tonumber(hash) assert(bit32.band(h, 0xFFF00000) == 0x57F00000 and bit32.band(h, 0xFFFFF) > 0 and (label ~= "0" or card))
			PLUGIN.defined[h] = { text = OUT.texts[tonumber(label)], card = plain(card and OUT.texts[tonumber(card)]), shown = plain(shown and OUT.texts[tonumber(shown)]), ids = card and { card, shown }, x = tonumber(x), y = tonumber(y), on = on }
			PLUGIN.picked[h] = on == "1"
		end
	elseif name == "nearby-secrets:away" then PLUGIN.away += 1 if PLUGIN.slow then PLUGIN.gone_at = G.now + PLUGIN.slow deliver("nearby-secrets:leaving", "") end
	elseif name == "nearby-secrets:forget" then PLUGIN.defined, PLUGIN.picked = {}, {}
	elseif name == "nearby-secrets:tend" then
		local on, text, again = string.match(text, "^([01]) (%d+) ([01])$") assert(on, "not understood") assert(not G.phone, "with the phone out")
		PLUGIN.tends += 1 PLUGIN.pinned = if on == "1" then OUT.texts[tonumber(text)] else nil PLUGIN.pin_label = tonumber(text) PLUGIN.again = again == "1"
		local gone = 0 for i = #PLUGIN.save, 1, -1 do if PLUGIN.defined[PLUGIN.save[i]] == nil and gone < 8 then table.remove(PLUGIN.save, i) gone += 1 end end
		deliver("nearby-secrets:tended", gone .. (if on == "1" then " yes" else " no"))
	elseif name == "nearby-secrets:pick" then local h, on = string.match(text, "^(%d+) ([01])$") PLUGIN.picked[tonumber(h)] = on == "1"
	elseif name == "nearby-secrets:who" then assert(text == "0" or text == "1") PLUGIN.who = text
	elseif name == "nearby-secrets:send" then
		local hash, quiet = string.match(text, "^(%d+) ([01])$") assert(PLUGIN.who == (if G.who == "player_lucia" then "1" else "0"), "sent on the wrong phone")
		local h = tonumber(hash) local d = PLUGIN.defined[h] assert(d and (d.text ~= nil) == (quiet == "0"), "sent without words")
		if PLUGIN.answer == "ok" then if d.text then table.insert(OUT.notices, d.text) end table.insert(OUT.sent, h) table.insert(PLUGIN.save, h) end
		deliver("nearby-secrets:sent", hash .. " " .. PLUGIN.answer)
	else error("event " .. name) end
end
local vise = { log = function(t) table.insert(OUT.logs, t) end, joaat = joaat, time = { clock = function() return G.now end },
	native = { call = call, available = function() return true end, handle_valid = function(h) return h ~= nil and h ~= "0x0" end },
	storage = { get = function(k) return store[k] end, set = function(k, v) store[k] = v return true end },
	input = { pad_is_down = function(b) return G.held[b] == true end },
	story = { is_mission_active = function() return G.mission end, flow_refresh = function() return true end,
		flow_active_count = function() return #G.nodes end, flow_active_node = function(i) return G.nodes[i + 1] end },
	events = { on = function(name, fn) subs[name] = subs[name] or {} table.insert(subs[name], fn) return 1 end, emit = plugin },
	gameui = { picture_load = function(path, name) return "0x00000000000000AB" end, available = function() return true end,
		text_set = function(h, text) assert(#text > 0 and #text <= 255, "too long: " .. text) OUT.texts[h] = text return true end,
		phone = { contact_add = function(name, sub, icon, _, arm, id) assert(icon == "0x00000000000000AB") assert(arm == false and (id == nil or id == 5)) OUT.contact = name return id or 5 end,
			is_open = function() return G.phone end,
			contact_poll = function(id) assert(id == 5) local e = events events = nil return e or { kind = "none" } end } },
	on_tick = function(f) on_tick = f end, on_unload = function(f) on_unload = f end }
-- VISE's UI kit, as far as his menu uses it. OUT.page is what is on the screen.
local KIT: any = {}
do
	local UI: any = {}
	function UI.choice(label, options, index, fn, o) assert(#options > 0 and index >= 1 and index <= #options) return { kind = "choice", label = label, options = options, index = index, fn = fn, desc = o.desc } end
	function UI.action(label, fn, o) return { kind = "action", label = label, fn = fn, desc = o.desc, disabled = o.disabled } end
	function UI.page(o)
		local page: any = { title = o.title, tabs = o.tabs, tab = 1 }
		for _, t in o.tabs do assert(#t.name > 0) t.list = { rows = t.rows, selected = 1, select = function(self, i) self.selected = i end } for _, row in t.rows do assert(#row.label > 0 and (row.desc == nil or #row.desc > 0)) end end
		function page:list() return self.tabs[self.tab].list end
		function page:open() OUT.page = self end
		function page:close() if OUT.page == self then OUT.page = nil end end
		return page
	end
	function UI.is_open(page) return page ~= nil and OUT.page == page end
	function UI.replace(old, new) assert(OUT.page == old) OUT.page = new end
	function UI.tick() end
	KIT["nearby_secrets/ui_kit"] = UI
	KIT["nearby_secrets/ui_kit_draw"] = { use_letters = function(l) OUT.letters = l end }
	KIT["nearby_secrets/letters"] = { file = "lib/nearby_secrets/letters.png", name = "letters", fonts = {} }
end
function vise.gameui.notice(kind, title, body, picture, seconds) assert(kind == "tip" and title == "" and #body > 0 and seconds <= 10, "a message that may block the game") table.insert(OUT.hints, body) return #OUT.hints end
