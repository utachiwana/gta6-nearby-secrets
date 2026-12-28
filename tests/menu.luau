-- Run by tests/menu.sh after the modules.
local pad: { [number]: boolean } = {}
local HOLD = { up = 0x911CB09E, down = 0x4403F97F, left = 0xAD7FCC5B, right = 0x65F9EC5B, accept = 0x43DBF61F, back = 0x308588E6, lb = 0xCBD5B26E, rb = 0x110AD1D2 }
local frame, shot = 0, false
local names: { [string]: string } = {}
local function joaat(s: string): number
	local h = 0
	for i = 1, #s do h = bit32.band(h + string.byte(string.lower(s), i), 0xFFFFFFFF) h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF) h = bit32.bxor(h, bit32.rshift(h, 6)) end
	h = bit32.band(h + bit32.lshift(h, 3), 0xFFFFFFFF) h = bit32.bxor(h, bit32.rshift(h, 11)) return bit32.band(h + bit32.lshift(h, 15), 0xFFFFFFFF)
end
local keys = 0
vise = { joaat = joaat, log = function(t) print("log: " .. t) end, on_unload = function() end, time = { clock = function() return frame / 30 end },
	events = { on = function() return 1 end, emit = function() end }, storage = { get = function() return nil end, set = function() return true end },
	input = { is_down = function() return false end, pad_is_down = function() return false end, pad_axis = function() return 0 end },
	gameui = { picture_load = function(path, name) keys += 1 local k = string.format("0x%016X", keys) names[k] = path return k end,
		game_atlas = function() return nil, "not here" end, texture_set = function() return nil, "not here" end, texture_set_release = function() return true end },
	native = { available = function() return true end, call = function(h, sig, ...)
		local a = { ... }
		if h == "0x9F47B86CD5A28148" then if shot then local s = {} for i = 3, 15 do s[i - 2] = string.format("%.5f", a[i]) end print("S " .. (names[a[1]] or "?") .. " " .. table.concat(s, " ")) end return
		elseif h == "0x6A8DA5B50C5DE432" then return pad[a[2]] == true
		elseif h == "0xB7AE79EB148BBA50" then buffer.writei32(a[1], 0, 1920) buffer.writei32(a[2], 0, 1080) return
		elseif h == "0x030EFF3E882056A7" then return frame
		elseif h == "0x42128CC45D5AE796" then return true end
		return if string.match(sig, "%->(%a?)") == "b" then false elseif string.match(sig, "%->$") then nil else 0
	end } }
local Menu = require("nearby_secrets/menu")
local UI = require("nearby_secrets/ui_kit")
local W = require("nearby_secrets/words")
local lang, called = "en", {}
local GROUPS = {} for _, g in { { "goods" }, { "hideouts" }, { "labs" }, { "watches" }, { "cars" }, { "cards", true }, { "magazines", true }, { "sunken", true }, { "art", true, "less" }, { "waink", true, "less" } } do
	table.insert(GROUPS, { id = g[1], levels = if g[2] then { "on", "less", "off" } else { "on", "off" }, level = g[3] or "on" }) end
local SET = { { id = "language", values = { "en", "ru", "auto" }, value = "en" }, { id = "random", values = { "off", "h6", "h12", "h24", "h48", "h72" }, value = "h12" }, { id = "again", values = { "h6", "h12", "h24", "never" }, value = "h12" }, { id = "shake", values = { "off", "light", "strong" }, value = "strong" }, { id = "pin", values = { "on", "off" }, value = "on" } }
Menu.setup({ log = function() end, words = function() return W[lang] end, groups = function() return GROUPS end, count = function() return 41, 56 end, set_level = function(g, l) g.level = l end,
	settings = function() return SET end, set = function(id, v) for _, s in SET do if s.id == id then s.value = v end end if id == "language" then lang = if v == "ru" then "ru" else "en" end end,
	can_mark = function() return true end, mark = function() called.mark = true end, can_cross = function() return true end, cross = function() end, can_clear = function() return true end, clear = function() called.clear = true end, forget = function() called.forget = true end })
-- The kit's page is found by what it draws from: its focus stack is its own, so the page is caught as it is made.
local page: any = nil
local make = UI.page
UI.page = function(o) page = make(o) return page end
local function tick(n: number) for _ = 1, n do frame += 1 Menu.tick(1 / 30) end end
local function tap(b: string) pad[HOLD[b]] = true tick(2) pad[HOLD[b]] = false tick(2) end
local function at(): number return page:list().selected end
local function picture(name: string) tick(12) print("@" .. name) shot = true tick(1) shot = false end

Menu.open() tick(3) assert(at() == 1, "opens at " .. at())
tap("down") assert(at() == 2, "one press went to " .. at()) tick(60) assert(at() == 2, "it jumped back")
pad[HOLD.down] = true local moves, before = 0, at() for _ = 1, 21 do tick(1) if at() ~= before then moves, before = moves + 1, at() end end pad[HOLD.down] = false local held = at() assert(moves >= 3, "holding does not go on: " .. moves) tick(90) assert(at() == held, "it jumped back after a hold")
for _ = 1, 40 do pad[HOLD.up] = true tick(1) pad[HOLD.up] = false tick(1) end assert(at() == (held - 40 - 1) % 5 + 1, "quick taps are lost: " .. held .. " to " .. at())
picture("money-en")
-- Every row of every tab in both languages: nothing is cut for want of sprites.
local Draw = require("nearby_secrets/ui_kit_draw")
local function all_rows(name: string)
	for tab = 1, 3 do
		for i = 1, #page:list().rows do
			tick(3) assert(Draw.count() > 40 and Draw.count() <= 352, string.format("%s, tab %d, row %d: %d sprites", name, tab, at(), Draw.count())) tap("down")
		end
		tap("rb")
	end
	assert(page.tab == 1)
end
all_rows("en") tap("rb") assert(page.tab == 2 and at() == 1)
tap("right") assert(GROUPS[6].level == "less") tap("accept") assert(GROUPS[6].level == "off") tap("left") assert(GROUPS[6].level == "less") picture("finds-en")
tap("rb") assert(page.tab == 3) picture("settings-en") tap("right") assert(lang == "ru" and page.tab == 3 and at() == 1 and Menu.is_open()) tap("down") tap("down") picture("settings-ru") tap("rb") picture("money-ru")
all_rows("ru") tap("rb") picture("finds-ru") tap("rb") assert(#page:list().rows == 9 and at() == 1, "at " .. at()) for _ = 1, 8 do tap("down") end assert(at() == 9, "at " .. at()) tap("accept") assert(not called.forget, "did not ask") picture("sure-ru") tap("accept") assert(called.forget, "did not forget, at " .. at())
tap("up") tap("up") tap("up") assert(at() == 6) tap("accept") assert(called.mark and not Menu.is_open()) Menu.open() tick(3) tap("back") assert(not Menu.is_open()) tick(60)
print("menu: all passed")
