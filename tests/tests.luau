-- Natives of the stand-in ------------------------------------------------------------------------------
native("cam", N_.is_gameplay_cam_rendering, function() return G.cam end)
native("cinema", N_.is_cinematic_cam_rendering, function() return G.cinema end)
native("faded", N_.is_screen_faded_out, function() return G.faded end)
native("clock", N_.get_seconds_since_base_year, function() return math.floor(G.clock) end)
native("coords", N_.get_entity_coords, function(h) if G.cars[h] then local c = G.cars[h] return c.x, c.y, c.z end return G.x, G.y, G.z end)
native("model", N_.get_entity_model, function(h) return G.cars[h].model end)
native("using", N_.get_vehicle_ped_is_using, function() return G.mine or "0x0" end)
native("closest", N_.get_closest_vehicle, function(x, y, z, r, model) for h, c in G.cars do if c.model == model and h ~= G.mine and math.abs(c.x - x) < r and math.abs(c.y - y) < r then return h end end return "0x0" end)
-- Rooms are told apart by the ten metres they stand in.
local function room_id(x, y) return 1000 + math.floor(math.abs(x) / 10) * 1000 + math.floor(math.abs(y) / 10) end
native("room at", N_.get_interior_at_coords, function(x, y, z) return if G.buildings then room_id(x, y) else 0 end)
native("room of", N_.get_interior_from_entity, function() return G.room end)
native("room ok", N_.is_valid_interior, function(r) return r > 0 end)
native("room ready", N_.is_interior_ready, function() return true end)
native("set", N_.is_interior_entity_set_active, function(room, set) assert(set > 0) return G.sets end)
native("object", N_.does_object_exist_at, function(x, y, z, r, model, own) assert(string.match(model, "^0x%x+$")) return own and not G.taken[string.format("%.1f %.1f", x, y)] end)
native("location", N_.find_closest_location, function(x, y, z, reach, type) assert(type == 0) for h, l in G.locs do if math.sqrt((l.x - x) ^ 2 + (l.y - y) ^ 2) < reach then return h end end return 0 end)
native("subtype", N_.get_location_attribute, function(h, what) assert(what == joaat("subtype")) return if G.locs[h].sort then joaat(G.locs[h].sort) else 0 end)
native("known", N_.is_discovered_location, function(h) return G.locs[h].known == true end)
native("locked", N_.is_unavailable_location, function(h) return G.locs[h].locked == true end)
native("text", N_.blip_set_text_by_hash, function(id, h) OUT.blip_names[id] = OUT.texts[h] end)
native("key", N_.collectable_get_num_found, function(k) return if G.keys[k] then 1 else 0 end)
native("have", N_.category_get_num_found, function(k) return G.counts[k] or 3 end)
native("all", N_.category_get_count, function() return 40 end)
native("who", N_.get_player_character_hash, function() return joaat(G.who) end)
native("lang", N_.get_current_language, function() return joaat(G.lang) end)
native("circle", N_.blip_add_for_radius, function(style, x, y, z, r) assert(style == 0xDE4F6F5C) table.insert(OUT.circles, { x, y, z, r }) OUT.on_map[40 + #OUT.circles] = { x, y, z } return 40 + #OUT.circles end)
native("pin", N_.blip_add_for_coords, function(style, x, y, z) assert(style == 0xDE4F6F5C, "another icon than the circle") table.insert(OUT.pins, { x, y }) OUT.on_map[1000 + #OUT.pins] = { x, y, z } return 1000 + #OUT.pins end)
native("far", N_.blip_add_modifier, function() return true end)
native("blip", N_.get_blip_coords, function(id) local b = OUT.on_map[id] if b == nil then return 0, 0, 0 end return b[1], b[2], b[3] end)
native("remove", N_.remove_blip, function(b) local id = buffer.readi32(b, 0) assert(OUT.on_map[id], "removed what is not there") OUT.on_map[id] = nil if id < 1000 then table.insert(OUT.removed, id) end buffer.writei32(b, 0, 0) end)

native("hands", N_.can_take_phone_out, function(h, state, flag) assert(state == -1 and flag == false) return G.busy ~= true end)
native("metric", N_.should_use_metric, function() return G.metric end)
native("phone", N_.is_phone_out, function() if PLUGIN.gone_at and G.now >= PLUGIN.gone_at then G.phone, G.talk, PLUGIN.gone_at = false, false, nil end return G.phone or G.talk == true end)
native("ipl", N_.is_ipl_active, function(h) assert(string.match(h, "^0x%x+$") and #h == 18, h) return G.burnt[h] == true end)
native("timer", N_.get_game_timer, function() return G.timer end)
native("shake", N_.set_control_shake, function(pad, ms, power) OUT.power = power assert(power > 0 and power <= 255 and ms > 0) table.insert(OUT.shakes, G.now) end)
native("wheels", N_.is_ped_in_any_vehicle, function() return G.wheels end)
native("stars", N_.get_player_wanted_level, function() return G.stars end)
native("ped", N_.player_ped_id, function() return G.ped end)

local passed, failed = 0, 0
local fresh
local W = require("nearby_secrets/words")
local DATA = require("nearby_secrets/places")
local R = DATA.radius
local function step(seconds, vx, vy)
	for _ = 1, math.floor(seconds * 30 + 0.5) do
		G.now += 1 / 30
		G.clock += 1 -- half a game minute a second
		if not G.frozen then G.timer += 33 end
		G.x += (vx or 0) / 30
		G.y += (vy or 0) / 30
		on_tick(1 / 30)
	end
end
local function test(name, fn)
	for k, v in { x = 9000, y = 9000, z = 0, wheels = false, cam = true, cinema = false, faded = false, mission = false, stars = 0, room = 0, buildings = true, sets = true, frozen = false, held = {}, lang = "ru", metric = true, busy = false, phone = false, who = "player_jason", taken = {}, locs = {}, keys = {}, counts = {}, nodes = {}, cars = {}, burnt = {} } do G[k] = v end
	G.mine = nil
	for k in store do store[k] = nil end
	for _, k in { "notices", "shakes", "logs", "circles", "removed", "texts", "sent", "hints", "pins", "on_map", "blip_names" } do OUT[k] = {} end
	OUT.contact, OUT.page, events, subs = nil, nil, nil, {}
	G.talk, PLUGIN.away, PLUGIN.slow, PLUGIN.gone_at = false, 0, 0, nil
	PLUGIN.save, PLUGIN.tends, PLUGIN.pinned, PLUGIN.who = {}, 0, nil, nil
	store.edition, store.greeted, store.set = 3, "yes", { random = "off" } -- his first text and the random tips are tested on their own
	PLUGIN.off = nil
	PLUGIN.on, PLUGIN.answer, PLUGIN.defined, PLUGIN.picked, PLUGIN.words = true, "ok", {}, {}, nil
	local ok, err = pcall(fn)
	for _, l in OUT.logs do
		if string.find(l, "error", 1, true) or string.find(l, "could not", 1, true) or string.find(l, "did not open", 1, true) then ok, err = false, l end
	end
	if ok then passed += 1 else failed += 1 print("FAIL " .. name .. ": " .. tostring(err)) end
end
local function start() subs = {} OUT.page = nil LOADED["nearby_secrets/menu"] = nil fresh() end -- a new session

local areas, all = {}, {}
for kind, id, x, y, z, rest in string.gmatch(DATA.data, "([%a@])(....)(%S+) (%S+) ([^; ]+)([^;]*);") do
	local p = { kind = kind, id = id, x = tonumber(x), y = tonumber(y), z = tonumber(z), rest = rest, places = {}, things = {} }
	for m, tx, ty, tz, set in string.gmatch(if kind == "t" or kind == "o" then rest else "", "(%d+),([^,]+),([^,]+),([^,]+),(%x+)") do
		table.insert(p.things, { m = tonumber(m), x = tonumber(tx), y = tonumber(ty), z = tonumber(tz), set = set })
	end
	if kind == "@" then table.insert(areas, p) else p.area = areas[#areas] table.insert(all, p) table.insert(areas[#areas].places, p) end
end
local GROUP = { t = "goods", k = "cards", m = "magazines", u = "sunken", a = "art", s = "waink", g = "hideouts", l = "labs", w = "watches" }
local function only(kind) store.on = {} for _, g in { "goods", "watches", "cars", "cards", "magazines", "sunken", "art", "waink", "hideouts", "labs" } do store.on[g] = "off" end store.on[GROUP[kind]] = "on" end
-- The first area with that many places of that kind and no other place in it.
local function some(kind, count, ok_too) for _, a in areas do local ok = #a.places == count and (ok_too == nil or ok_too(a.places[1])) for _, p in a.places do ok = ok and p.kind == kind end
	for _, b in areas do if ok and b ~= a and math.abs(b.x - a.x) + math.abs(b.y - a.y) < 220 then for _, p in b.places do ok = ok and p.kind ~= kind end end end if ok then return a end end error("no area of " .. kind) end
-- An area of `count` places of that kind, with no other within `space`.
local function alone(kind, count, space, ok_too)
	for _, a in areas do
		local ok = #a.places == count and (ok_too == nil or ok_too(a.places[1]))
		for _, p in a.places do ok = ok and p.kind == kind end
		if ok then
			for _, b in areas do
				if b ~= a and math.abs(b.x - a.x) < space and math.abs(b.y - a.y) < space then ok = false end
			end
		end
		if ok then return a end
	end
	error("no lonely area of " .. kind)
end
local function stand(a, dx) G.x, G.y, G.z = a.x + dx, a.y, a.z end
local function starts(text, lines) for _, l in lines do if text ~= nil and string.sub(text, 1, #l) == l then return true end end return false end
local function call_him() events = { kind = "call" } step(1) end
local TABS = { money = 1, finds = 2, settings = 3 }
local function name(text) return if type(text) == "table" then text[1] else text end
local function row(tab, text) for i, r in OUT.page.tabs[TABS[tab]].rows do if r.label == name(text) then return r, i end end error("no row " .. name(text)) end
local function shows(tab, text) local r = row(tab, text) return r.options[r.index] end
local function has(tab, text) for _, r in OUT.page.tabs[TABS[tab]].rows do if r.label == name(text) then return true end end return false end
-- As the kit does it: a choice goes to its next value, an action acts.
local function press(tab, text)
	OUT.page.tab = TABS[tab] local r, i = row(tab, text) OUT.page:list().selected = i
	if r.kind == "choice" then r.index = r.index % #r.options + 1 r.fn(r.options[r.index], r.index) else assert(not r.disabled) r.fn(OUT.page, r) end
	step(0.1)
end
local function open_menu() events = { kind = "call" } step(1.5) assert(OUT.page, "no menu") end
local function shut() OUT.page = nil step(0.1) end
local KEYED = "kmuas"
local function choose(n, on) deliver("nearby-secrets:chosen", OUT.sent[n] .. (if on then " 1" else " 0")) step(0.1) end
local function newest() return OUT.notices[#OUT.notices] end

test("the data: unique ids, every kind has words, every place is inside its area's circle and can be told as taken", function()
	local ids, kinds = {}, {}
	for _, p in all do
		assert(not ids[p.id], "twice " .. p.id) ids[p.id] = true kinds[p.kind] = true
		assert(math.abs(p.x) < 13000 and math.abs(p.y) < 13000 and math.abs(p.z) < 900, p.id)
		assert(math.sqrt((p.x - p.area.x) ^ 2 + (p.y - p.area.y) ^ 2) < R, "outside " .. p.id)
		assert(string.find("towvkbmuasgl", p.kind, 1, true), "kind " .. p.kind)
		if p.kind == "t" or p.kind == "o" then assert(#p.things > 0) for _, t in p.things do assert(DATA.models[t.m + 1]) end
		elseif string.find(KEYED, p.kind, 1, true) then assert(string.match(p.rest, "^ %x%x%x%x%x%x%x%x$") or string.match(p.rest, "^ %x%x%x%x%x%x%x%x,%d+$"), p.id)
		elseif p.kind == "v" then assert(string.match(p.rest, "^ %x+,%x+"), p.id) end
	end
	assert(#all > 1000 and #DATA.cars == 9)
	for k in table.clone(kinds) do kinds["far_" .. k] = true end
	for _, k in { "c", "found", "found_here", "empty", "welcome", "found_place", "found_car", "found_look", "safe", "far_safe" } do kinds[k] = true end
	for _, l in { W.ru, W.en } do
		local long = #l.again for _, a in l.also_kinds do for _, b in l.also_kinds do long = math.max(long, #string.format(l.also, a .. l.joined .. b)) end end
		for k in kinds do assert(#l[k] > 0, k) for _, line in l[k] do assert(#line + (if string.match(k, "^%a$") or string.match(k, "^far_%a$") then long else 4) <= 255, line)
				assert((string.find(line, "%s", 1, true) ~= nil) == (string.find(k, "safe", 1, true) ~= nil), line) end
			if #k == 1 then assert(l.kinds[k] and l.also_kinds[k]) end end
	end
	local function same(a, b, at)
		for k, v in a do assert(type(v) == type(b[k]), at .. "." .. k) if type(v) == "table" then assert(#v == #b[k], k) same(v, b[k], at .. "." .. k) end end
	end
	same(W.ru, W.en, "ru") same(W.en, W.ru, "en")
end)
test("the garage in Little Cuba with nothing to sell is not among the places", function()
	for _, p in all do assert((p.kind ~= "t" and p.kind ~= "o") or math.abs(p.x + 1102.4) + math.abs(p.y + 37.9) > 20, p.id) end
end)
test("English unless told otherwise, whatever the game speaks", function()
	G.lang = "ru" start() step(0.2) assert(OUT.contact == "Lookout")
	store.set = { language = "ru" } start() step(0.2) assert(OUT.contact == "Наводчик")
	store.set = { language = "auto" } start() step(0.2) assert(OUT.contact == "Наводчик")
	G.lang = "fr" start() step(0.2) assert(OUT.contact == "Lookout")
	store.set = { language = "xx", again = 5 } start() step(0.2) assert(OUT.contact == "Lookout", "a broken save file")
end)
test("he introduces himself once for both, before anything else, and not in a mission", function()
	store.greeted = nil G.mission = true local a = alone("t", 1, 300) start() stand(a, 60) step(5) assert(#OUT.notices == 0)
	G.mission = false step(2) assert(#OUT.notices == 1 and OUT.notices[1] == W.en.welcome[1] and PLUGIN.defined[OUT.sent[1]].card == W.en.card_menu)
	step(15) assert(#OUT.notices == 2 and starts(OUT.notices[2], W.en.t), "no tip after it") stand(a, 400)
	start() step(30) assert(#OUT.notices == 2, "again after a restart")
	G.who = "player_lucia" step(30) assert(#OUT.notices == 2, "to the other one too") start() step(30) assert(#OUT.notices == 2)
end)
test("he cannot send: says so once and does not go on trying", function()
	store.greeted = nil PLUGIN.answer = "failed" start() step(60) assert(#OUT.hints == 1 and OUT.hints[1] == W.en.cannot and store.greeted == nil)
end)
for _, how in { { "on foot", false, 3 }, { "driving", true, 25 } } do
	test("one message on entering, the same distance " .. how[1], function()
		local a = alone("t", 1, 300) start() G.wheels = how[2] stand(a, -R - 60)
		while #OUT.notices == 0 and G.x < a.x do step(0.1, how[3]) end
		local d = a.x - G.x assert(#OUT.notices == 1 and d <= R and d > R - how[3] * 1.1 - 1, d)
		assert(starts(OUT.notices[1], W.en.t)) step(1) assert(#OUT.shakes == 2)
		local m = PLUGIN.defined[OUT.sent[1]] assert(m.card == W.en.kinds.t and math.abs(m.x - a.x) < 1.3 and math.abs(m.y - a.y) < 0.01 and m.on == "0")
		step(60) assert(#OUT.notices == 1 and #OUT.shakes == 2, "said again while inside")
	end)
end
test("one conversation for both: numbers go on, a place chosen by one is chosen for the other", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) choose(1, true) local h = OUT.sent[1] assert(PLUGIN.who == "0")
	G.who = "player_lucia" local tends = PLUGIN.tends step(2) assert(PLUGIN.who == "1" and PLUGIN.tends > tends and PLUGIN.picked[h] and #OUT.circles == 1)
	choose(1, false) stand(a, 300) step(1) G.clock += 13 * 3600 stand(a, 60) step(15) assert(OUT.sent[2] == h + 1 and #OUT.notices == 2)
	G.who = "nobody" step(1) assert(PLUGIN.who == "1")
end)
test("the conversations of the first build are forgotten; finds, circles and settings are not", function()
	local a = alone("t", 1, 300) store.greeted = "lj" store.marks, store.on = a.id, { magazines = "off" } store.messages = "1474822157 welcome1 - 0.00 0.00 0.00;1474297878 t1 " .. a.id .. " 1.00 2.00 3.00;" store.serial = 23
	start() step(3) assert(PLUGIN.defined[1474822157] == nil and PLUGIN.defined[1474297878] == nil and #OUT.notices == 1 and OUT.notices[1] == W.en.welcome[1] and store.greeted == "yes")
	assert(store.marks == a.id and #OUT.circles == 1 and store.on.magazines == "off" and OUT.sent[1] == 0x57F00000 + 24)
end)
test("again only after 12 game hours, and only on coming back", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) assert(#OUT.notices == 1)
	stand(a, 300) step(1) stand(a, 60) step(20) assert(#OUT.notices == 1, "too early")
	G.clock += 13 * 3600 step(20) assert(#OUT.notices == 1, "without leaving")
	stand(a, 300) step(1) stand(a, 60) step(2) assert(#OUT.notices == 2, "not again")
end)
test("a restart or an older save does not repeat it, and old messages keep their words and place", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) local h = OUT.sent[1] local text = PLUGIN.defined[h].text PLUGIN.defined = {}
	start() step(20) assert(#OUT.notices == 1 and PLUGIN.defined[h].text == text and PLUGIN.defined[h].card)
	G.clock -= 3 * 3600 start() step(20) assert(#OUT.notices == 1)
end)
test("quiet in missions, cutscenes, on a black screen, with the police and in the pause menu; then he writes", function()
	local a = alone("t", 1, 300)
	for k, v in { mission = true, cam = false, faded = true, stars = 2, frozen = true } do
		local was = G[k] stand(a, 300) start() step(1) G[k] = v step(0.5) stand(a, 50) step(3) assert(#OUT.notices == 0, k) G[k] = was
	end
	step(3) assert(#OUT.notices == 1)
end)
test("choosing the place in the message: a circle that holds it, the same every time; again: gone", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) assert(#OUT.circles == 0) choose(1, true)
	assert(#OUT.circles == 1 and #OUT.notices == 1 and PLUGIN.picked[OUT.sent[1]])
	local c = OUT.circles[1] assert(c[4] == R and math.sqrt((c[1] - a.places[1].x) ^ 2 + (c[2] - a.places[1].y) ^ 2) < R)
	assert(math.abs(c[1] - a.places[1].x) + math.abs(c[2] - a.places[1].y) > 5, "in the middle")
	start() step(4) assert(#OUT.circles == 2 and OUT.circles[2][1] == c[1] and OUT.circles[2][2] == c[2] and PLUGIN.defined[OUT.sent[1]].on == "1", "not kept")
	table.clear(OUT.on_map) step(3) assert(#OUT.circles == 3, "not drawn again after a load")
	choose(1, false) assert(#OUT.removed == 1 and store.marks == "" and not PLUGIN.picked[OUT.sent[1]])
end)
local function on_map() local circles, pins = 0, 0 for id in OUT.on_map do if id < 1000 then circles += 1 else pins += 1 end end return circles, pins end
test("a circle has one mark in its middle: far away, near and inside", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) choose(1, true) step(2) local c, p = on_map() assert(c == 1 and p == 1 and OUT.pins[1][1] == OUT.circles[1][1] and OUT.pins[1][2] == OUT.circles[1][2])
	for _, d in { 900, 140, 60, 0, 200, 3000 } do stand(a, d) step(3) c, p = on_map() assert(c == 1 and p == 1, d) end assert(#OUT.pins == 1 and #OUT.circles == 1, "drawn over and over")
	start() step(2) table.clear(OUT.on_map) step(2) c, p = on_map() assert(c == 1 and p == 1, "after a restart")
	choose(1, false) step(1) c, p = on_map() assert(c == 0 and p == 0) choose(1, true) c, p = on_map() assert(c == 1 and p == 1, "not at once")
end)
test("circles wait for the loading screen to end, and are drawn again after one", function()
	local a = alone("t", 1, 300) store.marks = a.id G.cam = false start() step(5) assert(#OUT.circles == 0) G.cam = true step(2) assert(#OUT.circles == 1)
	G.faded = true step(3) G.faded = false step(2) local c = on_map() assert(#OUT.circles == 2 and c == 1)
end)
test("a number the game gave to a mark of its own is not touched", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) choose(1, true) step(2) OUT.on_map[41] = { 5, 5, 5 } step(2) assert(#OUT.circles == 2 and OUT.on_map[41] and #OUT.removed == 0)
	choose(1, false) step(1) assert(OUT.on_map[41] and OUT.on_map[42] == nil)
end)
test("the buttons mark the last place too", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1)
	G.held = { R3 = true, DPAD_LEFT = true } step(0.6) G.held = {} step(0.1) assert(#OUT.circles == 1 and PLUGIN.picked[OUT.sent[1]])
	G.held = { R3 = true, DPAD_LEFT = true } step(0.6) G.held = {} step(0.1) assert(OUT.hints[1] == W.en.nothing)
end)
test("through a wall nothing counts; taken from its place it does", function()
	local a = alone("t", 1, 300) local p = a.places[1] local t = p.things[1] start() stand(a, 60) step(1) choose(1, true)
	G.x, G.y, G.z = t.x + 1, t.y + 1, t.z step(20) assert((store.found or "") == "", "found from outside")
	G.room = room_id(p.x, p.y) + 1 step(20) assert((store.found or "") == "", "found from the next room")
	local spot = string.format("%.1f %.1f", t.x, t.y) G.taken[spot] = true step(10) assert((store.found or "") == "", "gone while the player was in the next room") G.taken[spot] = nil
	G.room = room_id(p.x, p.y) step(20) assert((store.found or "") == "", "found without taking it")
	G.taken[string.format("%.1f %.1f", t.x, t.y)] = true step(2) assert(string.find(store.found, p.id, 1, true) and #OUT.removed == 1 and store.marks == "")
	assert(starts(newest(), W.en.found) and PLUGIN.defined[OUT.sent[2]].card == nil)
	G.room = 0 G.clock += 13 * 3600 stand(a, 400) step(1) stand(a, 60) step(2) assert(starts(newest(), W.en.found), "wrote about a found place")
end)
test("somebody was faster: crossed out when the player stands there, not before", function()
	local a = alone("t", 1, 300, function(p) return #p.things == 1 end) local p = a.places[1] local t = p.things[1] G.taken[string.format("%.1f %.1f", t.x, t.y)] = true
	store.sees = true start() stand(a, 60) step(1) choose(1, true) G.room = room_id(p.x, p.y) G.x, G.y, G.z = p.x, p.y, p.z step(2) assert((store.found or "") == "")
	step(5) assert(starts(newest(), W.en.empty) and #OUT.removed == 1)
end)
test("nothing was ever seen lying anywhere: an empty spot is not crossed out", function()
	local a = alone("t", 1, 300, function(p) return #p.things == 1 end) local p = a.places[1] local t = p.things[1] G.taken[string.format("%.1f %.1f", t.x, t.y)] = true
	start() stand(a, 60) step(1) choose(1, true) G.room = room_id(p.x, p.y) G.x, G.y, G.z = p.x, p.y, p.z step(20) assert((store.found or "") == "" and #OUT.removed == 0)
end)
test("driving with the cinematic camera is no cutscene", function()
	local a = alone("t", 1, 300) start() G.wheels, G.cam, G.cinema = true, false, true stand(a, 60) step(2) assert(#OUT.notices == 1)
end)
test("a place that is done is not marked again from an old message", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) store.found = a.places[1].id start() step(1) choose(1, true)
	assert(#OUT.circles == 0 and OUT.hints[1] == W.en.done and not PLUGIN.picked[OUT.sent[1]])
end)
test("goods come before collectibles in one message, and its place is theirs", function()
	local again = false
	for _, a in areas do for _, b in areas do
		if a.places[1].kind == "k" and #a.places == 1 and b.places[1].kind == "t" and math.abs(a.z - b.z) < 10 and math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) < 145 then
			start() stand(a, 0) step(1) if #OUT.notices == 1 and string.find(OUT.notices[1], W.en.also_kinds.k, 1, true) then
				assert(starts(OUT.notices[1], W.en.t), OUT.notices[1]) assert(math.abs(PLUGIN.defined[OUT.sent[1]].x - b.x) < 1.3) return
			end
			error("no message for both")
		end
	end end
	error("no such pair")
end)
test("collectibles less often", function()
	only("k")
	local function drive() start() local n = #OUT.notices local seen = 0 for _, a in areas do if a.places[1].kind == "k" and #a.places == 1 and seen < 12 then seen += 1 stand(a, 0) step(15) end end return #OUT.notices - n end
	local every = drive() store.told = "" store.on.cards = "less" local less = drive() assert(every >= 10 and less == 1, every .. " and " .. less)
	store.told = "" store.on.cards = "off" assert(drive() == 0, "switched off")
end)
test("two things in one circle: it stays until the second is found, and the message says so", function()
	only("k") local a = some("k", 2) start() stand(a, 60) step(1) choose(1, true) local h = OUT.sent[1]
	assert(PLUGIN.defined[h].card == W.en.kinds.k and PLUGIN.defined[h].shown == string.format(W.en.card_on, W.en.kinds.k))
	local function take(p) G.x, G.y, G.z = p.x, p.y, p.z G.keys[tonumber(string.sub(p.rest, 2), 16)] = true step(3) end
	take(a.places[1]) assert(newest() == W.en.found_here[1] and #OUT.removed == 0 and store.marks == a.id)
	local m = PLUGIN.defined[OUT.sent[2]] assert(m.shown == string.format(W.en.card_on, W.en.kinds.k) and m.on == "1", "its place") assert(PLUGIN.defined[h].card == nil and starts(PLUGIN.defined[h].text, W.en.k), "two places to choose for one circle")
	choose(2, false) assert(#OUT.removed == 1 and store.marks == "") choose(2, true) assert(#OUT.circles == 2 and store.marks == a.id)
	take(a.places[2]) assert(starts(newest(), W.en.found) and #OUT.removed == 2 and store.marks == "")
	assert(PLUGIN.defined[h].card == nil and PLUGIN.defined[OUT.sent[2]].card == W.en.card_done and not PLUGIN.picked[h])
	start() step(1) assert(PLUGIN.defined[h].card == nil and PLUGIN.defined[OUT.sent[2]].card == W.en.card_done, "after a restart")
end)
-- An area of two places of different kinds that are both told by the game: one is taken, the other is left.
local function mixed() for _, a in areas do local p, q = a.places[1], a.places[2] if #a.places == 2 and p.kind ~= q.kind and string.find(KEYED, p.kind, 1, true) and string.find(KEYED, q.kind, 1, true) and not string.find(p.rest .. q.rest, ",", 1, true) then return a end end error("no such area") end
test("one of two kinds is taken: every place in his messages is named after what is left", function()
	local a = mixed() local p, q = a.places[1], a.places[2] store.on = { art = "on", waink = "on" } start() stand(a, 0) step(3)
	local n for i, h in OUT.sent do if math.abs(PLUGIN.defined[h].x - a.x) < 1.3 and math.abs(PLUGIN.defined[h].y - a.y) < 0.01 then n = i end end assert(n, "no place for it") choose(n, true) local h = OUT.sent[n] local worded = PLUGIN.defined[h].text ~= nil
	assert(string.find(PLUGIN.defined[h].card, ", ", 1, true), PLUGIN.defined[h].card)
	G.talk = true G.x, G.y, G.z = p.x, p.y, p.z G.keys[tonumber(string.sub(p.rest, 2), 16)] = true step(3) assert(newest() == W.en.found_here[1])
	local last = OUT.sent[#OUT.sent] local old, new = PLUGIN.defined[h], PLUGIN.defined[last]
	assert(old.card == W.en.kinds[q.kind] and new.card == old.card, "the old name") assert(old.x ~= new.x, "the plugin cannot tell them apart")
	G.talk = false step(1) old = PLUGIN.defined[h] assert(old.card == nil and (worded or old.text == W.en.kinds[q.kind]), "still two to choose") assert(PLUGIN.defined[last].card)
end)
test("after a find he waits for free hands, else the button under the notification does nothing", function()
	only("k") local a = some("k", 2) local p = a.places[1] start() stand(a, 60) step(1) choose(1, true) G.busy = true
	G.x, G.y, G.z = p.x, p.y, p.z G.keys[tonumber(string.sub(p.rest, 2), 16)] = true step(8) assert(#OUT.notices == 1, "with full hands")
	G.busy = false step(0.7) assert(#OUT.notices == 1, "at once") step(0.6) assert(newest() == W.en.found_here[1])
	G.busy = true local q = a.places[2] G.x, G.y, G.z = q.x, q.y, q.z G.keys[tonumber(string.sub(q.rest, 2), 16)] = true step(18) assert(#OUT.notices == 2) step(4) assert(#OUT.notices == 3, "never")
end)
test("every place in his messages says how far it is, as of when the phone comes out", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) local ids = PLUGIN.defined[OUT.sent[1]].ids
	local function says(i) return OUT.texts[tonumber(ids[i])] end
	assert(says(1) == W.en.kinds.t .. " (60 m)" and says(2) == W.en.kinds.t .. " (60 m, On Your Map)", says(1) .. says(2))
	stand(a, 347) step(1) assert(says(1) == W.en.kinds.t .. " (350 m)", says(1)) stand(a, 996) step(1) assert(says(1) == W.en.kinds.t .. " (1.0 km)", says(1))
	stand(a, 12340) step(1) assert(says(1) == W.en.kinds.t .. " (12 km)", says(1)) stand(a, 2) step(1) assert(says(1) == W.en.kinds.t .. " (10 m)", says(1))
	G.metric = false stand(a, 100) step(1) assert(says(1) == W.en.kinds.t .. " (330 ft)", says(1)) stand(a, 2414) step(1) assert(says(1) == W.en.kinds.t .. " (1.5 mi)", says(1))
	G.metric = true stand(a, 500) G.talk = true step(1) assert(says(1) == W.en.kinds.t .. " (500 m)", "not as the phone came out: " .. says(1)) stand(a, 800) step(1) assert(says(1) == W.en.kinds.t .. " (500 m)", "changed on the screen")
	G.talk = false store.set = { language = "ru", random = "off" } start() stand(a, 1234) step(3) ids = PLUGIN.defined[OUT.sent[1]].ids assert(says(1) == W.ru.kinds.t .. " (1,2 км)" and says(2) == W.ru.kinds.t .. " (1,2 км, на карте)", says(1))
	store.found = a.places[1].id start() step(3) ids = PLUGIN.defined[OUT.sent[1]].ids assert(says(1) == W.ru.card_done, says(1))
end)
test("many messages: all distances are right soon, and at once when the phone comes out", function()
	local kept, live = {}, 0 for i, a in areas do if i <= 50 then table.insert(kept, string.format("%d k1 %s %.2f %.2f %.2f;", 0x57F00000 + i, a.id, a.x, a.y, a.z)) end end
	store.messages, store.serial = table.concat(kept), 50 G.x, G.y = 5000, 5000 start() step(2)
	local function wrong() local n = 0 live = 0 for i = 1, 50 do local d = PLUGIN.defined[0x57F00000 + i] local a = areas[i]
		if d.card and d.card ~= W.en.card_done then live += 1 local km = string.match(OUT.texts[tonumber(d.ids[1])], "%(([%d.]+) km%)$") if km == nil or math.abs(tonumber(km) - math.sqrt((a.x - G.x) ^ 2 + (a.y - G.y) ^ 2) / 1000) > 0.51 then n += 1 end end end return n end
	assert(wrong() == 0 and live > 40, live) G.x, G.y = -9000, -9000 step(4) assert(wrong() == 0, "after a while") G.x, G.y, G.talk = 9500, 9500, true step(0.6) assert(wrong() == 0, "as the phone comes out")
end)
test("at the wheel he does not wait", function()
	local a = alone("t", 1, 300) start() G.wheels, G.busy = true, true stand(a, 60) step(1) assert(#OUT.notices == 1)
end)
test("on the street", function()
	local a = alone("o", 1, 300) local t = a.places[1].things[1] start() stand(a, 60) step(1) assert(starts(OUT.notices[1], W.en.o))
	G.x, G.y, G.z = t.x + 1, t.y, t.z step(3) assert((store.found or "") == "") G.taken[string.format("%.1f %.1f", t.x, t.y)] = true step(2) assert(string.find(store.found, a.places[1].id, 1, true) and #OUT.notices == 1, "not silent")
end)
test("a collectible: the game knows it", function()
	local a = alone("k", 1, 300) local p = a.places[1] local key = tonumber(string.sub(p.rest, 2), 16) start() stand(a, 60) step(1) assert(starts(OUT.notices[1], W.en.k)) choose(1, true)
	G.x, G.y, G.z = p.x, p.y, p.z step(10) assert((store.found or "") == "") G.keys[key] = true step(2.5) assert(starts(newest(), W.en.found))
	local b = alone("k", 1, 280, function(q) return q ~= p end) G.keys[tonumber(string.sub(b.places[1].rest, 2), 16)] = true stand(b, 60) step(20) assert(#OUT.notices == 2, "wrote about one the player has")
end)
test("a watch: the game counts one more, and only next to it", function()
	local a = alone("w", 1, 200) local p = a.places[1] start() stand(a, 60) step(1) assert(starts(OUT.notices[1], W.en.w)) G.counts[0x9050FF59] = 4 step(1) assert((store.found or "") == "")
	G.x, G.y, G.z = p.x + 2, p.y, p.z step(1) G.counts[0x9050FF59] = 5 step(1) assert(string.find(store.found, p.id, 1, true))
end)
test("a car of Randy's list where it stands: only while he wants it", function()
	local a = alone("v", 1, 200) local p = a.places[1] local node = tonumber(string.match(p.rest, ",(%x+)"), 16) start() stand(a, 60) step(8) assert(#OUT.notices == 0)
	G.nodes = { 1, node } step(8) assert(starts(OUT.notices[1], W.en.v)) choose(1, true)
	G.cars["0x77"] = { model = "0x" .. string.sub(p.rest, 2, 17), x = p.x, y = p.y, z = p.z } G.x, G.y, G.z = p.x, p.y, p.z step(1) G.wheels, G.mine = true, "0x77" step(1) assert(starts(newest(), W.en.found_car) and string.find(store.found, p.id, 1, true))
end)
test("a car of his list seen nearby: parked, wanted, with a circle around it", function()
	start() local car = DATA.cars[1] G.cars["0x88"] = { model = car[1], x = G.x + 40, y = G.y, z = 0 } step(10) assert(#OUT.notices == 0, "not wanted")
	G.nodes = { car[2] } G.cars["0x88"].x += 5 step(12) assert(#OUT.notices == 1 and starts(OUT.notices[1], W.en.c)) step(60) assert(#OUT.notices == 1)
	choose(1, true) local c = OUT.circles[1] assert(math.sqrt((c[1] - G.cars["0x88"].x) ^ 2 + (c[2] - G.cars["0x88"].y) ^ 2) < R and store.marks == "")
	G.x = G.cars["0x88"].x G.wheels, G.mine = true, "0x88" step(5) assert(starts(newest(), W.en.found_car) and #OUT.removed == 1 and PLUGIN.defined[OUT.sent[1]].card == nil)
end)
test("a car that drives is not a place", function()
	start() local car = DATA.cars[1] G.nodes = { car[2] } G.cars["0x88"] = { model = car[1], x = G.x + 40, y = G.y, z = 0 }
	for _ = 1, 20 do G.cars["0x88"].x += 3 step(1, 3) end assert(#OUT.notices == 0)
end)
test("the building has other things now, or is not there: silent", function()
	only("t") local a = some("t", 1, function(p) return p.things[1] ~= nil and p.things[1].set ~= "0" end) start() G.sets = false stand(a, 30) step(5) assert(#OUT.notices == 0) G.sets = true G.buildings = false step(5) assert(#OUT.notices == 0) G.buildings = true step(1) assert(#OUT.notices == 1)
end)
local M = W.en.menu
test("his menu: he is called, the phone goes away, a switch works and is kept", function()
	local a = alone("t", 1, 300) start() step(0.5) G.phone, PLUGIN.slow = true, 0.9 events = { kind = "call" } step(0.6) assert(OUT.page == nil and G.phone and PLUGIN.away == 1, "opened with the phone out") step(1.2) assert(OUT.page and not G.phone and #OUT.hints == 0 and PLUGIN.away == 1)
	shut() events = { kind = "call" } step(0.5) assert(OUT.page == nil, "opened again by the press that closed it") step(2) G.phone = true call_him() step(1) assert(OUT.page and not G.phone, "not the second time")
	shut() step(2) G.phone, PLUGIN.slow = true, 100 events = { kind = "call" } step(3.5) assert(OUT.page == nil) step(2) assert(OUT.page, "never, if the phone stays")
	shut() step(2) PLUGIN.gone_at, PLUGIN.slow = nil, nil events = { kind = "call" } step(1) assert(OUT.page, "waits for a plugin that cannot do it") G.phone, PLUGIN.slow = false, 0 assert(OUT.page and #OUT.page.tabs == 3 and #OUT.page.tabs[1].rows == 5 and #OUT.page.tabs[2].rows == 5 and OUT.page.title == M.title)
	assert(shows("money", M.groups.goods) == "On" and shows("finds", M.groups.art) == "Rarely") press("money", M.groups.goods) assert(store.on.goods == "off" and shows("money", M.groups.goods) == "Off")
	press("finds", M.groups.cards) assert(shows("finds", M.groups.cards) == "Rarely" and store.on.cards == "less") shut()
	stand(a, 60) step(3) assert(#OUT.notices == 0, "wrote though switched off")
	start() step(1) assert(#OUT.notices == 0) open_menu() press("money", M.groups.goods) shut() step(2) assert(starts(OUT.notices[1], W.en.t))
end)
test("his menu opens from his first message, which is never on the map", function()
	store.greeted = nil start() step(3) local h = OUT.sent[1] assert(PLUGIN.defined[h].card == W.en.card_menu) G.talk = true choose(1, true) assert(#OUT.hints == 0 and not PLUGIN.picked[h] and #OUT.circles == 0)
	step(1) assert(OUT.page and not G.talk, "over a conversation") shut() choose(1, true) step(1) assert(OUT.page == nil, "at once again") step(1) choose(1, true) step(1) assert(OUT.page, "only once") shut() G.x += 500 step(1) assert(math.abs(PLUGIN.defined[h].x - G.x) < 1, "its place is not with the player")
end)
test("his menu: mark, clear, cross out", function()
	local a = alone("t", 1, 300) start() step(1) open_menu() assert(not has("settings", M.mark) and not has("settings", M.cross) and not has("settings", M.clear)) shut() stand(a, 60) step(3) open_menu()
	press("settings", M.mark) assert(#OUT.circles == 1 and OUT.page == nil) step(3) open_menu() assert(not has("settings", M.mark)) press("settings", M.clear) assert(#OUT.removed == 1 and store.marks == "" and OUT.page and not has("settings", M.clear)) shut()
	start() step(3) open_menu() press("settings", M.cross) assert(store.found == a.places[1].id and OUT.hints[1] == W.en.crossed, "not after a restart") assert(not has("settings", M.cross)) shut()
	G.clock += 13 * 3600 stand(a, 400) step(1) stand(a, 60) step(15) assert(#OUT.notices == 1)
end)
test("his menu: the language changes everything at once, the open menu too", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) choose(1, true) step(2) local h = OUT.sent[1] stand(a, 100) step(3) open_menu() assert(OUT.letters == nil)
	press("settings", M.language) local R = W.ru.menu assert(OUT.page.title == R.title and OUT.page.tab == 3 and OUT.page:list().selected == 1 and shows("settings", R.language) == "Русский" and OUT.letters.hash, "the menu")
	assert(OUT.contact == W.ru.name and starts(PLUGIN.defined[h].text, W.ru.t) and PLUGIN.defined[h].card == W.ru.kinds.t, "the phone") step(2)
	local names = 0 for id in OUT.on_map do names += 1 assert(OUT.blip_names[id] == W.ru.kinds.t, "the map") end assert(names == 2)
	press("settings", R.language) assert(store.set.language == "auto") G.lang = "ru" press("settings", R.language) assert(store.set.language == "en" and OUT.page.title == M.title and OUT.letters == nil)
end)
test("his menu: settings work at once and are kept", function()
	local a = alone("t", 1, 300) start() stand(a, 60) step(1) assert(OUT.power == 170) stand(a, 400) step(3) open_menu()
	local n = #OUT.shakes press("settings", M.shake) assert(store.set.shake == "off" and #OUT.shakes == n) press("settings", M.shake) assert(OUT.power == 80 and #OUT.shakes == n + 1)
	press("settings", M.again) assert(shows("settings", M.again) == M.again[2].h24) shut()
	G.clock += 13 * 3600 stand(a, 60) step(15) assert(#OUT.notices == 1, "too early") stand(a, 400) step(1) G.clock += 13 * 3600 stand(a, 60) step(3) assert(#OUT.notices == 2)
	start() step(1) open_menu() press("settings", M.again) assert(store.set.again == "never") shut() stand(a, 400) step(1) G.clock += 900 * 3600 stand(a, 60) step(15) assert(#OUT.notices == 2, "never means never")
end)
test("his menu: starting over asks first, then empties the conversation, and he writes as for the first time", function()
	local a = alone("t", 1, 300) start() step(1) stand(a, 60) step(2) choose(1, true) for i = 1, 12 do table.insert(PLUGIN.save, 0x57F00000 + 100 + i) PLUGIN.defined[0x57F00000 + 100 + i] = { text = "old" } end
	stand(a, 900) store.found = "" step(3) open_menu() press("settings", M.forget) assert(#store.messages > 0 and #OUT.removed == 0 and #PLUGIN.save == 13)
	press("settings", M.forget_sure) assert(store.marks == "" and store.messages == "" and #OUT.removed == 1 and has("settings", M.forget) and not has("settings", M.cross)) shut() step(5)
	assert(#PLUGIN.save == 1 and #OUT.notices == 2 and OUT.notices[2] == W.en.welcome[1] and OUT.sent[2] ~= OUT.sent[1], #PLUGIN.save .. " left") step(15) stand(a, 60) step(15) assert(#OUT.notices == 3 and starts(OUT.notices[3], W.en.t))
	start() step(20) assert(#OUT.notices == 3 and #PLUGIN.save == 2, "once more after a restart")
end)
test("he is among the reminders, with what is still to be found, and can be taken out", function()
	local a = alone("t", 1, 300) start() step(3) assert(PLUGIN.pinned == W.en.quiet and PLUGIN.again) local label = PLUGIN.pin_label local n = PLUGIN.tends step(200) assert(PLUGIN.tends == n, "all the time")
	stand(a, 60) step(2) assert(PLUGIN.tends > n, "not after a message") step(2) assert(PLUGIN.pinned == W.en.kinds.t and PLUGIN.pin_label == label and not PLUGIN.again)
	n = PLUGIN.tends G.faded = true step(3) assert(PLUGIN.tends == n) G.faded = false step(3) assert(PLUGIN.tends > n and PLUGIN.again, "not after a loading screen")
	stand(a, 400) step(1) open_menu() press("settings", M.pin) step(1) assert(PLUGIN.pinned == nil and store.set.pin == "off") press("settings", M.pin) step(1) assert(PLUGIN.pinned == W.en.kinds.t) shut()
	n = PLUGIN.tends G.phone = true G.faded = true step(2) G.faded = false step(60) assert(PLUGIN.tends == n) G.phone = false step(2) assert(PLUGIN.tends > n)
end)
local function hideout() for _, a in areas do local has = {} for _, p in a.places do has[p.kind] = p end if has.g and has.t and has.w and #a.places == 3 then return a, has.g end end error("no hideout with goods") end
local function names_loot() for _, list in { OUT.notices, OUT.blip_names } do for _, text in list do for _, k in { "t", "w" } do if string.find(text, W.en.also_kinds[k], 1, true) or string.find(text, W.en.kinds[k], 1, true) then return text end end end end
	for _, m in PLUGIN.defined do if m.card and (string.find(m.card, W.en.kinds.t, 1, true) or string.find(m.card, W.en.kinds.w, 1, true)) then return m.card end end return nil end
test("what lies in a hideout is not given away, and one on the map is left alone", function()
	local a, g = hideout() for _, k in { "cards", "magazines", "art", "waink", "sunken" } do store.on = store.on or {} store.on[k] = "off" end
	G.locs[9] = { x = g.x, y = g.y } start() stand(a, 0) step(3) assert(#OUT.notices == 1 and starts(OUT.notices[1], W.en.g) and names_loot() == nil, OUT.notices[1])
	choose(1, true) step(1) assert(OUT.blip_names[41] == W.en.kinds.g and names_loot() == nil) G.locs[9].known = true step(3) assert(#OUT.removed == 1 and store.marks == "" and #OUT.notices == 2 and starts(OUT.notices[2], W.en.found_place) and names_loot() == nil)
	store.found, store.told = "", "" stand(a, 500) step(1) start() stand(a, 0) step(20) assert(#OUT.notices == 2, "wrote about what is on the map")
	store.found, store.told, store.marks = g.id, "", a.id stand(a, 500) start() step(3) assert(store.marks == "" and names_loot() == nil, "the circle over the hideout stayed")
end)
test("with hideouts off he speaks of what lies there, until it is on the map", function()
	local a, g = hideout() store.on = { hideouts = "off" } for _, k in { "cards", "magazines", "art", "waink", "sunken", "labs" } do store.on[k] = "off" end
	G.locs[9] = { x = g.x, y = g.y } start() stand(a, 0) step(3) assert(#OUT.notices == 1 and names_loot() ~= nil and not starts(OUT.notices[1], W.en.g))
	G.locs[9].known = true store.told = "" stand(a, 500) step(1) start() stand(a, 0) step(20) assert(#OUT.notices == 1)
end)
test("a cutscene closes his menu", function()
	start() step(1) open_menu() G.cam = false step(1) assert(OUT.page == nil)
end)
local function near_base(kind) only(kind) return some(kind, 1) end
for _, kind in { "g", "l" } do
	test("a place of a gang or a lab (" .. kind .. "): only while it is open and not on the map yet", function()
		local a = near_base(kind) local p = a.places[1] local loc = { x = p.x + 20, y = p.y, locked = true }
		start() stand(a, 60) step(5) assert(#OUT.notices == 0, "the game does not know it") G.locs[77] = loc step(5) assert(#OUT.notices == 0, "not open yet in the story")
		loc.locked = nil step(2) assert(starts(OUT.notices[1], W.en[kind]) and PLUGIN.defined[OUT.sent[1]].card == W.en.kinds[kind]) choose(1, true) step(1)
		loc.known = true step(2) assert(starts(newest(), W.en.found_place) and #OUT.removed == 1 and store.marks == "")
		store.found, store.told = "", "" only(kind) start() stand(a, 300) step(1) stand(a, 60) step(15) assert(#OUT.notices == 2, "it is on the map already")
	end)
end
test("a destroyed lab: no tip, done when it happens, and a circle of one destroyed before goes", function()
	local n = 0 for _, p in all do if p.kind == "l" and p.rest ~= "" then n += 1 assert(string.match(p.rest, "^ %x+$") and #p.rest == 17, p.rest) end end assert(n == 20, n)
	only("l") local a = some("l", 1, function(p) return p.rest ~= "" end) local p = a.places[1] local ipl = "0x" .. string.sub(p.rest, 2) G.locs[77] = { x = p.x, y = p.y }
	G.burnt[ipl] = true start() stand(a, 60) step(5) assert(#OUT.notices == 0, "wrote about ruins")
	assert(store.found == p.id, "not remembered") G.burnt[ipl] = nil store.found = "" start() stand(a, 400) step(1) stand(a, 60) step(3) assert(#OUT.notices == 1) choose(1, true) step(2) assert(store.marks == a.id)
	G.burnt[ipl] = true step(2) assert(starts(newest(), W.en.found_place) and store.marks == "" and string.find(store.found, p.id, 1, true))
	store.found, store.marks, store.told = "", a.id, "" local before = #OUT.notices local h = OUT.sent[1] start() stand(a, 3000) step(20) assert(store.marks == "" and store.found == p.id and #OUT.notices == before and PLUGIN.defined[h].card == W.en.card_done, "still marked")
	local c, d = 0, 0 for id in OUT.on_map do c += 1 end assert(c == 0, "still on the map")
end)
test("goods in a shop to rob, or in a place that is not open yet: silent", function()
	local a = alone("t", 1, 300, function(p) for _, q in all do if (q.kind == "g" or q.kind == "l") and math.abs(q.x - p.x) + math.abs(q.y - p.y) < 200 then return false end end return true end) local p = a.places[1]
	G.locs[5] = { x = p.x, y = p.y, known = true, sort = "jewelry" } start() stand(a, 60) step(3) assert(#OUT.notices == 0, "a jeweller")
	G.locs[5].sort = "deli" step(2) assert(#OUT.notices == 1) store.told = "" G.locs[5].locked = true start() stand(a, 300) step(1) stand(a, 60) step(15) assert(#OUT.notices == 1, "not open")
end)
test("the circle and the message say what it is", function()
	for _, kind in { "k", "m", "u", "a", "s" } do
		for k in store do store[k] = nil end store.edition, store.greeted = 3, "yes" G.x = 9000 for _, k in { "notices", "sent", "circles", "blip_names", "on_map" } do OUT[k] = {} end
		local a = near_base(kind) start() stand(a, 60) step(1) assert(starts(OUT.notices[1], W.en[kind]) or kind == "k" and string.find(OUT.notices[1], "safe", 1, true), kind) choose(1, true) assert(OUT.blip_names[41] == W.en.kinds[kind] and PLUGIN.defined[OUT.sent[1]].card == W.en.kinds[kind], kind)
	end
end)
test("a card in a safe comes with the code", function()
	only("k") local a = some("k", 1, function(p) return string.find(p.rest, ",", 1, true) ~= nil end) start() stand(a, 60) step(1)
	local code = string.match(a.places[1].rest, ",(%d+)$") assert(OUT.notices[1] == string.format(W.en.safe[1], code) or OUT.notices[1] == string.format(W.en.safe[2], code), OUT.notices[1])
	local text = OUT.notices[1] start() step(1) assert(PLUGIN.defined[OUT.sent[1]].text == text)
end)
test("kept settings and messages are understood", function()
	store.on = { goods = "off", magazines = "off", watches = "on", cars = "on" } store.messages = "1475346438 k2+k 9-RAD7tl -2791.00 909.00 4.10;" store.serial = 6
	start() step(1) local m = PLUGIN.defined[1475346438] assert(m.text == W.en.k[2] .. W.en.again and m.card == W.en.kinds.k) open_menu()
	assert(shows("money", M.groups.goods) == "Off" and shows("finds", M.groups.magazines) == "Off" and shows("finds", M.groups.art) == "Rarely")
end)
test("a long hold opens the list, not at speed", function()
	start() step(1) G.wheels = true G.held = { R3 = true, DPAD_LEFT = true } step(2, 20) assert(OUT.page == nil and OUT.hints[1] == W.en.stop_first)
	G.held = {} step(1) G.held = { R3 = true, DPAD_LEFT = true } step(2) assert(OUT.page ~= nil)
end)
test("neighbours share a text, and each has a place of its own", function()
	local again = true
	local pair
	for _, a in areas do for _, b in areas do
		if a ~= b and a.places[1].kind == "k" and b.places[1].kind == "k" and math.abs(a.z - b.z) < 10 and math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) < 80 then pair = { a, b } break end
	end if pair then break end end
	start() stand(pair[1], 0) step(1) assert(#OUT.notices == 1 and string.find(OUT.notices[1], if again then W.en.again else string.format(W.en.also, W.en.also_kinds.k), 1, true))
	step(30) stand(pair[2], 0) step(30) assert(#OUT.notices == 1, "the neighbour had its own message") local n = #OUT.sent assert(n >= 2 and #OUT.shakes == 2, "more than one sound")
	local seen = {} for i, h in OUT.sent do local m = PLUGIN.defined[h] assert((m.text ~= nil) == (i == 1) and m.card and m.on == "0" and not seen[m.x .. " " .. m.y]) seen[m.x .. " " .. m.y] = true end
	choose(2, true) assert(#OUT.circles == 1 and PLUGIN.picked[OUT.sent[2]] and not PLUGIN.picked[OUT.sent[1]] and math.abs(OUT.circles[1][1] - PLUGIN.defined[OUT.sent[2]].x) < 1.3)
	choose(1, true) assert(#OUT.circles == 2) choose(2, false) assert(#OUT.removed == 1 and PLUGIN.picked[OUT.sent[1]] and not PLUGIN.picked[OUT.sent[2]])
	start() step(1) for i, h in OUT.sent do local m = PLUGIN.defined[h] assert((m.text ~= nil) == (i == 1) and m.on == (if i == 1 then "1" else "0"), "not the same after a restart") end
end)
local function crowded() local best, most = nil, 0 for _, a in areas do local n = 0 for _, b in areas do if (b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 < 140 ^ 2 and math.abs(b.z - a.z) < 50 then n += 1 end end if n > most then best, most = a, n end end return best, most end
test("a crowded block: one text, five places, the rest later", function()
	local a, n = crowded() assert(n >= 6, n) store.on = { art = "on", waink = "on" } start() stand(a, 0) step(3) assert(#OUT.notices == 1 and #OUT.sent == 5, #OUT.sent)
	step(60) local seen = {} for _, h in OUT.sent do local m = PLUGIN.defined[h] local key = m.x .. " " .. m.y assert(not seen[key], "a place twice") seen[key] = true end assert(#OUT.circles == 0)
end)
test("the buttons mark one place at a time, the closest first, also after a restart", function()
	local a = crowded() store.on = { art = "on", waink = "on" } start() stand(a, 0) step(3) assert(#OUT.sent == 5)
	local off = {} for _, h in OUT.sent do local m = PLUGIN.defined[h] table.insert(off, math.sqrt((m.x - G.x) ^ 2 + (m.y - G.y) ^ 2)) end table.sort(off)
	PLUGIN.answer = "later" start() step(1)
	for i = 1, 5 do G.held = { R3 = true, DPAD_LEFT = true } step(0.6) G.held = {} step(0.1) assert(#OUT.circles == i, #OUT.circles .. " after " .. i) local c = OUT.circles[i] assert(math.abs(math.sqrt((c[1] - G.x) ^ 2 + (c[2] - G.y) ^ 2) - off[i]) < 1.4, "not the closest") end
	G.held = { R3 = true, DPAD_LEFT = true } step(0.6) G.held = {} step(0.1) assert(#OUT.circles == 5 and OUT.hints[1] == W.en.nothing)
end)
test("a text that could not be sent takes its places along", function()
	local a = crowded() store.on = { art = "on", waink = "on" } PLUGIN.answer = "failed" start() stand(a, 0) step(1) PLUGIN.answer = "ok" step(1)
	assert(#OUT.sent == 0, "places without their text")
end)
test("the game is not ready to take it: tried again; a number the save has already: the next one", function()
	local a = alone("t", 1, 300) start() PLUGIN.answer = "later" stand(a, 60) step(10) assert(#OUT.notices == 0) PLUGIN.answer = "ok" step(1) assert(#OUT.notices == 1)
	G.clock += 13 * 3600 stand(a, 300) step(15) PLUGIN.answer = "twice" stand(a, 60) step(0.5) PLUGIN.answer = "ok" step(2) assert(#OUT.notices == 2 and OUT.sent[2] > OUT.sent[1] + 1)
end)
test("no answer from the plugin: he writes on the screen, and the buttons mark the place", function()
	local a = alone("t", 1, 300) PLUGIN.on = false start() step(40) assert(#OUT.hints == 1 and OUT.hints[1] == W.en.no_plugin and #OUT.shakes > 0)
	stand(a, 60) step(15) assert(#OUT.hints == 2 and starts(OUT.hints[2], W.en.t) and #OUT.notices == 0 and store.told ~= nil, "no tip on the screen")
	assert(#OUT.circles == 0) G.held = { R3 = true, DPAD_LEFT = true } step(0.5) G.held = {} step(0.5) assert(#OUT.circles == 1, "no circle")
	step(120) assert(#OUT.hints == 2, "the same again")
end)
test("the plugin says that it cannot work with this game: the screen at once, the reason in the log", function()
	local a = alone("t", 1, 300) PLUGIN.on, PLUGIN.off = false, "another build" start() stand(a, 60) step(14)
	assert(#OUT.hints == 2 and OUT.hints[1] == W.en.no_plugin and starts(OUT.hints[2], W.en.t)) local ok = false
	for _, l in OUT.logs do ok = ok or string.find(l, "he writes on the screen: another build", 1, true) ~= nil end assert(ok, "no reason")
end)
test("a plugin that is let in late: back to the phone", function()
	local a = alone("t", 1, 300) PLUGIN.on = false start() step(40) PLUGIN.on = true step(65) local n = #OUT.hints
	stand(a, 60) step(10) assert(#OUT.notices == 1 and #OUT.hints == n, "not on the phone")
end)
test("several places in one text and a cutscene: one text on the screen, after it", function()
	local a = alone("t", 1, 300) PLUGIN.on = false start() step(45) G.cam = false stand(a, 60) step(5) assert(#OUT.hints == 1) G.cam = true step(15) assert(#OUT.hints == 2)
end)
test("the phone does not take a text: it is on the screen", function()
	local a = alone("t", 1, 300) start() PLUGIN.answer = "failed" stand(a, 60) step(20)
	assert(#OUT.notices == 0 and #OUT.hints == 2 and OUT.hints[1] == W.en.cannot and starts(OUT.hints[2], W.en.t) and store.told ~= nil)
end)
test("flying over says nothing", function()
	local a = alone("t", 1, 300) start() stand(a, 30) G.z = a.z + 120 step(4) assert(#OUT.notices == 0)
end)
local FAR = {} for k, l in W.en do if string.sub(k, 1, 4) == "far_" and k ~= "far_safe" then FAR[string.sub(k, 5)] = l end end
local function far_kind(text) for k, l in FAR do if starts(text, l) then return k end end return string.find(text, "a safe", 1, true) and "k" or nil end
test("random tips: after so many hours of the game's clock, from far away, of all kinds, and never the same place twice", function()
	store.set = { random = "h6", again = "never" } start() step(1) G.clock += 5.9 * 3600 step(2) assert(#OUT.notices == 0, "too early") G.clock += 0.1 * 3600 step(2) assert(#OUT.notices == 1 and far_kind(OUT.notices[1]), OUT.notices[1])
	local seen, kinds, n = {}, {}, 0
	for _ = 1, 40 do G.clock += 6 * 3600 step(15) end
	for i, h in OUT.sent do local m = PLUGIN.defined[h] local key = m.x .. " " .. m.y assert(not seen[key], "twice") seen[key] = true assert(m.card, "no place") assert(math.sqrt((m.x - G.x) ^ 2 + (m.y - G.y) ^ 2) > 400) local k = far_kind(OUT.notices[i]) assert(k, OUT.notices[i]) if not kinds[k] then kinds[k] = true n += 1 end end
	assert(#OUT.notices == 41 and n >= 6, #OUT.notices .. " of " .. n .. " kinds") assert(not kinds.g and not kinds.l and not kinds.v, "a place the game says nothing of")
	choose(41, true) assert(#OUT.circles >= 1)
end)
test("random tips: off, in a mission, over a restart, only what is switched on, not what is found", function()
	start() step(1) G.clock += 500 * 3600 step(60) assert(#OUT.notices == 0, "off") store.random_from = nil
	store.set = { random = "h48" } start() step(1) G.clock += 30 * 3600 start() step(15) assert(#OUT.notices == 0) G.mission = true G.clock += 18 * 3600 step(15) assert(#OUT.notices == 0) G.mission = false step(1) assert(#OUT.notices == 1, "not over a restart")
	G.clock -= 40 * 3600 step(15) G.clock += 47 * 3600 step(15) assert(#OUT.notices == 1, "an older save: counted from its clock") G.clock += 3600 step(5) assert(#OUT.notices == 2)
	store.set = { random = "m20" } start() step(1) open_menu() assert(shows("settings", M.random) == M.random[2].h12, "a value of the version before") shut() table.remove(OUT.notices) table.remove(OUT.sent)
	only("w") store.random_from, store.told = 1, "" local ids = {} local left for _, p in all do if p.kind == "w" then if left == nil then left = p else table.insert(ids, p.id) end end end
	store.found = table.concat(ids) start() step(3) assert(#OUT.notices == 2 and starts(OUT.notices[2], W.en.far_w) and math.abs(PLUGIN.defined[OUT.sent[2]].x - left.area.x) < 1.3)
	store.random_from = 1 start() step(120) assert(#OUT.notices == 2, "nothing left, and still wrote")
end)
test("random tips: goods only from a building that can be looked into", function()
	only("t") store.set = { random = "h6" } store.random_from = 1 G.buildings = false local street = {} for _, p in all do if p.kind == "o" then table.insert(street, p.id) end end store.found = table.concat(street) start() step(60) assert(#OUT.notices == 0) G.buildings = true step(31) assert(#OUT.notices == 1 and starts(OUT.notices[1], W.en.far_t), #OUT.notices .. " " .. tostring(OUT.notices[1]) .. " " .. table.concat(OUT.logs, "|"))
end)
test("a new edition starts over: no history, his first text again; the settings stay", function()
	G.who = "player_lucia" local a = alone("t", 1, 300) store.edition = nil store.found, store.marks, store.told = a.places[1].id, a.id, a.id .. "1800000000;" store.on = { magazines = "off" } store.set = { language = "ru", random = "off" }
	store.messages = "1474822145 welcome1 - 0.00 0.00 0.00;1474822146 found_here1 - 0.00 0.00 0.00;" store.serial = 2
	PLUGIN.save = { 1474822145, 1474822146 }
	start() step(3) assert(store.found == "" and store.marks == "" and store.told == "" and store.edition == 3 and #OUT.circles == 0 and store.on.magazines == "off")
	assert(#PLUGIN.save == 1 and PLUGIN.save[1] == 1475346435 and OUT.notices[1] == W.ru.welcome[1] and #OUT.notices == 1, "not as the first time")
	store.found = a.places[1].id start() step(2) assert(store.found == a.places[1].id, "over and over")
end)
test("the old version's places are forgotten", function()
	store.found, store.marks = "0bT4", "0bT4" start() step(5) assert(#OUT.circles == 0)
end)
test("unloading takes the circles away", function()
	local a = alone("t", 1, 300) start() stand(a, 50) step(1) choose(1, true) on_unload("reload") assert(#OUT.removed == 1)
end)
test("ten minutes of driving through the densest part", function()
	local best, most = nil, 0
	for _, a in areas do local n = 0 for _, b in areas do if math.abs(a.x - b.x) < 700 and math.abs(a.y - b.y) < 700 then n += 1 end end if n > most then best, most = a, n end end
	start() G.wheels = true
	for i = -10, 9 do G.x, G.y, G.z = best.x - 700, best.y + i * 70, best.z step(30, 47) end
	local labels = 0 for _ in OUT.texts do labels += 1 end assert(labels <= 400, "VISE has 512: " .. labels)
	print(string.format("  densest part: %d areas in 1.4 km square, %d messages in 10 minutes", most, #OUT.notices))
end)
print(string.format("%d passed, %d failed", passed, failed))
assert(failed == 0)
