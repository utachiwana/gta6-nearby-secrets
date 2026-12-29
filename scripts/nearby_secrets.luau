--!strict
-- Nearby Secrets 1.1.0: a contact in your phone texts you when something worth taking is close by.
-- For GTA VI 1.0.2.1 on VODKA with VISE 0.9.1 or newer; needs plugins/nearby-secrets.asi, which puts his messages into the
-- phone. What each part does is in docs/DEVELOPMENT.md.
local VERSION = "1.1.0"

local CONFIG = require("nearby_secrets/config")
local WORDS: any = require("nearby_secrets/words")
local PLACES: any = require("nearby_secrets/places")
local Menu: any = require("nearby_secrets/menu")

local call = vise.native.call
local clock = vise.time.clock
local V: any = vise

-- By hash: some names are not in the game's table at run time.
local N = {
	is_gameplay_cam_rendering = "0xB7CB1BED799F158E", -- CAMERA::IS_GAMEPLAY_CAM_RENDERING
	is_cinematic_cam_rendering = "0xCE552407408387F8", -- CAMERA::IS_CINEMATIC_CAM_RENDERING
	is_screen_faded_out = "0x20D007B80AB8D37F", -- CAMERA::IS_SCREEN_FADED_OUT
	get_seconds_since_base_year = "0xED1BC94D87027417", -- CLOCK::_GET_SECONDS_SINCE_BASE_YEAR
	collectable_get_num_found = "0xB2C37E9607C2C225", -- COLLECTABLE::_COLLECTABLE_GET_NUM_FOUND
	category_get_num_found = "0x2FF01EA5AB9E37DE", -- COLLECTABLE::_COLLECTABLE_CATEGORY_GET_NUM_FOUND
	category_get_count = "0x9D152BCB9D354824", -- COLLECTABLE::_COLLECTABLE_CATEGORY_GET_COUNT
	get_entity_coords = "0x6C660BB25792A0F9", -- ENTITY::GET_ENTITY_COORDS
	get_entity_model = "0x6DEF2C9A2589560C", -- ENTITY::GET_ENTITY_MODEL
	get_interior_at_coords = "0xA3B96F8F322C9361", -- INTERIOR::GET_INTERIOR_AT_COORDS
	get_interior_from_entity = "0xA89B909E4BE89767", -- INTERIOR::GET_INTERIOR_FROM_ENTITY
	is_interior_entity_set_active = "0xEDA0A7BDCD7EF35D", -- INTERIOR::IS_INTERIOR_ENTITY_SET_ACTIVE
	is_interior_ready = "0x2BA240376BEA9F2D", -- INTERIOR::IS_INTERIOR_READY
	is_valid_interior = "0xA6086093FE83E4CE", -- INTERIOR::IS_VALID_INTERIOR
	get_current_language = "0x397CA033246E825A", -- LOCALIZATION::GET_CURRENT_LANGUAGE
	blip_add_for_coords = "0x09692FFDAAB262AC", -- MAP::BLIP_ADD_FOR_COORDS
	blip_add_for_radius = "0x15C345EFBC2ED6F4", -- MAP::BLIP_ADD_FOR_RADIUS
	blip_set_text_by_hash = "0xDDBB343E2839E45E", -- MAP::_BLIP_SET_TEXT_BY_HASH

	is_ipl_active = "0xEF42C48328864646", -- STREAMING::IS_IPL_ACTIVE_HASH
	is_phone_out = "0x7030AF245D52AA90", -- MOBILE::_IS_PED_MOBILE_PHONE_ACTIVE
	can_take_phone_out = "0x6F1311684178A291", -- MOBILE::_CAN_PED_ENTER_MOBILE_PHONE_STATE
	blip_add_modifier = "0x40E921D099D2C9B5", -- MAP::BLIP_ADD_MODIFIER
	get_blip_coords = "0x684259FCDFE3CE68", -- MAP::GET_BLIP_COORDS
	remove_blip = "0xB8555AB50D3C3625", -- MAP::REMOVE_BLIP
	find_closest_location = "0x19AE747E17A5C889", -- MISC::_FIND_CLOSEST_LOCATION_OF_TYPE
	get_location_attribute = "0xD4D69ABE605E6C2A", -- MISC::_GET_DISCOVERABLE_LOCATION_ATTRIBUTE_HASH
	is_discovered_location = "0xABB2FEE2751F2952", -- MISC::_IS_DISCOVERED_CONTENT_LOCATION
	is_unavailable_location = "0x29517EB3D1233D86", -- MISC::_IS_UNAVAILABLE_CONTENT_LOCATION
	get_game_timer = "0x582C0998B0981713", -- MISC::GET_GAME_TIMER
	should_use_metric = "0x45ADEEF5A743238A", -- MISC::SHOULD_USE_METRIC_MEASUREMENTS
	does_object_exist_at = "0x0BE8DEC0405B71D0", -- OBJECT::DOES_OBJECT_OF_TYPE_EXIST_AT_COORDS
	set_control_shake = "0xECA72F2AB74C7793", -- PAD::SET_CONTROL_SHAKE
	get_vehicle_ped_is_using = "0xE5D157829F6B52FE", -- PED::GET_VEHICLE_PED_IS_USING
	is_ped_in_any_vehicle = "0xE2DA35F466854298", -- PED::IS_PED_IN_ANY_VEHICLE
	get_player_character_hash = "0x6BB683FC651CCE47", -- PLAYER::_GET_PLAYER_CHARACTER_HASH
	get_player_wanted_level = "0xF6740262543ACD06", -- PLAYER::GET_PLAYER_WANTED_LEVEL
	player_ped_id = "0x6471F11FF69D8A77", -- PLAYER::PLAYER_PED_ID
	get_closest_vehicle = "0xC9BAE7E4AD0BA2FC", -- VEHICLE::GET_CLOSEST_VEHICLE
}

-- What he writes about, as set in his menu ("less" is for what there is a lot of), and the kinds of place behind each:
-- t something to sell in a building, o the same on the street, g a place of a gang, l a drug lab, w a watch, v a car of
-- Randy's list where it always stands, c one seen nearby, k a card, m a magazine, u a find under water, b a doubloon,
-- a street art, s a WAiNK spot.
local GROUPS = {
	{ id = "goods", kinds = "to", levels = { "on", "off" }, level = "on" },
	{ id = "hideouts", kinds = "g", levels = { "on", "off" }, level = "on" },
	{ id = "labs", kinds = "l", levels = { "on", "off" }, level = "on" },
	{ id = "watches", kinds = "w", levels = { "on", "off" }, level = "on" },
	{ id = "cars", kinds = "vc", levels = { "on", "off" }, level = "on" },
	{ id = "cards", kinds = "k", levels = { "on", "less", "off" }, level = "on" },
	{ id = "magazines", kinds = "m", levels = { "on", "less", "off" }, level = "on" },
	{ id = "sunken", kinds = "ub", levels = { "on", "less", "off" }, level = "on" },
	{ id = "art", kinds = "a", levels = { "on", "less", "off" }, level = "less" },
	{ id = "waink", kinds = "s", levels = { "on", "less", "off" }, level = "less" },
}
-- The other settings in his menu, each with the value it starts with.
local SETTINGS = {
	{ id = "language", values = { "en", "ru", "auto" }, value = "en" },
	{ id = "random", values = { "off", "h6", "h12", "h24", "h48", "h72" }, value = "h12" },
	{ id = "again", values = { "h6", "h12", "h24", "never" }, value = "h12" },
	{ id = "shake", values = { "off", "light", "strong" }, value = "strong" },
	{ id = "pin", values = { "on", "off" }, value = "on" },
}
local HOURS: { [string]: number } = { h6 = 6, h12 = 12, h24 = 24, h48 = 48, h72 = 72, never = math.huge, off = math.huge } -- of the game's clock
local STRENGTH: { [string]: number } = { off = 0, light = 80, strong = 170 } -- of 255
local set: { [string]: string } = {}
for _, s in SETTINGS do
	set[s.id] = s.value
end
-- With several things around, the message is about the first of these.
local FIRST = "lgtowvcmkubas"
-- Things the game only counts: one more while the player is at such a place means this one.
local KEYED = "kmuas" -- the game knows each of these by a number of its own
local COUNTED: { [string]: number } = { w = 0x9050FF59, b = 0x2F6D591B }
local AREA_STYLE = 0xDE4F6F5C -- the game's own search area, a purple magnifying glass. Its look is left as it is
local FAR = 0xEECD11C8 -- the game's own range for shops, 300 m: without it a search area is on the minimap only up close
local EDGE = 0x56AB5357 -- the game's own look for what stays on the edge of the minimap at any distance
local FOUND: { [string]: string } = { g = "found_place", l = "found_place", v = "found_car", c = "found_car", a = "found_look", s = "found_look" }
local NOT_NEAR = 400 -- metres: a random tip is about a place further away than this
local PICTURE = "54632661C87478B8" -- the game's picture for a contact without one
local STEP = 0.5 -- seconds between two looks around
local TOO_HIGH = 60 -- metres above or below: flying over

type Thing = { model: string, x: number, y: number, z: number, set: number, seen: boolean, gone: number }
type Place = { kind: string, id: string, x: number, y: number, z: number, group: any, area: any, things: { Thing },
	key: number, code: string, base: any, loc: number, car: string, burnt: string, nodes: { number }, empty: number }
type Area = { id: string, x: number, y: number, z: number, places: { Place }, inside: boolean, due: boolean }
-- A message of his: its number, its line, the areas it is about, the middle of its circle. The phone shows one place in a
-- message, so a text about several areas is followed by messages with nothing but a place: their line is PLACE.
-- One about the same area as a newer one is old: only the newest has the place to choose.
type Message = { hash: number, line: string, areas: { string }, x: number, y: number, z: number, old: boolean? }

local PLACE = "place"
local NUMBERS = 0x57F00000 -- his messages in the game: this and a serial number. The first build had others, one conversation for each character

local function log(text: string)
	vise.log("nearby secrets: " .. text)
end
local said: { [string]: boolean } = {}
local function log_once(text: string)
	if not said[text] then
		said[text] = true
		log(text)
	end
end

-- The areas and their places --------------------------------------------------------------------

local RADIUS: number = PLACES.radius
local places: { Place } = {}
local areas: { Area } = {}
local area_by_id: { [string]: Area } = {}
local place_by_id: { [string]: Place } = {}
local group_of: { [string]: any } = {}
for _, g in GROUPS do
	for i = 1, #g.kinds do
		group_of[string.sub(g.kinds, i, i)] = g
	end
end
for kind, id, x, y, z, rest in string.gmatch(PLACES.data, "([%a@])(....)(%S+) (%S+) ([^; ]+)([^;]*);") do
	local nx, ny, nz = tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number
	if kind == "@" then
		local a: Area = { id = id, x = nx, y = ny, z = nz, places = {}, inside = false, due = false }
		table.insert(areas, a)
		area_by_id[id] = a
	else
		local a = areas[#areas]
		local p: Place = { kind = kind, id = id, x = nx, y = ny, z = nz, group = group_of[kind], area = a, things = {},
			key = 0, code = "", base = nil, loc = 0, car = "", burnt = "", nodes = {}, empty = 0 }
		if kind == "t" or kind == "o" then
			for m, tx, ty, tz, set in string.gmatch(rest, "(%d+),([^,]+),([^,]+),([^,]+),(%x+)") do
				table.insert(p.things, { model = PLACES.models[(tonumber(m) :: number) + 1], x = tonumber(tx) :: number,
					y = tonumber(ty) :: number, z = tonumber(tz) :: number, set = tonumber(set, 16) :: number, seen = false, gone = 0 })
			end
		elseif string.find(KEYED, kind, 1, true) then
			p.key = tonumber(string.sub(rest, 2, 9), 16) :: number
			p.code = string.sub(rest, 11)
		elseif kind == "l" and rest ~= "" then
			p.burnt = "0x" .. string.sub(rest, 2)
		elseif kind == "v" then
			p.car = "0x" .. string.sub(rest, 2, 17)
			for node in string.gmatch(string.sub(rest, 18), ",(%x+)") do
				table.insert(p.nodes, tonumber(node, 16) :: number)
			end
		end
		table.insert(places, p)
		table.insert(a.places, p)
		place_by_id[id] = p
	end
end

-- Goods and watches in a place of a gang or in a lab belong to it: what lies there is for the player to see, see covered().
-- Only these are gone through for each: VISE stops a script after 120,000 steps in one go, loading included.
local bases: { Place } = {}
for _, p in places do
	if p.kind == "g" or p.kind == "l" then
		table.insert(bases, p)
	end
end
for _, p in places do
	local reach = if p.kind == "t" or p.kind == "o" then 60 elseif p.kind == "w" then 30 else 0 -- a watch can also lie next door
	if reach > 0 then
		for _, q in bases do
			if math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) < reach then
				p.base = q
			end
		end
	end
end

-- What is kept between sessions: the settings, the places found, the areas on the map, when he wrote about which, and
-- his messages. The game's save only has their numbers, so what they said is kept here.
local found: { [string]: boolean } = {}
local marks: { [string]: boolean } = {}
local told: { [string]: number } = {} -- by area: seconds of the game's own clock
local messages: { Message } = {} -- the oldest first
local by_hash: { [number]: Message } = {}
local EDITION = 3 -- of what is kept: with another number everything but the settings is forgotten, his messages too
local random_from = 0 -- when the last random tip came, in seconds of the game's clock; 0: count from now
local KEPT = 150 -- messages: more than several saves hold
local serial = 0
local greeted = false -- he has introduced himself
local sees = false -- the game has told us once that a thing lies there: its silence means something
do
	local function ids(key: string, into: { [string]: boolean }, known: { [string]: any })
		local saved = vise.storage.get(key)
		if type(saved) == "string" then
			for id in string.gmatch(saved, "....") do
				if known[id] ~= nil then -- an older version had places that are gone
					into[id] = true
				end
			end
		end
	end
	if vise.storage.get("edition") ~= EDITION then -- the settings stay
		for _, key in { "found", "marks", "told", "greeted", "messages" } do
			pcall(vise.storage.set, key, "")
		end
		pcall(vise.storage.set, "random_from", 0)
		pcall(vise.storage.set, "edition", EDITION)
	end
	local from = vise.storage.get("random_from")
	random_from = if type(from) == "number" then from else 0
	ids("found", found, place_by_id)
	ids("marks", marks, area_by_id)
	local saved = vise.storage.get("told")
	if type(saved) == "string" then
		for id, at in string.gmatch(saved, "(....)(%d+);") do
			told[id] = tonumber(at) :: number
		end
	end
	local on = vise.storage.get("on")
	if type(on) == "table" then
		for _, g in GROUPS do
			local level = (on :: any)[g.id]
			if table.find(g.levels, level) ~= nil then
				g.level = level
			end
		end
	end
	local kept = vise.storage.get("set")
	if type(kept) == "table" then
		for _, s in SETTINGS do
			local value = (kept :: any)[s.id]
			if table.find(s.values, value) ~= nil then
				set[s.id] = value
			end
		end
	end
	local number = vise.storage.get("serial")
	serial = if type(number) == "number" then number else 0
	greeted = vise.storage.get("greeted") == "yes"
	sees = vise.storage.get("sees") == true
	local texts = vise.storage.get("messages")
	if type(texts) == "string" then
		for hash, line, about, x, y, z in string.gmatch(texts, "(%d+) (%S+) (%S+) (%S+) (%S+) ([^;]+);") do
			local m: Message = { hash = tonumber(hash) :: number, line = line, areas = {}, x = tonumber(x) :: number, y = tonumber(y) :: number, z = tonumber(z) :: number }
			for id in string.gmatch(if about == "-" then "" else about, "....") do
				table.insert(m.areas, id)
			end
			if m.hash > NUMBERS then
				table.insert(messages, m)
				by_hash[m.hash] = m
			end
		end
	end
end
local function keep(key: string, value: any)
	local ok, done = pcall(vise.storage.set, key, value)
	if not ok or done == false then
		log_once("could not save " .. key)
	end
end
local function keep_ids(key: string, from: { [string]: boolean })
	local ids = {}
	for id in from do
		if string.sub(id, 1, 1) ~= "~" then -- a car seen nearby will not be there next time
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	keep(key, table.concat(ids))
end
local function keep_messages()
	while #messages > KEPT do
		by_hash[(table.remove(messages, 1) :: Message).hash] = nil
	end
	local out = {}
	for _, m in messages do
		table.insert(out, string.format("%d %s %s %.2f %.2f %.2f;", m.hash, m.line, if #m.areas > 0 then table.concat(m.areas) else "-", m.x, m.y, m.z))
	end
	keep("messages", table.concat(out))
	keep("serial", serial)
end

local covered: (p: Place) -> boolean -- nothing is said of it: it is in a place that speaks for itself
local function unfinished(a: Area): boolean
	for _, p in a.places do
		if not found[p.id] and not covered(p) then
			return true
		end
	end
	return false
end
local function open_places(a: Area): { Place } -- what he may write about here
	local out = {}
	for _, p in a.places do
		if p.group.level ~= "off" and not found[p.id] and not covered(p) then
			table.insert(out, p)
		end
	end
	return out
end

-- The game's clock ------------------------------------------------------------------------------

local function game_seconds(): number
	local ok, s = pcall(call, N.get_seconds_since_base_year, "->i32")
	return if ok and type(s) == "number" then s else 0
end
-- Loading an older save turns the clock back: that is no reason to say the same again.
local function told_lately(a: Area, now: number): boolean
	local at = told[a.id]
	return at ~= nil and math.abs(now - at) < HOURS[set.again] * 3600
end
local function keep_told(now: number)
	local out = {}
	for id, at in told do
		if math.abs(now - at) < HOURS[set.again] * 3600 then
			table.insert(out, string.format("%s%d;", id, at))
		else
			told[id] = nil
		end
	end
	table.sort(out)
	keep("told", table.concat(out))
end

-- His messages ------------------------------------------------------------------------------------
--
-- plugins/nearby-secrets.asi has the phone's side: it tells the game what a message is, sends it by the game's own function
-- and says when the player chooses the place in it. The events are listed at the top of src/plugin.cpp.

local words: any = WORDS.en
local spoke: { [string]: number } = {}
local plugin: string? = nil -- its version, once it has answered
local why_not: string? = nil -- it has answered that it cannot work with this game
local screen = false -- no phone for him, so his texts are shown on the screen
local to_show: { string }, show_at = {}, 0 -- those texts, and when the next one may come
local picture = PICTURE -- his own, once it is loaded
local waiting: { { m: Message, since: number, again: number } } = {} -- to be sent, in this order
local labels: { [string]: string } = {} -- the words each has now
local tended, tend_at, tend_again = false, 0, true -- the save has only messages this script knows; when to look next
local draw: (a: Area) -> boolean
local erase: (id: string) -> ()

local function emit(name: string, text: string)
	local ok, err = pcall(V.events.emit, "nearby-secrets:" .. name, text)
	if not ok then
		log_once("event " .. name .. ": " .. tostring(err))
	end
end

local function pick_language()
	local want = set.language
	if want == "auto" then
		local ok, now = pcall(call, N.get_current_language, "->u32")
		want = if ok and now == vise.joaat("ru") then "ru" else "en"
	end
	words = WORDS[want] or WORDS.en
end

-- The game shows a text by its number, so each of his lines gets one.
local function label(text: string, name: string?): number -- a name: words of their own number, which may change
	local id = name or text
	local hash = vise.joaat("nearby_secrets_" .. id)
	if labels[id] == text then
		return hash
	end
	local ok, done, why = pcall(V.gameui.text_set, hash, text)
	if not ok or done ~= true then
		log_once("no words for a message: " .. tostring(if ok then why else done))
	else
		labels[id] = text
	end
	return hash
end

-- A line is kept as its kind, its number, the code of a safe and, after a plus, the kinds of what else is there: t2,
-- far_safe1=7869, k2+w.
local function text_of(line: string): string
	local kind, n, code, more = string.match(line, "^(%a[%a_]*)(%d+)=?(%d*)(%+?%a*)$")
	local lines = if kind ~= nil then words[kind] else nil
	local text = if type(lines) == "table" then lines[tonumber(n)] else nil
	if text == nil then
		return words.old
	end
	if code ~= "" then
		text = string.format(text, code)
	end
	if more == "+" .. string.sub(kind :: string, -1) then
		return text .. words.again
	elseif more ~= "" then
		local names = {}
		for i = 2, #more do
			table.insert(names, words.also_kinds[string.sub(more, i, i)])
		end
		return text .. string.format(words.also, table.concat(names, words.joined))
	end
	return text
end
-- What is still to be found in these areas, for the map and for the place in a message.
local function name_of(list: { Area }): string
	local here: { [string]: boolean } = {}
	for _, a in list do
		for _, p in open_places(a) do
			here[p.kind] = true
		end
	end
	if next(here) == nil then -- all that is left is of kinds that have been switched off since
		for _, a in list do
			for _, p in a.places do
				if not found[p.id] and not covered(p) then
					here[p.kind] = true
				end
			end
		end
	end
	local names = {}
	for i = 1, #FIRST do
		local kind = string.sub(FIRST, i, i)
		local name = words.kinds[kind]
		if here[kind] and #names < 2 and table.find(names, name) == nil then
			table.insert(names, name)
		end
	end
	return table.concat(names, ", ")
end
local function line_for(kind: string): string
	local lines = words[kind]
	local n = spoke[kind]
	n = if n == nil then math.random(#lines) else n % #lines + 1
	spoke[kind] = n
	return kind .. n
end

local function has_place(m: Message): boolean
	for _, id in m.areas do
		if area_by_id[id] ~= nil then
			return true
		end
	end
	return false
end
local function is_marked(m: Message): boolean
	for _, id in m.areas do
		if marks[id] then
			return true
		end
	end
	return false
end
-- The phone's only sign of a chosen place is the button hint, so the words on the place say it too. They change while the
-- conversation is open, and the plugin finds the place on the screen by the number of its words: it differs from message to
-- message. VISE has 512 numbers in a session; 64 go round, more than one conversation holds.
local px, py, pz = 0, 0, 0 -- where the player is
local metric = true -- as set in the game
local called: { [number]: string } = {} -- by message: what is on its place, without how far it is
local function how_far(x: number, y: number): string? -- to the middle of the circle: the thing itself is not given away
	if px == 0 and py == 0 then
		return nil
	end
	local units = words.units
	local off = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	local small = if metric then off else off / 0.3048
	if small < 995 then
		return string.format(if metric then units.m else units.ft, tostring(math.max(math.floor(small / 10 + 0.5), 1) * 10))
	end
	local big = if metric then off / 1000 else off / 1609.344
	local text = if big < 9.95 then string.gsub(string.format("%.1f", big), "%.", units.point) else string.format("%.0f", big)
	return string.format(if metric then units.km else units.mi, text)
end
local function name_card(m: Message, name: string): (number, number)
	local n = m.hash % 64
	local off = if m.old then nil else how_far(m.x, m.y)
	if off == nil then
		return label(name, "card" .. n), label(string.format(words.card_on, name), "card_on" .. n)
	end
	return label(string.format(words.card_far, name, off), "card" .. n), label(string.format(words.card_on_far, name, off), "card_on" .. n)
end
local function cards(m: Message): (number, number)
	local open = false
	for _, id in m.areas do
		open = open or area_by_id[id] ~= nil and unfinished(area_by_id[id])
	end
	called[m.hash] = nil :: any
	if not open then
		return label(words.card_done), label(words.card_done, "card_done")
	end
	local about = {}
	for _, id in m.areas do
		table.insert(about, area_by_id[id])
	end
	local name = name_of(about)
	if not m.old then
		called[m.hash] = name
	end
	return name_card(m, name)
end
local function is_welcome(m: Message): boolean
	return string.find(m.line, "^welcome") ~= nil
end
local function words_of(m: Message): number -- 0: no words, only the place
	return if m.line == PLACE and has_place(m) then 0 else label(text_of(m.line))
end
local function definition(m: Message): string
	if is_welcome(m) then -- the "place" under it opens his menu. The phone wants one on the map, so it is the player's own
		local open = label(words.card_menu)
		return string.format("%d %d %d %d %.2f %.2f %.2f 0", m.hash, label(text_of(m.line)), open, open, if px == 0 then 1 else px, py, pz)
	end
	if not has_place(m) then
		return string.format("%d %d", m.hash, words_of(m))
	end
	local card, card_on = cards(m)
	if m.old then -- a place that came without words is left with its name
		return string.format("%d %d", m.hash, if m.line == PLACE then card else words_of(m))
	end
	-- The plugin tells places apart by where they are, so two messages about one area must differ, if only by centimetres.
	return string.format("%d %d %d %d %.2f %.2f %.2f %d", m.hash, words_of(m), card, card_on, m.x + m.hash % 64 * 0.02, m.y, m.z, if is_marked(m) then 1 else 0)
end
local function define_all()
	emit("words", string.format("%d %d %s", label(words.name), label(words.old), picture))
	local out, size = {}, 0
	for _, m in messages do
		local d = definition(m)
		if size + #d > 3500 then -- an event carries 4 KB
			emit("define", table.concat(out, ";"))
			out, size = {}, 0
		end
		table.insert(out, d)
		size += #d + 1
	end
	if #out > 0 then
		emit("define", table.concat(out, ";"))
	end
end
local function tell_marks() -- so that the phone shows which places are on the map
	for _, m in messages do
		if #m.areas > 0 then
			emit("pick", string.format("%d %d", m.hash, if is_marked(m) then 1 else 0))
		end
	end
end

local function new_hash(): number
	serial = serial % 0xFFFFF + 1
	return NUMBERS + serial
end
local function write(line: string, a: Area?)
	local m: Message = { hash = 0, line = line, areas = {}, x = 0, y = 0, z = 0 }
	if a ~= nil then
		m.x, m.y, m.z = a.x, a.y, a.z
		table.insert(m.areas, a.id)
	end
	table.insert(waiting, { m = m, since = clock(), again = 0 })
end

-- Not from him: the game's small tip. Never VISE::_SHOW_HINT: that one covers the screen and takes the buttons.
local function hint(text: string, seconds: number?)
	local ok, id, why = pcall(V.gameui.notice, "tip", "", text, nil, seconds or 5)
	if not ok or type(id) ~= "number" then
		log_once("no tip: " .. tostring(if ok then why else id))
	end
end

local second_pulse: number? = nil
local function shake()
	if STRENGTH[set.shake] == 0 then
		return
	end
	local ok, err = pcall(call, N.set_control_shake, "i32,i32,i32->", 0, 130, STRENGTH[set.shake])
	if not ok then
		log_once("no vibration: " .. tostring(err))
	end
end

local cannot_send = false
local old_ones = true -- there may be messages with a newer one about the same area: see retire()
local function send_next(now: number)
	local w = waiting[1]
	if w == nil or plugin == nil or now < w.again then
		return
	end
	w.again = now + 0.5
	if w.m.hash == 0 then
		w.m.hash = new_hash()
		emit("define", definition(w.m))
	end
	emit("send", string.format("%d %d", w.m.hash, if w.m.line == PLACE then 1 else 0)) -- one sound for all of a tip
end
V.events.on("nearby-secrets:sent", function(answer: any)
	local hash, how = string.match(tostring(answer), "^(%d+) (%a+)$")
	local w = waiting[1]
	if w == nil or w.m.hash ~= tonumber(hash) then
		return
	end
	if how == "ok" then
		table.remove(waiting, 1)
		table.insert(messages, w.m)
		by_hash[w.m.hash] = w.m
		tend_at = 0 -- the game has made a reminder of its own of it
		old_ones = true
		keep_messages()
		if string.find(w.m.line, "^welcome") then
			greeted = true
			keep("greeted", "yes")
		end
		if waiting[1] ~= nil then
			waiting[1].again = clock() + 0.2 -- each takes the game a moment
		end
		if w.m.line ~= PLACE then
			shake()
			second_pulse = clock() + 0.28
		end
	elseif how == "twice" then
		w.m.hash = 0 -- the save has this number already: the next one
	elseif how == "failed" or clock() - w.since > 60 then
		local shown = how == "failed" and not is_welcome(w.m)
		if shown then
			table.insert(to_show, text_of(w.m.line))
			show_at = math.max(show_at, clock() + (if cannot_send then 0 else 6)) -- after the hint below
		end
		repeat -- and the places that came with it
			for _, id in (table.remove(waiting, 1) :: any).m.areas do
				told[id] = if shown then told[id] else nil -- he may try again when the player comes back
			end
		until waiting[1] == nil or waiting[1].m.line ~= PLACE
		log("a message was dropped: " .. how)
		if how == "failed" and not cannot_send then
			cannot_send = true
			hint(words.cannot)
		end
	end
end)
V.events.on("nearby-secrets:off", function(why: any)
	why_not = tostring(why)
end)
V.events.on("nearby-secrets:ready", function(version: any)
	if plugin == nil then
		plugin = tostring(version)
	end
end)

-- Where the player is -----------------------------------------------------------------------------

local pace = 0 -- metres a second, from one look to the next
local has_pos = false
local looked_at = 0
local on_wheels = false
local ped: any = nil

local function look_at_player(now: number): boolean
	ped = call(N.player_ped_id, "->h")
	if not vise.native.handle_valid(ped) then
		has_pos = false
		return false
	end
	local x, y, z = call(N.get_entity_coords, "h,b->v3", ped, false)
	if type(x) ~= "number" or x ~= x or (x == 0 and y == 0) then
		has_pos = false
		return false
	end
	local dt = now - looked_at
	pace = if has_pos and dt > 0 and dt < 3 then math.sqrt((x - px) ^ 2 + (y - py) ^ 2) / dt else 0
	px, py, pz, has_pos, looked_at = x, y, z, true, now
	on_wheels = call(N.is_ped_in_any_vehicle, "h,b,b,b->b", ped, false, false, false) == true
	return true
end

-- Not a moment for messages: cutscenes, a black screen, missions, the police. The reason goes to the log.
local last_timer, timer_at = -1, 0
local function game_runs(now: number): boolean -- its timer stands still in the pause menu
	local timer = call(N.get_game_timer, "->i32")
	if timer ~= last_timer then
		last_timer, timer_at = timer, now
	end
	return now - timer_at < 0.3
end
local function is_playing(): boolean
	return not call(N.is_screen_faded_out, "->b")
		and (call(N.is_gameplay_cam_rendering, "->b") == true or call(N.is_cinematic_cam_rendering, "->b") == true)
end
local function busy_with(): string?
	if not is_playing() then
		return "a cutscene"
	end
	local ok, busy = pcall(V.story.is_mission_active)
	if ok and busy == true then
		return "a mission"
	end
	local ok2, stars = pcall(call, N.get_player_wanted_level, "h->i32", ped)
	return if ok2 and type(stars) == "number" and stars > 0 then "the police" else nil
end
local quiet_for: string? = nil
local function player_is_free(): boolean
	local reason = busy_with()
	if reason ~= quiet_for then
		quiet_for = reason
		log(if reason ~= nil then "keeps quiet: " .. reason else "may write again")
	end
	return reason == nil
end

local function near(a: any, reach: number): boolean
	local dx, dy = a.x - px, a.y - py
	return dx < reach and dx > -reach and dy < reach and dy > -reach and dx * dx + dy * dy < reach * reach
		and (a.z == 0 or math.abs(a.z - pz) < TOO_HIGH)
end

local function room_of_player(): number
	local ok, room = pcall(call, N.get_interior_from_entity, "h->i32", ped)
	return if ok and type(room) == "number" and room > 0 then room else 0
end
local function room_at(x: number, y: number, z: number): number
	local ok, room = pcall(call, N.get_interior_at_coords, "v3->i32", x, y, z + 0.5)
	if not ok or type(room) ~= "number" or room <= 0 then
		return 0
	end
	local ok2, valid = pcall(call, N.is_valid_interior, "i32->b", room)
	return if ok2 and valid == true then room else 0
end

-- Is it there now? --------------------------------------------------------------------------------

local wanted: { [number]: boolean } = {} -- nodes of the story that are open: a car on Randy's list is one
local function read_story()
	pcall(V.story.flow_refresh)
	local ok, n = pcall(V.story.flow_active_count)
	if not ok or type(n) ~= "number" then
		return
	end
	table.clear(wanted)
	for i = 0, n - 1 do
		local ok2, node = pcall(V.story.flow_active_node, i)
		if ok2 and type(node) == "number" then
			wanted[node] = true
		end
	end
end
local function is_wanted(p: Place): boolean
	for _, node in p.nodes do
		if wanted[node] then
			return true
		end
	end
	return false
end

-- The game's own list of places: what is not open yet in the story, and what the player has discovered and sees on the map.
-- Without a type (0) the native gives the closest place of any type.
local function location_at(p: Place, reach: number): number
	if p.loc ~= 0 then
		return p.loc
	end
	-- Some are known without a height: next to them it is the player's, else that of the coast.
	local close = math.abs(p.x - px) < 200 and math.abs(p.y - py) < 200
	local ok, loc = pcall(call, N.find_closest_location, "v3,f32,i32->u32", p.x, p.y, if p.z ~= 0 then p.z elseif close then pz else 5, reach, 0)
	loc = if ok and type(loc) == "number" then loc else 0
	if p.z ~= 0 or close then
		p.loc = loc
	end
	return loc
end
local function is_so(native: string, loc: number): boolean
	local ok, yes = pcall(call, native, "u32->b", loc)
	return ok and yes == true
end
local function state_of(p: Place): string -- of a gang's place or a lab
	-- Kitty Litter labs never get on the map: the game puts a burnt building in the place of a destroyed one.
	if p.burnt ~= "" then
		local ok, burnt = pcall(call, N.is_ipl_active, "u64->b", p.burnt)
		if ok and burnt == true then
			return "destroyed"
		end
	end
	local loc = location_at(p, 60)
	local state = if loc == 0 then "not in the game's list" elseif is_so(N.is_unavailable_location, loc) then "not open yet"
		elseif is_so(N.is_discovered_location, loc) then "known" else "open"
	if math.abs(p.x - px) < 200 and math.abs(p.y - py) < 200 then
		log_once(string.format("%s%s is place %08X: %s", p.kind, p.id, loc, state))
	end
	return state
end
-- A hideout or a lab the player still has to find is all he is told of, not what lies in it; and one that is on the map
-- needs no tip. With hideouts switched off he speaks of the goods as of any others.
function covered(p: Place): boolean
	if p.base == nil then
		return false
	elseif found[p.base.id] then
		return true
	end
	local state = state_of(p.base)
	return state ~= "not in the game's list" and (state ~= "open" or p.base.group.level ~= "off")
end
-- Shops to rob are on the map anyway, and so is what lies in them.
local ROBBED: { [number]: boolean } = {}
for _, name in { "bank", "loan", "pawn", "jewelry" } do
	ROBBED[vise.joaat(name)] = true
end
local function is_open_to_player(p: Place): boolean
	local loc = location_at(p, 30)
	if loc == 0 then
		return true
	end
	if is_so(N.is_unavailable_location, loc) then
		log_once(string.format("%s%s is in place %08X: not open yet", p.kind, p.id, loc))
		return false
	end
	if p.kind == "w" then
		return true
	end
	local ok, sort = pcall(call, N.get_location_attribute, "u32,u32->u32", loc, vise.joaat("subtype"))
	return not (ok and ROBBED[sort] == true)
end

local function count_of(native: string, key: number): number?
	local ok, n = pcall(call, native, "u32,u32->i32", key, 0)
	return if ok and type(n) == "number" then n else nil
end
local function game_has_it(p: Place): boolean -- the player took it before: the game says so itself
	if p.key ~= 0 then
		local ok, n = pcall(call, N.collectable_get_num_found, "u32->i32", p.key)
		return ok and type(n) == "number" and n > 0
	elseif p.kind == "g" or p.kind == "l" then
		local state = state_of(p)
		return state == "known" or state == "destroyed"
	elseif COUNTED[p.kind] ~= nil then
		local have, all = count_of(N.category_get_num_found, COUNTED[p.kind]), count_of(N.category_get_count, COUNTED[p.kind])
		return have ~= nil and all ~= nil and all > 0 and have >= all
	end
	return false
end

-- What an interior holds depends on the sets the game has switched on in this one; the story changes them.
local function is_set_on(room: number, t: Thing): boolean
	if t.set == 0 then
		return true
	end
	local ok, on = pcall(call, N.is_interior_entity_set_active, "i32,u32->b", room, t.set)
	return ok and on == true
end
local missing: { [string]: boolean } = {}
local function is_there(p: Place): boolean
	local there = true
	if p.kind == "v" then
		there = is_wanted(p)
	elseif p.kind == "g" or p.kind == "l" then
		there = state_of(p) == "open"
	elseif (p.kind == "t" or p.kind == "o" or p.kind == "w") and not is_open_to_player(p) then
		there = false
	elseif p.kind == "t" then
		local room = room_at(p.x, p.y, p.z)
		there = false
		for _, t in p.things do
			there = there or room ~= 0 and is_set_on(room, t)
		end
		if not there and not missing[p.id] and math.abs(p.x - px) < 200 and math.abs(p.y - py) < 200 then
			missing[p.id] = true
			log(string.format("%s%s (%.0f %.0f %.0f): %s", p.kind, p.id, p.x, p.y, p.z, if room == 0 then "no building now" else "the building has other things now"))
		end
	end
	return there
end

-- The circles on the map ----------------------------------------------------------------------------

type Blip = { id: number, x: number, y: number } -- and where the game says it is
local blips: { [string]: Blip } = {} -- the circles, by area
local pins: { [string]: Blip } = {} -- the mark in the middle of each circle
local leaving: { number } = {} -- the game only removes one while the script that made it runs: tried until it does

local function take_away()
	for i = #leaving, 1, -1 do
		local b = buffer.create(4)
		buffer.writei32(b, 0, leaving[i])
		if pcall(call, N.remove_blip, "buf->", b) and buffer.readi32(b, 0) == 0 then
			table.remove(leaving, i)
		end
	end
end
local function where(id: number): (number, number)
	local ok, x, y = pcall(call, N.get_blip_coords, "i32->v3", id)
	if ok and type(x) == "number" and type(y) == "number" then
		return x, y
	end
	return 0, 0
end
-- Loading a save takes everything of ours off the map, and the game may give the number to a mark of its own.
local function still_ours(b: Blip): boolean
	local x, y = where(b.id)
	return (x ~= 0 or y ~= 0) and (b.x == 0 and b.y == 0 or math.abs(x - b.x) + math.abs(y - b.y) < 1)
end
local function drawn(what: string, a: Area, look: number, ok: boolean, id: any): Blip?
	if not ok or type(id) ~= "number" or id == 0 then
		log_once("no " .. what .. " on the map: " .. tostring(id))
		return nil
	end
	pcall(call, N.blip_add_modifier, "i32,u32->b", id, look)
	pcall(call, N.blip_set_text_by_hash, "i32,u32->", id, label(name_of({ a })))
	local x, y = where(id)
	return { id = id, x = x, y = y }
end
local function drop(from: { [string]: Blip }, id: string)
	local b = from[id]
	from[id] = nil
	if b ~= nil and still_ours(b) then
		table.insert(leaving, b.id)
	end
end
-- The magnifying glass of a circle goes when the player is far or inside, so there is a mark of the same style in its
-- middle: at any distance, on the edge of the minimap when it is outside. Where both show, one covers the other.
local function keep_pin(a: Area)
	if pins[a.id] ~= nil and not still_ours(pins[a.id]) then
		pins[a.id] = nil
	end
	if pins[a.id] == nil then
		pins[a.id] = drawn("mark", a, EDGE, pcall(call, N.blip_add_for_coords, "u32,v3->i32", AREA_STYLE, a.x, a.y, a.z)) :: any
	end
end
function draw(a: Area): boolean
	blips[a.id] = drawn("circle", a, FAR, pcall(call, N.blip_add_for_radius, "u32,v3,f32,b->i32", AREA_STYLE, a.x, a.y, a.z, RADIUS, false)) :: any
	keep_pin(a)
	return blips[a.id] ~= nil
end
function erase(id: string)
	drop(blips, id)
	drop(pins, id)
	marks[id] = nil
end
local hidden = false -- a loading screen or a cutscene: what was drawn before it is drawn again after it
local function rename_circles() -- what is left in them has changed, or the language
	for id in marks do
		for _, b in { blips[id] or false, pins[id] or false } do
			if b and area_by_id[id] ~= nil and still_ours(b :: any) then
				pcall(call, N.blip_set_text_by_hash, "i32,u32->", (b :: any).id, label(name_of({ area_by_id[id] })))
			end
		end
	end
end
local function keep_circles()
	if not is_playing() then
		hidden = true
		return
	end
	local again = 0
	for id in marks do
		local a = area_by_id[id]
		if a == nil then
			erase(id)
		else
			if blips[id] ~= nil and (hidden or not still_ours(blips[id])) then
				drop(blips, id)
				drop(pins, id)
			end
			if blips[id] == nil then
				again += if draw(a) then 1 else 0
			else
				keep_pin(a)
			end
		end
	end
	hidden = false
	if again > 0 then
		log("circles drawn again: " .. again)
	end
end

-- Tips ------------------------------------------------------------------------------------------------

local last: { Area } = {} -- what the last tip was about
for i = #messages, 1, -1 do -- also after a restart
	for _, id in messages[i].areas do
		table.insert(last, 1, area_by_id[id] :: any)
	end
	if #last > 0 and messages[i].line ~= PLACE then
		break
	end
end
local last_at = -math.huge

local function mark(about: { Area }): boolean
	local n = 0
	for _, a in about do
		if not marks[a.id] and unfinished(a) then
			marks[a.id] = true
			if draw(a) then
				n += 1
			end
		end
	end
	if n > 0 then
		keep_ids("marks", marks)
		tell_marks()
		log("marked " .. n)
	end
	return n > 0
end
local function next_to_mark(): Area? -- of the last tip: the closest one that is not on the map yet
	local best: Area?, d = nil, math.huge
	for _, a in last do
		local off = math.sqrt((a.x - px) ^ 2 + (a.y - py) ^ 2)
		if off < d and #open_places(a) > 0 and not marks[a.id] then
			best, d = a, off
		end
	end
	return best
end
local function can_mark(): boolean
	return next_to_mark() ~= nil
end
local function mark_last(): boolean
	local a = next_to_mark()
	return a ~= nil and mark({ a })
end
local function unmark(ids: { string })
	for _, id in ids do
		erase(id)
	end
	take_away()
	keep_ids("marks", marks)
	tell_marks()
end
local function clear_marks()
	local ids = {}
	for id in marks do
		table.insert(ids, id)
	end
	unmark(ids)
end

local ask_menu: () -> ()
V.events.on("nearby-secrets:chosen", function(what: any)
	local hash, on = string.match(tostring(what), "^(%d+) ([01])$")
	local m = by_hash[tonumber(hash) or 0]
	if m == nil then
		return
	end
	if is_welcome(m) then
		emit("pick", string.format("%d 0", m.hash))
		ask_menu()
		return
	end
	log(string.format("chosen in the phone: %s %s", table.concat(m.areas, " "), if on == "1" then "on" else "off"))
	if on == "0" then
		unmark(m.areas)
		return
	end
	local about = {}
	for _, id in m.areas do
		if area_by_id[id] ~= nil then
			table.insert(about, area_by_id[id])
		end
	end
	if not mark(about) then
		tell_marks() -- nothing new on the map: the phone must not show it as chosen
		if #about > 0 and not is_marked(m) then
			hint(words.done)
		end
	end
end)

local function define_about(a: Area) -- its messages say that it is done
	for _, m in messages do
		if table.find(m.areas, a.id) ~= nil then
			emit("define", definition(m))
		end
	end
end
-- What was done with without the mod seeing it, in the places on the map: looked at when the game has just been loaded.
local marks_checked = false
local function check_marks()
	if not is_playing() then
		marks_checked = false
		return
	elseif marks_checked then
		return
	end
	marks_checked = true
	local done = {}
	for id in marks do
		local a = area_by_id[id]
		if a ~= nil then
			for _, p in a.places do
				if not found[p.id] and game_has_it(p) then
					found[p.id] = true
					log("was done before: " .. p.kind .. p.id)
				end
			end
			if not unfinished(a) then
				table.insert(done, id)
			end
		end
	end
	keep_ids("found", found)
	if #done > 0 then
		unmark(done)
	end
	if plugin ~= nil then
		define_all() -- the game says what it knows of a place only now
	end
	rename_circles()
end
local function mark_found(p: Place, how: string)
	found[p.id] = true
	if p.kind ~= "c" then
		keep_ids("found", found)
	end
	log(string.format("%s %s%s", how, p.kind, p.id))
	local a: Area = p.area
	if not marks[a.id] then
		return -- he only speaks up about what the player set out for
	end
	local left = 0
	for _, q in open_places(a) do
		left += if not game_has_it(q) and is_there(q) then 1 else 0
	end
	if left > 0 then
		-- One more, two more, several more. The place comes along: it is still on the map.
		write("found_here" .. math.min(left, 3), a)
		rename_circles()
		define_about(a) -- the places in his messages are named after what is left
		return
	end
	unmark({ a.id })
	write(line_for(if how == "found" then FOUND[p.kind] or how else how))
	define_about(a)
end

local function has_last(): boolean
	for _, a in last do
		if unfinished(a) then
			return true
		end
	end
	return false
end
local function cross_out_last() -- the player says so: he was there, or does not want it
	local ids = {}
	for _, a in last do
		for _, p in a.places do
			found[p.id] = true
		end
		table.insert(ids, a.id)
	end
	keep_ids("found", found)
	unmark(ids)
	for _, a in last do
		define_about(a)
	end
	log("crossed out by hand: " .. table.concat(ids, " "))
	hint(words.crossed)
end
local function start_over() -- as on the first day: nothing found, no conversation, and he writes his first text again
	clear_marks()
	for _, t in { found, told, messages, by_hash, waiting } :: { any } do
		table.clear(t)
	end
	last, last_at, random_from, greeted = {}, -math.huge, 0, false
	keep_ids("found", found)
	keep_messages()
	for _, key in { "told", "greeted" } do
		keep(key, "")
	end
	emit("forget", "") -- what the plugin has no words for, it deletes: see tend()
	define_all()
	tended, tend_at = false, 0
	for _, a in areas do
		a.inside = false
	end
	log("started over")
end

local rare_at = -math.huge -- when he last wrote about something set to "Less Often"
local function tip(line: string, about: { Area }, clock_now: number, now: number)
	for _, a in about do
		a.due = false
		told[a.id] = clock_now
	end
	keep_told(clock_now)
	last, last_at = about, now
	local names = {}
	for i, a in about do
		write(if i == 1 then line else PLACE, a)
		table.insert(names, a.id)
	end
	log(string.format("tip %s about %s, %.0f km/h", line, table.concat(names, " "), pace * 3.6))
end

-- What he may write about here. What the player had before him is noted on the way.
local function news(a: Area, rare: boolean): { Place }
	local out = {}
	for _, p in open_places(a) do
		if game_has_it(p) then
			found[p.id] = true
			keep_ids("found", found)
		elseif not (rare and p.group.level == "less") and is_there(p) then
			table.insert(out, p)
		end
	end
	return out
end
-- One line about all of these; the first kind in FIRST gives the words, and `far` those for a place that is not near.
local function line_about(list: { Place }, far: string): string
	local kinds: { [string]: boolean } = {}
	local kind = ""
	for _, p in list do
		kinds[p.kind] = true
	end
	-- Two more kinds at most, in their order: the game takes 255 bytes.
	local more, names = "", {}
	for i = 1, #FIRST do
		local one = string.sub(FIRST, i, i)
		if kinds[one] and not names[words.kinds[one]] then
			names[words.kinds[one]] = true
			if kind == "" then
				kind = one
			elseif #more < 2 then
				more ..= one
			end
		end
	end
	if #list == 1 and list[1].code ~= "" then
		return line_for(far .. "safe") .. "=" .. list[1].code
	end
	if more == "" and #list > 1 then
		more = kind
	end
	return line_for(far .. kind) .. (if more ~= "" then "+" .. more else "")
end

local function speak(now: number)
	local clock_now = game_seconds()
	local rare = now - rare_at < CONFIG.less_often
	local about: { { a: Area, first: number, off: number, list: { Place } } } = {}
	-- The areas the player has entered, and then those next to them, so that one text covers a crowded block.
	for round = 1, 2 do
		for _, a in areas do
			local here = if round == 1 then a.due else #about > 0 and not a.inside and near(a, RADIUS + CONFIG.neighbours)
			if here and not told_lately(a, clock_now) then
				local first, list = math.huge, news(a, rare)
				for _, p in list do
					first = math.min(first, string.find(FIRST, p.kind, 1, true) :: number)
				end
				if #list > 0 then
					table.insert(about, { a = a, first = first, off = math.sqrt((a.x - px) ^ 2 + (a.y - py) ^ 2), list = list })
				end
			end
		end
	end
	if #about == 0 then -- nothing there now; looked at again while he is inside
		return
	end
	table.sort(about, function(one, other) -- the place under the text is that of its words
		return if one.first ~= other.first then one.first < other.first else one.off < other.off
	end)
	local list, all = {}, {} :: { Place }
	for i = 1, math.min(#about, CONFIG.most) do -- what is left over gets a text of its own
		table.insert(list, about[i].a)
		table.move(about[i].list, 1, #about[i].list, #all + 1, all)
	end
	if group_of[string.sub(FIRST, about[1].first, about[1].first)].level == "less" then
		rare_at = now
	end
	tip(line_about(all, ""), list, clock_now, now)
end

-- Now and then a place from anywhere on the map. The kind is drawn first, else it would be a trading card nearly always.
local function count_random_from(clock_now: number)
	random_from = clock_now
	keep("random_from", clock_now)
end
local function random_is_due(): boolean
	local clock_now = game_seconds()
	if clock_now > 0 and (random_from == 0 or clock_now < random_from) then -- the first time, or an older save was loaded
		count_random_from(clock_now)
	end
	return clock_now - random_from >= HOURS[set.random] * 3600
end
local random_rest = 0 -- not before: nothing was found a moment ago
local function speak_at_random(now: number)
	local clock_now = game_seconds()
	local by_group: { { Area } } = {}
	local list_of: { [any]: { Area } } = {}
	for _, a in areas do -- once for all groups: once for each comes close to VISE's limit of steps
		if not marks[a.id] and not told_lately(a, clock_now) and math.sqrt((a.x - px) ^ 2 + (a.y - py) ^ 2) > NOT_NEAR then
			for _, p in open_places(a) do
				local list = list_of[p.group]
				if list == nil then
					list = {}
					list_of[p.group] = list
					table.insert(by_group, list)
				end
				if list[#list] ~= a then
					table.insert(list, a)
				end
			end
		end
	end
	while #by_group > 0 do
		local list = table.remove(by_group, math.random(#by_group)) :: { Area }
		for _ = 1, math.min(#list, 8) do -- the game is asked about a few of them only
			local a = table.remove(list, math.random(#list)) :: Area
			local list_here = news(a, false) -- goods only from a building the game has in memory: no guesses about others
			if #list_here > 0 then
				count_random_from(clock_now)
				tip(line_about(list_here, "far_"), { a }, clock_now, now)
				return
			end
		end
	end
	random_rest = now + 30
	log_once("no random tip: nothing he is sure about")
end

-- The conversation is one, on both phones. The plugin has to know who holds the phone now.
local JASON, LUCIA = vise.joaat("player_jason"), vise.joaat("player_lucia")
local played: number? = nil -- as the plugin has been told
local function look_who_plays()
	local ok, who = pcall(call, N.get_player_character_hash, "i32->u32", 0)
	if plugin ~= nil and ok and who ~= played and (who == JASON or who == LUCIA) then
		if played ~= nil then
			tend_at = 0 -- the other one knows other people, and has reminders of their own
		end
		played = who
		emit("who", if who == LUCIA then "1" else "0")
	end
end
local function greet(now: number) -- once. It also shows that he can write at all
	if played ~= nil and tended and not cannot_send and #waiting == 0 and not greeted and player_is_free() then
		last_at = now
		write("welcome1")
	end
end

-- Taken? ----------------------------------------------------------------------------------------------

local function exists(t: Thing): boolean
	for _, own in { true, false } do
		local ok, there = pcall(call, N.does_object_exist_at, "v3,f32,u64,b->b", t.x, t.y, t.z, 0.6, t.model, own)
		if ok and there == true then
			return true
		end
	end
	return false
end
local function off_by(t: any): number
	return math.sqrt((t.x - px) ^ 2 + (t.y - py) ^ 2 + (t.z - pz) ^ 2)
end
-- Something to sell is found when it was seen lying there and is gone with the player right at it, in the same room. If
-- the player has stood there for a while and there was nothing, somebody was faster.
local function look_at_things(p: Place, room: number)
	if on_wheels or math.abs(p.z - pz) > 15 then
		return
	end
	local own = if p.kind == "t" then room_at(p.x, p.y, p.z) else 0
	if own ~= room then
		return
	end
	local any, close = false, false
	for _, t in p.things do
		local d = off_by(t)
		if d < 6 and (own == 0 or is_set_on(own, t)) then
			if exists(t) then
				t.seen, t.gone, any = true, 0, true
				if not sees then
					sees = true
					keep("sees", true)
				end
			elseif t.seen then
				t.gone += 1
				any = true
				if t.gone >= 2 and d < 4 then
					mark_found(p, "found")
					return
				end
			end
		end
		close = close or d < 4
	end
	local ready = own == 0
	if not ready then
		local ok, is = pcall(call, N.is_interior_ready, "i32->b", own)
		ready = ok and is == true
	end
	p.empty = if close and not any and ready then p.empty + 1 else 0
	if p.empty >= 5 / STEP then
		p.empty = 0
		if sees then
			mark_found(p, "empty")
		else
			log_once(string.format("nothing at %s%s, but no thing was ever seen: not crossed out", p.kind, p.id))
		end
	end
end

local counts: { [string]: number } = {}
local function look_at_counts()
	for kind, key in COUNTED do
		local n = count_of(N.category_get_num_found, key)
		if n ~= nil then
			local before = counts[kind]
			counts[kind] = n
			if before ~= nil and n == before + 1 then
				local best: Place?, d = nil, 15
				for _, p in places do
					if p.kind == kind and not found[p.id] and off_by(p) < d then
						best, d = p, off_by(p)
					end
				end
				if best ~= nil then
					mark_found(best, "found")
				end
			end
		end
	end
end

-- Cars of Randy's list -------------------------------------------------------------------------------

local function same(a: any, b: string): boolean
	return type(a) == "string" and string.upper(a) == string.upper(b)
end
local function car_of_player(): string? -- its model
	if not on_wheels then
		return nil
	end
	local ok, car = pcall(call, N.get_vehicle_ped_is_using, "h,b->h", ped, false)
	if not ok or not vise.native.handle_valid(car) then
		return nil
	end
	local ok2, model = pcall(call, N.get_entity_model, "h->u64", car)
	return if ok2 then model else nil
end
local stood: { [string]: { number } } = {} -- where each was a moment ago: he only writes about one that is parked
local function look_for_cars(now: number, mine: string?)
	for i, car in PLACES.cars do
		local model, node = car[1], car[2]
		local id = string.format("~c%02d", i)
		local a = area_by_id[id]
		if a ~= nil and (same(mine, model) or not near(a, 400)) then
			local p = a.places[1]
			if same(mine, model) and not found[p.id] then
				mark_found(p, "found")
			elseif marks[id] then
				unmark({ id })
			end
			area_by_id[id] = nil
			for _, m in messages do
				if m.areas[1] == id then -- the car is gone, and so is the place in the message
					emit("define", definition(m))
				end
			end
		elseif a == nil and wanted[node] and group_of.c.level ~= "off" and (plugin ~= nil or screen) and not same(mine, model) then
			local ok, h = pcall(call, N.get_closest_vehicle, "v3,f32,u64,i32->h", px, py, pz, RADIUS, model, 0)
			local x, y, z
			if ok and vise.native.handle_valid(h) then
				local ok2, model2 = pcall(call, N.get_entity_model, "h->u64", h)
				if ok2 and same(model2, model) then
					x, y, z = call(N.get_entity_coords, "h,b->v3", h, false)
				end
			end
			local before = stood[id]
			stood[id] = if x ~= nil then { x, y } else nil :: any
			local clock_now = game_seconds()
			if x ~= nil and before ~= nil and math.abs(x - before[1]) + math.abs(y - before[2]) < 0.3
				and now - last_at >= CONFIG.gap and player_is_free() and not told_lately({ id = id } :: any, clock_now) then
				-- The middle is off the car, by a turn that is always the same for this spot.
				local turn = vise.joaat(string.format("%s%d,%d", model, x // 5, y // 5)) % 3600 / 3600 * 2 * math.pi
				local seen: Area = { id = id, x = x + math.cos(turn) * 25, y = y + math.sin(turn) * 25, z = z, places = {}, inside = true, due = false }
				table.insert(seen.places, { kind = "c", id = id, x = x, y = y, z = z, group = group_of.c, area = seen, things = {}, key = 0, code = "", base = nil, loc = 0, car = model, burnt = "", nodes = {}, empty = 0 })
				found[id] = nil
				area_by_id[id] = seen
				tip(line_for("c"), { seen }, clock_now, now)
			end
		end
	end
end

-- Looking around ----------------------------------------------------------------------------------------

local welcome_x, welcome_y = 0, 0 -- where the place under his first message is
local function phone_is_open(): boolean -- VISE only sees its home screen, not a conversation opened from a notification
	local ok, open = pcall(V.gameui.phone.is_open)
	local ok2, out = pcall(call, N.is_phone_out, "h->b", ped)
	return ok and open == true or ok2 and out == true
end
-- One circle, one place to choose: in the newest message about it. Not while the phone is out: what is on its screen stays
-- as it was when the conversation was opened.
local function retire()
	if not old_ones or plugin == nil or phone_is_open() then
		return
	end
	old_ones = false
	local newer: { [string]: boolean } = {}
	for i = #messages, 1, -1 do
		local m = messages[i]
		local id = m.areas[1]
		if id ~= nil then
			if newer[id] and not m.old then
				m.old = true
				emit("define", definition(m))
			end
			newer[id] = true
		end
	end
end
-- The phone reads the words on the places when it opens the conversation, so how far they are is kept up to date before
-- that: a few at a time, and all of them as the phone comes out.
local next_card, was_open = 0, false
local function keep_distances()
	local open = phone_is_open()
	local all = open and not was_open
	was_open = open
	if plugin == nil or open and not all then
		return
	end
	local ok, is = pcall(call, N.should_use_metric, "->b")
	metric = not ok or is ~= false
	local left = if all then math.huge else 8
	for _ = 1, #messages do
		next_card = next_card % #messages + 1
		local m = messages[next_card]
		local name = called[m.hash]
		if name ~= nil and not m.old then
			name_card(m, name)
			left -= 1
			if left <= 0 then
				break
			end
		end
	end
end
-- The game opens the conversation from the notification only if the character can take the phone out at that moment; if not,
-- the button does nothing. Someone who has just picked a thing up cannot, so on foot a message waits for free hands.
local PATIENCE = 20 -- seconds: then it comes anyway
local busy_at = 0
local function hands_full(now: number): boolean
	local w = waiting[1]
	if w == nil or plugin == nil or w.m.hash ~= 0 or w.m.line == PLACE or on_wheels then
		return false
	end
	local waited = now - w.since
	local ok, can = pcall(call, N.can_take_phone_out, "h,i32,b->b", ped, -1, false)
	if ok and can == false and not phone_is_open() then
		busy_at = now
	end
	-- What was taken may count before the hand has moved, so after a find they have to stay free for a second.
	local free_for = now - math.max(busy_at, w.since)
	local wait = waited < PATIENCE and (busy_at == now or string.find(w.m.line, "^found") ~= nil and free_for < 1)
	if not wait and waited > 1.5 then
		log(string.format("%s waited %.1f s for free hands", w.m.line, waited))
	end
	return wait
end
-- Deletes his messages this script knows nothing of, and keeps him among the phone's reminders. The game makes those anew
-- when a save is loaded, so it is looked at after every black screen and after each message.
local pinned_as = ""
local function tend(now: number)
	if not is_playing() then
		tended, tend_again, tend_at = false, true, now + 1
		return
	end
	if plugin == nil or #waiting > 0 then
		return
	end
	local open = {}
	for _, a in last do
		if unfinished(a) then
			table.insert(open, a)
		end
	end
	local text = name_of(open)
	local as = string.format("%d %d", if set.pin == "on" then 1 else 0, label(if text ~= "" then text else words.quiet, "reminder"))
	if as .. words.name ~= pinned_as then
		pinned_as, tend_again, tend_at = as .. words.name, true, 0
	end
	if now < tend_at or phone_is_open() then
		return
	end
	tend_at = now + 30
	emit("tend", as .. (if tend_again then " 1" else " 0"))
end
V.events.on("nearby-secrets:tended", function(answer: any)
	local deleted, how = string.match(tostring(answer), "^(-?%d+) (%a+)$")
	tended = deleted == "0"
	tend_again = how == "later"
	tend_at = clock() + (if not tended then 0.5 elseif how == "later" then 3 else 300) -- it costs a frame: only when something is new
end)
local story_wait, car_wait = 0, 0
local function look_around(now: number)
	if not look_at_player(now) then
		return
	end

	story_wait -= STEP
	if story_wait <= 0 then
		story_wait = 5
		read_story()
	end
	local mine = car_of_player()
	car_wait -= STEP
	if car_wait <= 0 then
		car_wait = 2
		look_for_cars(now, mine)
	end
	look_at_counts()
	local clock_now = -1
	local any_due = false
	local room = room_of_player()
	for _, a in areas do
		local inside = near(a, RADIUS)
		if inside and not a.inside then -- driving or walking in: the only moment that counts
			if clock_now < 0 then
				clock_now = game_seconds()
			end
			a.due = not told_lately(a, clock_now) and not marks[a.id]
			for _, p in a.places do
				p.empty = 0
				for _, t in p.things do
					t.seen, t.gone = false, 0
				end
			end
		elseif not inside then
			a.due = false
		end
		a.inside = inside
		any_due = any_due or a.due
		if inside then
			for _, p in a.places do
				if not found[p.id] then
					if #p.things > 0 then
						look_at_things(p, room)
					elseif p.key ~= 0 and off_by(p) < (if p.kind == "a" or p.kind == "s" then 90 else 20) and game_has_it(p) then
						mark_found(p, "found") -- art and codes are taken from afar
					elseif (p.kind == "g" or p.kind == "l") and marks[a.id] and game_has_it(p) then
						mark_found(p, "found")
					elseif p.kind == "v" and off_by(p) < 20 and same(mine, p.car) then
						mark_found(p, "found")
					end
				end
			end
		end
	end
	if Menu.is_open() and not is_playing() then -- a cutscene has begun: the menu would hold the controls
		Menu.close()
	end
	if math.abs(px - welcome_x) + math.abs(py - welcome_y) > 30 and not phone_is_open() then
		welcome_x, welcome_y = px, py
		for _, m in messages do
			if is_welcome(m) then
				emit("define", definition(m))
			end
		end
	end
	if plugin == nil and not screen or #waiting > 0 or now - last_at < CONFIG.gap then
		return
	end
	greet(now)
	if any_due and #waiting == 0 and player_is_free() then
		speak(now)
	end
	if #waiting == 0 and now >= random_rest and random_is_due() and player_is_free() then
		speak_at_random(now)
	end
end

-- His menu ----------------------------------------------------------------------------------------------

local ask_menu_at: number? = nil -- asked for: when to look whether it can open
local ask_until, away_at = 0, 0 -- the phone is put away first: how long to wait, and when to ask for it again
local menu_seen = -math.huge -- when it was last open
local define_contact: () -> ()

Menu.setup({
	log = log,
	words = function()
		return words
	end,
	groups = function()
		return GROUPS
	end,
	count = function(g: any): (number, number)
		local left, all = 0, 0
		for _, p in places do
			if p.group == g then
				all += 1
				left += if found[p.id] or game_has_it(p) then 0 else 1
			end
		end
		return left, all
	end,
	set_level = function(g: any, level: string)
		g.level = level
		local on = {}
		for _, o in GROUPS do
			on[o.id] = o.level
		end
		keep("on", on)
		log(g.id .. " " .. level)
		for _, a in areas do
			a.inside = false -- what has just been switched on may be right here
		end
	end,
	settings = function()
		for _, s in SETTINGS do
			s.value = set[s.id]
		end
		return SETTINGS
	end,
	set = function(id: string, value: string)
		set[id] = value
		keep("set", set)
		log(id .. " " .. value)
		if id == "language" then
			pick_language()
			define_contact()
			define_all()
			rename_circles()
		elseif id == "shake" then
			shake()
		end
		tend_at = 0
	end,
	can_mark = can_mark,
	mark = mark_last,
	can_cross = has_last,
	cross = cross_out_last,
	can_clear = function()
		return next(marks) ~= nil
	end,
	clear = clear_marks,
	forget = start_over,
})

local function want_menu()
	if on_wheels and pace > 3 then -- the menu takes the controls
		hint(words.stop_first)
		return
	end
	local ok, err = pcall(Menu.open)
	if not ok then
		log_once("the menu did not open: " .. tostring(err))
	end
end
function ask_menu()
	if Menu.is_open() or clock() - menu_seen < 1 then
		return -- the press that worked in the menu may have reached the phone under it
	end
	ask_menu_at = clock() + 0.4 -- the press that asked for it must not work in it
	ask_until, away_at = clock() + 0.6, 0
end
V.events.on("nearby-secrets:leaving", function() -- the phone is on its way into the pocket
	if ask_menu_at ~= nil and away_at > 0 then
		ask_until = math.max(ask_until, clock() + 4)
	end
end)

-- The phone and the buttons ---------------------------------------------------------------------------------

local contact: number? = nil
local set_up = false
local try_at = 0
local asked = 0

function define_contact() -- under the same number: a new name, not a second row
	local id, why = V.gameui.phone.contact_add(words.name, nil, if picture ~= PICTURE then "0x" .. picture else nil, nil, false, contact)
	if type(id) == "number" then
		contact = id
	else
		log("no contact in the phone: " .. tostring(why))
	end
end

local function set_up_ui(now: number)
	if set_up or now < try_at then
		return
	end
	try_at = now + 5
	if type(V.gameui) ~= "table" or not V.gameui.available() then
		log_once("the game's own screens are not ready yet")
		return
	end
	set_up = true
	try_at = 0
	pick_language()
	local loaded, key, reason = pcall(V.gameui.picture_load, "lib/nearby_secrets/lookout.png", "nearby_secrets_gem")
	if loaded and type(key) == "string" and string.match(key, "^0x%x+$") then
		picture = string.sub(key, 3)
	else
		log("no picture of his own: " .. tostring(if loaded then reason else key))
	end
	define_contact()
	log(string.format("%s: ready, %d places in %d areas, contact %s", VERSION, #places, #areas, tostring(contact ~= nil)))
end
-- What he writes when the phone is out of reach: one text after another, each long enough to be read.
local function show_next(now: number)
	if screen then
		for _, w in waiting do
			if w.m.line ~= PLACE then
				table.insert(to_show, text_of(w.m.line))
			end
		end
		table.clear(waiting)
	end
	if #to_show > 0 and now >= show_at and is_playing() then
		show_at = now + 11
		hint(table.remove(to_show, 1) :: string, 10)
		shake()
		second_pulse = now + 0.28
	end
end

local function ask_plugin(now: number) -- without it he writes on the screen
	if plugin ~= nil or not set_up or now < try_at then
		return
	end
	asked += 1
	try_at = now + (if asked < 6 then 5 else 60) -- it may still be waiting for the game to let it in
	emit("hello", "")
	if plugin ~= nil then
		log("plugin " .. tostring(plugin))
		screen = false
		emit("forget", "") -- what a script before this one has said
		define_all()
	elseif not screen and (why_not ~= nil or asked >= 6) then
		log("he writes on the screen: " .. (why_not or "plugins/nearby-secrets.asi does not answer"))
		screen = true
		table.insert(to_show, 1, words.no_plugin)
	end
end

local called_at = -math.huge
local function poll_contact(now: number)
	local ok, event = false, nil :: any
	if contact ~= nil then
		ok, event = pcall(V.gameui.phone.contact_poll, contact)
	end
	if ok and type(event) == "table" and (event.kind == "call" or event.kind == "select") and now - called_at > 2 then -- one press can be both
		called_at = now
		log("called")
		ask_menu()
	end
	if ask_menu_at == nil then
		return
	end
	if phone_is_open() and now < ask_until then -- under the menu it would take its presses and show its buttons over it
		if away_at == 0 then
			away_at = now
			emit("away", "")
		end
		ask_menu_at = math.max(ask_menu_at, now + 0.2)
	elseif now >= ask_menu_at then
		ask_menu_at = nil
		want_menu()
	end
end

local held = 0
local function poll_buttons(dt: number)
	if #CONFIG.buttons == 0 then
		return
	end
	local down = true
	for _, b in CONFIG.buttons do
		down = down and vise.input.pad_is_down(b)
	end
	local before = held
	held = if down then held + dt else 0
	if down and before < CONFIG.hold_long and held >= CONFIG.hold_long then
		ask_menu()
	elseif not down and before >= CONFIG.hold and before < CONFIG.hold_long then
		if not mark_last() then
			hint(words.nothing)
		end
	end
end

local look_wait, circle_wait = 0, 0
local function tick(dt: number)
	local now = clock()
	set_up_ui(now)
	ask_plugin(now)
	if not game_runs(now) then
		return
	end
	if Menu.is_open() then
		menu_seen = now
	else
		poll_contact(now)
		poll_buttons(dt)
	end
	Menu.tick(dt)
	if second_pulse ~= nil and now >= second_pulse then
		second_pulse = nil
		shake()
	end
	if #leaving > 0 then
		take_away()
	end
	circle_wait += dt
	if circle_wait >= 1 then
		circle_wait = 0
		check_marks()
		keep_circles()
	end
	if not hands_full(now) then
		send_next(now)
	end
	show_next(now)
	look_wait += dt
	if look_wait >= STEP then
		look_wait = 0
		look_who_plays()
		retire()
		tend(now)
		look_around(now)
		keep_distances()
	end
end

vise.on_tick(function(dt: number)
	if not vise.native.available() then
		return
	end
	local ok, err = pcall(tick, dt)
	if not ok then
		log_once("error: " .. tostring(err))
	end
end)

vise.on_unload(function(reason: string)
	if reason ~= "shutdown" then

		for id in table.clone(blips) do
			drop(blips, id)
		end
		for id in table.clone(pins) do
			drop(pins, id)
		end
		take_away()
	end
end)

log("loaded")
