// messages.hpp on a made-up game: its script heap, classes, call frames and script functions. No Windows, no game.
#include "../src/messages.hpp"
#include "../src/script_call.hpp"

#include <algorithm>
#include <cassert>
#include <cstdio>
#include <string>

using namespace tips;

namespace {

struct World {
    alignas(16) uint8_t heap[0x40000]{};
    alignas(16) uint8_t types[0x88 * 600]{}, modes_types[0x88 * 40]{};
    alignas(16) uint8_t shared[0x200]{}, modes[0x200]{}, story[0x200]{}, imports[24 * 3]{}, vm[0x100]{};
    alignas(16) uint64_t stack[4][16]{};
    alignas(16) uint8_t calls[0x38 * 8]{};
    int32_t slots = 100;
    std::vector<uint32_t> known;
    std::vector<uint32_t> deleted, sent;
    uint64_t reminders = 0; // the live set
    uint64_t handler = 0;   // what makes a reminder of an unread message
    int unread = 0;         // how many it counts
    int made = 0, asked = 0, away = 0;
    bool move = false;      // each call moves the set
    bool mute = false, deaf = false; // the handler makes no reminder, or one that opens nothing
    std::vector<std::pair<uint32_t, bool>> chosen;
    uint64_t live = 0;
    uint64_t asker = 0; // the program whose function runs; 0: the script library
    bool notified = false;
    alignas(16) uint8_t screens[0x40]{};
    bool finish = true;
} w;

uint64_t at(const void* p) { return reinterpret_cast<uint64_t>(p); }
template <class T>
void put(uint64_t a, T v) { std::memcpy(reinterpret_cast<void*>(a), &v, sizeof v); }

bool readable(uint64_t a, size_t n)
{
    const auto in = [&](const auto& x) { return a >= at(&x) && a + n <= at(&x) + sizeof x; };
    return in(w.screens) || in(w.heap) || in(w.types) || in(w.modes_types) || in(w.modes) || in(w.shared) || in(w.story) || in(w.imports) || in(w.vm) || in(w.stack);
}
uint64_t type_of(uint64_t hash)
{
    for (int i = 0; i < 600; ++i)
        if (load<uint64_t>(at(w.types) + 0x88 * i + 0x10) == hash)
            return at(w.types) + 0x88 * i;
    for (int i = 0; i < 40; ++i)
        if (load<uint64_t>(at(w.modes_types) + 0x88 * i + 0x10) == hash)
            return at(w.modes_types) + 0x88 * i;
    assert(false);
    return 0;
}
uint64_t top;
uint64_t make(uint64_t type, size_t size)
{
    const uint64_t o = top;
    top += (size + 7) & ~size_t{7};
    put(o, type_of(type) | 0x4200000000000000ull); // the upper byte is the collector's
    return o;
}
uint64_t make_model(int32_t length) // what the game has after loading a save
{
    const uint64_t model = make(kModelType, 0x50), owner = make(kOwnerType, 0x30);
    put(model + 0x10, make(kContactsType, 0x70));
    put(model + 0x18, owner);
    const uint64_t lists = make(kListsType, 0x18), map = make(kListsType, 0x28), entries = make(kListsType, 0x28 + 24 * 5);
    put(model + 0x20, lists), put(lists + 0x10, map), put(map + 0x10, entries), put(map + 0x18, 5u);
    for (int i = 0; i < 2; ++i) { // the conversations, his is the second: their lists of messages
        const uint64_t list = make(kThreadListType, 0x20);
        put(list + 8, make(kListsType, 0x28 + 4 * 64));
        put(entries + 0x28 + 24 * (2 * i + 1) + 8, i ? kThread : 12345u), put(entries + 0x28 + 24 * (2 * i + 1) + 16, list);
    }
    const uint64_t array = make(kListsType, 0x28 + 8 * static_cast<size_t>(length));
    put(array + 8, static_cast<uint32_t>(length));
    put(owner + 0x10, array);
    put(owner + 0x24, static_cast<uint8_t>(1)); // the flag next to the mark
    return model;
}
uint64_t slot(uint64_t model, int32_t i) { return load<uint64_t>(load<uint64_t>(model + 0x18) + 0x10) + 0x28 + 8ull * i; }

Messages* m;

NativeCtx ctx(uint64_t* args, uint64_t* result, int n) { return {args, result, n, 0}; }
void enter(int depth, std::initializer_list<uint64_t> args)
{
    std::fill_n(w.stack[depth], 16, 0);
    std::copy(args.begin(), args.end(), w.stack[depth]);
    put(at(w.calls) + 0x38 * depth + 0x08, w.asker ? w.asker : at(w.shared));
    put(at(w.calls) + 0x38 * depth + 0x10, at(w.stack[depth]));
    put(at(w.vm) + 0x48, at(w.calls) + 0x38 * depth);
}
uint64_t data(uint32_t hash)
{
    uint64_t result[4]{};
    uint8_t found = 0;
    uint64_t args[] = {hash, at(&found)};
    auto c = ctx(args, result, 2);
    if (!m->message_data(&c))
        return 0;
    assert(found == 1);
    return result[0];
}

uint64_t thread_list()
{
    return load<uint64_t>(load<uint64_t>(load<uint64_t>(load<uint64_t>(w.live + 0x20) + 0x10) + 0x10) + 0x28 + 24 * 3 + 16);
}
void keep_thread() // as the save has it
{
    uint32_t n = 0;
    for (; n < kRun && load<uint32_t>(slot(w.live, w.slots + n)); ++n)
        put(load<uint64_t>(thread_list() + 8) + 0x28 + 4 * n, load<uint32_t>(slot(w.live, w.slots + n)));
    put(thread_list() + 0x10, n);
}
uint64_t make_told(uint32_t count)
{
    const uint64_t told = make(kListsType, 0x10), list = make(kListsType, 0x18);
    put(told + 8, list), put(list + 0x10, count);
    return told;
}
uint64_t make_reminders()
{
    const uint64_t set = make(kRemindersType, 0x20), map = make(kListsType, 0x28), entries = make(kListsType, 0x28 + 24 * 3);
    put(set + 0x18, map), put(map + 0x10, entries), put(map + 0x18, 2u);
    for (int i = 0; i < 2; ++i) {
        const uint64_t list = make(kReminderListType, 0x20);
        put(list + 8, make(kListsType, 0x28 + 80 * 8));
        put(entries + 0x28 + 24 * i + 8, kPlayer[i]), put(entries + 0x28 + 24 * i + 16, list);
    }
    w.handler = make(kUnreadType, 0x40), w.unread = 0;
    put(w.handler + 0x18, set);
    return set;
}
uint64_t reminder_list(uint64_t set, int who) { return load<uint64_t>(load<uint64_t>(load<uint64_t>(set + 0x18) + 0x10) + 0x28 + 24 * who + 16); }
uint32_t reminders(uint64_t set, int who) { return load<uint32_t>(reminder_list(set, who) + 0x10); }
uint64_t reminder(uint64_t set, int who, int i) { return load<uint64_t>(reminder_list(set, who) + 8) + 0x28 + 80 * i; }
void add_reminder(uint64_t set, int who, const uint64_t* cells)
{
    const uint32_t count = reminders(set, who);
    std::memcpy(reinterpret_cast<void*>(reminder(set, who, count)), cells, 80);
    put(reminder_list(set, who) + 0x10, count + 1);
}
void move_reminders()
{
    if (!w.move)
        return;
    const uint64_t moved = make(kRemindersType, 0x20);
    put(moved + 0x18, load<uint64_t>(w.reminders + 0x18));
    put(w.reminders, uint64_t{0});
    w.reminders = moved;
    put(w.handler + 0x18, moved);
}

void drop_reminder(uint64_t set, uint32_t id, uint32_t app, uint32_t character)
{
    for (int who = 0; who < 2; ++who)
        for (uint32_t i = 0; (!character || character == kPlayer[who]) && i < reminders(set, who); ++i)
            if (load<uint32_t>(reminder(set, who, i)) == id && load<uint32_t>(reminder(set, who, i) + 0x10) == app) {
                for (uint32_t k = i; k + 1 < reminders(set, who); ++k)
                    std::memcpy(reinterpret_cast<void*>(reminder(set, who, k)), reinterpret_cast<void*>(reminder(set, who, k + 1)), 80);
                put(reminder_list(set, who) + 0x10, reminders(set, who) - 1);
                break; // the game's function takes one out, not all
            }
}

bool call(uint64_t vm, uint64_t program, uint32_t offset, const uint64_t* a, uint32_t n, uint64_t* result, uint32_t cells)
{
    assert(cells == (offset == kMakeReminder ? 10 : 1));
    const bool modes = offset == kIsUnread || offset == kWasRead;
    assert(vm == at(w.vm) && program == (modes ? at(w.modes) : at(w.shared)));
    if (!w.finish)
        return false;
    if (offset == kPhone) {
        assert(n == 1 && load<uint64_t>(w.live + 0x10) == a[0]);
        *result = 77;
    } else if (offset == kKnown) {
        assert(n == 3 && a[2] == 77);
        *result = std::count(w.known.begin(), w.known.end(), static_cast<uint32_t>(a[1]));
    } else if (offset == kDelete) {
        assert(n == 2 && a[0] == w.live);
        const uint32_t hash = static_cast<uint32_t>(a[1]);
        int at_slot = 0;
        while (load<uint32_t>(slot(w.live, w.slots + at_slot)) != hash)
            assert(++at_slot < kRun);
        for (int i = at_slot; i + 1 < kRun; ++i)
            put(slot(w.live, w.slots + i), load<uint64_t>(slot(w.live, w.slots + i + 1)));
        put(slot(w.live, w.slots + kRun - 1), uint64_t{0});
        w.deleted.push_back(hash);
        keep_thread();
        *result = 1;
    } else if (offset == kSend) {
        assert(n == 4 && a[0] == w.live);
        const uint32_t hash = static_cast<uint32_t>(a[1]);
        uint8_t request[24];
        std::memcpy(request, a + 1, 24);
        assert(load<uint32_t>(at(request) + 4) == 0x00100000 && load<uint32_t>(at(request) + 8) == 4096);
        assert(request[12] == 0 && request[13] <= 1 && request[14] == 0 && load<uint32_t>(at(request) + 16) == 0);
        w.notified = request[13];
        // The game's function asks for the message and its conversation, as it does here.
        enter(1, {a[0], a[1], a[2], a[3]});
        const uint64_t record = data(hash);
        const uint32_t thread = load<uint32_t>(record + 0xC);
        uint64_t r[4]{};
        uint8_t found = 0;
        uint64_t args[] = {thread, at(&found)};
        auto c = ctx(args, r, 2);
        assert(m->thread_data(&c, w.slots) && found == 1);
        uint64_t p[4]{};
        auto who = ctx(args, p, 1);
        assert(m->participants(&who) && static_cast<uint32_t>(p[1]) == 3); // on both phones
        const int32_t first = load<int32_t>(r[0] + 0x18);
        int i = 0;
        while (load<uint32_t>(slot(w.live, first + i)))
            ++i;
        assert(i < load<int32_t>(r[0] + 0x1C));
        put(slot(w.live, first + i), hash | uint64_t{0x00101010} << 32);
        w.sent.push_back(hash);
        keep_thread();
        enter(0, {});
        *result = hash;
    } else if (offset == kMakeReminder) {
        assert(n == 4 && a[3] == kMessagesApp);
        const uint64_t made[10] = {0, make_told(0), a[3] | a[1] << 32, a[2], 0, 0, a[0], 0x3656CF6A2E116706ull, 0, 0};
        std::memcpy(result, made, sizeof made);
        ++w.made;
        move_reminders();
    } else if (offset == kAddReminder) {
        assert(n == 12 && a[0] == w.reminders && static_cast<uint32_t>(a[4]) == kMessagesApp);
        add_reminder(a[0], static_cast<uint32_t>(a[1]) == kPlayer[1], a + 2);
        move_reminders();
    } else if (offset == kDropReminder) {
        assert(n == 4 && a[0] == w.reminders);
        drop_reminder(a[0], static_cast<uint32_t>(a[1]), static_cast<uint32_t>(a[2]), static_cast<uint32_t>(a[3]));
        move_reminders();
    } else if (offset == kPutAway) {
        assert(n == 1 && load<uint64_t>(a[0] + 0x60));
        ++w.away;
        *result = 1;
    } else if (offset == kBoxMessage) {
        assert(n == 2 && a[1] < load<uint32_t>(a[0] + 0x10));
        const uint64_t box = make(kListsType, 0x10);
        put(box + 8, load<uint32_t>(load<uint64_t>(a[0] + 8) + 0x28 + 4 * a[1]));
        *result = box;
        move_reminders();
    } else if (offset == kIsUnread || offset == kWasRead) {
        assert(n == 2 && a[0] == w.handler);
        const uint32_t hash = load<uint32_t>(a[1] + 8);
        assert(Messages::ours(hash) && data(hash));
        int& count = w.unread;
        ++w.asked;
        if (offset == kIsUnread && count++ == 0) {
            const uint64_t row[10] = {kThread, w.deaf ? make_told(0) : make_told(2), kMessagesApp | 55ull << 32, 0, 1, 2, 66, 77};
            // It goes through the people of the conversation, and each character has a list.
            uint64_t p[4]{}, of[] = {kThread};
            auto who = ctx(of, p, 1);
            w.asker = at(w.modes);
            enter(1, {a[0], a[1]});
            assert(m->participants(&who) && static_cast<uint32_t>(p[1]) == 3);
            w.asker = 0;
            enter(0, {});
            for (int i = 0; i < 2 && !w.mute; ++i)
                add_reminder(w.reminders, i, row);
        } else if (offset == kWasRead && count > 0 && --count == 0)
            drop_reminder(w.reminders, kThread, kMessagesApp, 0);
        move_reminders();
    } else
        assert(false);
    return true;
}

void start(Messages& messages)
{
    m = &messages;
    std::memset(w.heap, 0, sizeof w.heap);
    std::memset(w.types, 0, sizeof w.types);
    top = at(w.heap) + 0x100;
    const uint64_t names[] = {1, kCardType, kModelType, kOwnerType, kListsType, kContactsType, kRemindersType, kReminderListType, kThreadListType, kHolderType};
    for (uint32_t i = 0; i < 600; ++i) {
        put(at(w.types) + 0x88 * i + 0x10, i < 500 ? uint64_t{i} + 10 : i - 500 < 10 ? names[i - 500] : uint64_t{i});
        put(at(w.types) + 0x88 * i + 0x1C, i);
        put(at(w.types) + 0x88 * i + 0x50, at(w.shared));
    }
    put(at(w.shared) + 0x10, kSharedProgram);
    put(at(w.shared) + 0x30, at(w.types));
    put(at(w.shared) + 0xF8, kSharedCode);
    std::memset(w.modes_types, 0, sizeof w.modes_types);
    for (uint32_t i = 0; i < 40; ++i) {
        put(at(w.modes_types) + 0x88 * i + 0x10, i == 7 ? kUnreadType : uint64_t{i} + 5000);
        put(at(w.modes_types) + 0x88 * i + 0x1C, i);
        put(at(w.modes_types) + 0x88 * i + 0x50, at(w.modes));
    }
    put(at(w.modes) + 0x10, kGameModesProgram), put(at(w.modes) + 0x30, at(w.modes_types)), put(at(w.modes) + 0xF8, kGameModesCode);
    put(at(w.imports) + 48, at(w.modes)), put(at(w.imports) + 48 + 8, kGameModesProgram);
    put(at(w.story) + 0x10, kStoryProgram);
    put(at(w.story) + 0x144, 3);
    put(at(w.story) + 0x148, at(w.imports));
    put(at(w.imports) + 24, at(w.shared));
    put(at(w.imports) + 24 + 8, kSharedProgram);
    put(at(w.vm) + 0x10, uint8_t{1});
    put(at(w.vm) + 0x20, at(w.story));
    put(at(w.vm) + 0x40, at(w.calls));
    enter(0, {});
    w.known = {joaat("randy"), joaat("dook")};
    w.deleted.clear(), w.sent.clear(), w.chosen.clear();
    w.finish = true, w.mute = w.deaf = w.move = false, w.made = w.asked = w.away = 0, w.reminders = w.handler = w.live = 0;
    messages.env.readable = &readable;
    messages.env.vm = [] { return at(w.vm); };
    messages.env.heaps = [](std::vector<Range>& out) { out.push_back({at(w.heap), at(w.heap) + sizeof w.heap}); };
    messages.env.young = [] { return Range{at(w.heap) + 0x30000, at(w.heap) + 0x40000}; };
    messages.env.call = &call;
    messages.env.selected = [](uint32_t h, bool on) { w.chosen.emplace_back(h, on); };
    messages.set_words(900, 901, 0xABCDEF0123ull);
}

constexpr uint32_t J = kPrefix | 5, L = kPrefix | 1u << 19 | 6;

void test_answers()
{
    Messages x;
    start(x);
    x.define(J, 10, true, 11, 12, 1.5f, -2.5f, 3.0f, false);
    const uint64_t r = data(J);
    assert(r && load<uint32_t>(r + 8) == J && load<uint32_t>(r + 0xC) == kThread && load<uint32_t>(r + 0x10) == 10);
    assert(load<uint32_t>(r + 0x14) == joaat("randy") && (load<uint32_t>(r + 0x28) & 0xFFE00000u) == kPlaceCard);
    assert((load<uint32_t>(r + 0x28) & (8u | 16u | 256u | 4096u)) == 0); // no answers, no caption, card shown, plain words
    assert(!data(0x12345678) && !data(kPrefix)); // the game's messages are the game's
    assert(!data(0x57E0000D) && !data(0x57E80011)); // the first build: the game is to drop them
    const uint64_t lost = data(L); // from a save, unknown now: words, no place
    assert(lost && load<uint32_t>(lost + 0x10) == 900 && !(load<uint32_t>(lost + 0x28) & kPlaceCard));
    assert(load<uint32_t>(lost + 0xC) == kThread);
    x.set_words(950, 901, 0xABCDEF0123ull); // his words came after the save was read
    assert(load<uint32_t>(data(L) + 0x10) == 950);
    x.set_words(900, 901, 0xABCDEF0123ull);
    uint64_t res[4]{}, a[2] = {J, 0};
    auto c = ctx(a, res, 1);
    assert(x.places(&c) && (res[1] & 0xFFFFFFFF) == 1 && load<float>(res[0]) == 1.5f && load<float>(res[0] + 4) == -2.5f);
    assert(x.cards(&c) && (res[1] & 0xFFFFFFFF) == 1 && load<uint32_t>(res[0]) == 11);
    a[0] = L;
    assert(x.places(&c) && (res[1] & 0xFFFFFFFF) == 0);
    a[0] = 5;
    assert(!x.places(&c) && !x.cards(&c));
    a[0] = kThread;
    assert(x.thread_data(&c, 100) && load<uint64_t>(res[0]) == 0xABCDEF0123ull && load<uint32_t>(res[0] + 0xC) == 901);
    assert(load<int32_t>(res[0] + 0x18) == 100 && load<int32_t>(res[0] + 0x1C) == kRun);
    enter(0, {123});
    assert(x.participants(&c) && res[1] == (3 | uint64_t{4} << 32) && load<uint32_t>(res[0]) == kPlayer[0]); // the library
    assert(load<uint32_t>(res[0] + 4) == kPlayer[1] && load<uint32_t>(res[0] + 8) == joaat("randy"));
    for (int who = 0; who < 2; ++who) {
        x.set_player(who);
        for (const uint32_t program : {kScreensProgram, kGameModesProgram}) { // the screens; the partner's part of the story
            put(at(w.screens) + 0x10, program);
            w.asker = at(w.screens);
            enter(0, {123});
            assert(x.participants(&c) && res[1] == (2 | uint64_t{4} << 32));
            assert(load<uint32_t>(res[0]) == joaat("randy") && load<uint32_t>(res[0] + 4) == kPlayer[who]);
        }
    }
    x.set_player(0);
    w.asker = 0;
    enter(0, {});
    a[0] = 123;
    assert(!x.participants(&c) && !x.thread_data(&c, 100));
    assert(Messages::slots(100) == 100 + kRun && Messages::slots(0) == 0 && Messages::version(7) != 7);
}

void test_choosing()
{
    Messages x;
    start(x);
    x.define(J, 10, true, 11, 12, 1.5f, -2.5f, 3.0f, false);
    x.define(L, 10, true, 11, 12, 7, 8, 9, false);
    const uint64_t record = data(J);
    uint64_t res[4]{}, a[4]{};
    auto c = ctx(a, res, 0);
    enter(1, {55, 66}); // the script asks for a reason of its own
    assert(!x.waypoint_active(&c) && !x.waypoint_set(&c) && !x.waypoint_off(&c) && !x.waypoint_coords(&c));
    enter(1, {55, record}); // the message has the focus
    res[0] = 9;
    assert(x.waypoint_active(&c) && res[0] == 0 && !x.waypoint_coords(&c));
    uint64_t xy;
    const float f[2] = {1.5f, -2.5f};
    std::memcpy(&xy, f, 8);
    uint32_t z;
    const float zf = 3.0f;
    std::memcpy(&z, &zf, 4);
    enter(1, {55, xy, z}); // and is pressed
    assert(x.waypoint_active(&c) && res[0] == 0 && x.waypoint_set(&c));
    assert(w.chosen.size() == 1 && w.chosen[0] == std::make_pair(J, true));
    a[0] = J;
    assert(x.cards(&c) && load<uint32_t>(res[0]) == 12); // the words of a place that is on the map
    assert(x.waypoint_active(&c) && res[0] == 1 && x.waypoint_coords(&c) && res[0] == xy && res[1] == z);
    assert(x.waypoint_off(&c) && w.chosen.back() == std::make_pair(J, false) && x.waypoint_active(&c) && res[0] == 0);
    x.pick(J, true);
    assert(x.waypoint_active(&c) && res[0] == 1);
    x.define(J, 10, true, 11, 12, 100, 200, 3, false); // moved: the old place is nobody's
    assert(!x.waypoint_active(&c));
}

void test_open_conversation()
{
    static std::vector<uint64_t> told;
    Messages x;
    start(x);
    told.clear();
    x.env.changed = [](uint64_t o) { told.push_back(o); };
    x.define(J, 10, true, 11, 12, 1.5f, -2.5f, 3.0f, false);
    x.define(L, 10, true, 21, 22, 7, 8, 9, false);
    const uint64_t mine = make(kCardType, 0x68), other = make(kCardType, 0x68), alien = make(kListsType, 0x68);
    put(mine + 0x10, 11u), put(other + 0x10, 21u), put(alien + 0x10, 11u);
    uint64_t res[4]{}, a[4]{};
    auto c = ctx(a, res, 0);
    enter(1, {55, data(J)});
    assert(x.waypoint_set(&c) && load<uint32_t>(mine + 0x10) == 12 && told == std::vector<uint64_t>{mine} && x.cards_shown == 1);
    assert(load<uint32_t>(other + 0x10) == 21 && load<uint32_t>(alien + 0x10) == 11);
    x.pick(J, true); // the script agrees: nothing to change
    assert(told.size() == 1);
    x.pick(J, false); // it does not
    assert(load<uint32_t>(mine + 0x10) == 11 && told.size() == 2);
    x.pick(L, true); // not the one on the screen
    assert(load<uint32_t>(other + 0x10) == 21 && told.size() == 2);
    assert(x.waypoint_set(&c) && x.waypoint_off(&c) && load<uint32_t>(mine + 0x10) == 11 && told.size() == 4);
}

void test_name()
{
    Messages x;
    start(x);
    x.define(J, 10, true, 11, 12, 1, 2, 3, false);
    const uint64_t record = data(J);
    uint64_t res[4]{}, a[4] = {joaat("randy")};
    auto c = ctx(a, res, 1);
    enter(1, {1, 2, 3});
    enter(2, {4, joaat("randy")});
    assert(!x.person_name(&c) && !x.person_picture(&c)); // Randy himself
    enter(1, {1, record, 0});
    enter(2, {4, joaat("randy")});
    assert(x.person_name(&c) && res[0] == 901 && x.person_picture(&c) && res[0] == 0xABCDEF0123ull);
    enter(1, {1, 2, J | uint64_t{kThread} << 32}); // by its hash, as the notification has it
    enter(2, {4, joaat("randy")});
    assert(x.person_name(&c));
    a[0] = joaat("boobie");
    assert(!x.person_name(&c));
}

void test_sending()
{
    Messages x;
    start(x);
    x.define(J, 10, true, 11, 12, 1, 2, 3, false);
    assert(x.send(J, false, w.slots) == Sent::later); // nothing loaded
    w.live = make_model(w.slots + kRun);
    assert(x.send(J, false, w.slots) == Sent::ok && w.sent.size() == 1 && x.kept == 1 && x.stand_in() == joaat("randy") && w.notified);
    assert(x.send(J, false, w.slots) == Sent::twice);
    w.known = {joaat("dook")};
    x.set_player(1); // the other one knows other people
    assert(x.send(L, true, w.slots) == Sent::ok && x.stand_in() == joaat("dook") && x.kept == 2 && !w.notified);
    assert(load<uint32_t>(data(L) + 0x14) == joaat("dook"));
    x.set_player(0);
    assert(x.stand_in() == joaat("randy"));
    for (uint32_t i = 0; i < 60; ++i)
        assert(x.send(kPrefix | (100 + i), false, w.slots) == Sent::ok && x.kept <= kKeep);
    assert(w.deleted.size() == 62 - kKeep && w.deleted[0] == J && w.deleted[1] == L && w.deleted[2] == (kPrefix | 100));
    for (int i = 0; i < w.slots; ++i)
        assert(load<uint64_t>(slot(w.live, i)) == 0); // and so are the game's
    put(at(w.vm) + 0x20, at(w.shared)); // another script's turn
    assert(x.send(kPrefix | 900, false, w.slots) == Sent::later);
    put(at(w.vm) + 0x20, at(w.story));
    w.finish = false;
    assert(x.send(kPrefix | 900, false, w.slots) == Sent::failed);
    w.finish = true;
    put(at(w.shared) + 0xF8, kSharedCode + 1);
    assert(x.send(kPrefix | 900, false, w.slots) == Sent::failed);
}

void test_loading_again()
{
    Messages x;
    start(x);
    w.live = make_model(w.slots); // a save of the game that was not rebuilt
    assert(x.send(J, false, w.slots) == Sent::failed && w.sent.empty());

    const uint64_t first = w.live = make_model(w.slots + kRun);
    assert(x.send(J, false, w.slots) == Sent::later); // two, and nothing tells which
    enter(1, {first});
    enter(2, {1, 2});
    (void)data(1); // the game's own code works with it
    enter(0, {});
    assert(x.send(J, false, w.slots) == Sent::ok);
    assert(load<uint8_t>(load<uint64_t>(first + 0x18) + 0x24) == 1); // the mark leaves the flag alone

    w.live = make_model(w.slots + kRun); // loaded again: the old ones are still there
    enter(3, {w.live});
    (void)data(1);
    enter(0, {});
    assert(x.send(J, false, w.slots) == Sent::ok && load<uint32_t>(slot(w.live, w.slots)) == J);

    // The collector copied it out of the young part; the copy it left there is dead.
    top = at(w.heap) + 0x30000;
    const uint64_t young = make_model(w.slots + kRun);
    w.live = young;
    enter(1, {young});
    (void)data(1);
    enter(0, {});
    assert(x.send(kPrefix | 7, false, w.slots) == Sent::ok);
    const uint64_t moved = at(w.heap) + 0x20000;
    std::memcpy(reinterpret_cast<void*>(moved), reinterpret_cast<void*>(young), 0x50);
    w.live = moved;
    assert(x.send(kPrefix | 8, false, w.slots) == Sent::ok);
}

void test_tidying()
{
    Messages x;
    start(x);
    int gone = 0;
    assert(x.tidy(w.slots, gone) == Sent::later && !gone);
    w.live = make_model(w.slots + kRun);
    for (uint32_t i = 1; i <= 12; ++i) {
        x.define(kPrefix | i, 10, false, 0, 0, 0, 0, 0, false);
        assert(x.send(kPrefix | i, false, w.slots) == Sent::ok);
    }
    x.define(L, 10, true, 11, 12, 1, 2, 3, true);
    assert(x.send(L, false, w.slots) == Sent::ok);
    put(slot(w.live, 3), uint64_t{0x1234}); // one of the game's
    assert(x.tidy(w.slots, gone) == Sent::ok && !gone && w.deleted.empty()); // all known
    x.forget();
    x.define(kPrefix | 5, 10, false, 0, 0, 0, 0, 0, false);
    assert(x.tidy(w.slots, gone) == Sent::ok && gone == 8);
    assert(x.tidy(w.slots, gone) == Sent::ok && gone == 4); // the other eleven and the last one
    assert(x.tidy(w.slots, gone) == Sent::ok && !gone);
    assert(load<uint32_t>(slot(w.live, w.slots)) == (kPrefix | 5) && !load<uint32_t>(slot(w.live, w.slots + 1)));
    assert(load<uint32_t>(slot(w.live, 3)) == 0x1234);
    assert(load<uint32_t>(data(L) + 0x10) == 900 && !(load<uint32_t>(data(L) + 0x28) & kPlaceCard));
    x.define(L, 10, false, 0, 0, 0, 0, 0, false); // the same number once more
    assert(x.send(L, false, w.slots) == Sent::ok && x.kept == 2);
    w.known = {joaat("dook")};
    x.set_player(1);
    assert(x.tidy(w.slots, gone) == Sent::ok && !gone && x.stand_in() == joaat("dook")); // whom this one knows
}

void test_reminders()
{
    for (const bool move : {false, true}) {
        Messages x;
        start(x);
        const auto pin = [&](bool want, uint32_t text, bool again = false) { return x.pin(want, text, again, w.slots); };
        assert(pin(true, 700) == Pinned::later);
        w.live = make_model(w.slots + kRun);
        assert(pin(true, 700) == Pinned::later);
        w.reminders = make_reminders();
        w.move = move;
        const uint64_t news[10] = {0xD00A3366, 1, 5};
        add_reminder(w.reminders, 0, news);
        assert(pin(true, 700) == Pinned::yes && reminders(w.reminders, 0) == 1 && !w.asked); // he has not written yet
        x.define(L, 10, false, 0, 0, 0, 0, 0, false);
        assert(x.send(L, false, w.slots) == Sent::ok);
        assert(pin(true, 700) == Pinned::yes && x.direct && !w.made);
        assert(reminders(w.reminders, 0) == 2 && reminders(w.reminders, 1) == 1 && w.unread == 0); // the game's own is gone again
        const auto mine = [&] { return reminder(w.reminders, 1, 0); };
        const auto told = [&] { return load<uint32_t>(load<uint64_t>(load<uint64_t>(mine() + 8) + 8) + 0x10); };
        assert(load<uint32_t>(mine()) == kReminder && told() == 2 && load<uint32_t>(mine() + 0x14) == 901);
        assert(load<uint32_t>(mine() + 0x10) == kMessagesApp && load<uint64_t>(mine() + 0x38) == kMessagesIcon);
        assert(load<uint32_t>(mine() + 0x18) == 700 && load<uint64_t>(mine() + 0x30) == 0xABCDEF0123ull);
        const int asked = w.asked;
        assert(pin(true, 700, true) == Pinned::yes && w.asked == asked); // as it should be: nothing is called
        assert(pin(true, 701) == Pinned::yes && w.asked == asked && load<uint32_t>(mine() + 0x18) == 701); // other words

        // A message comes and is not read: the game adds its own, and one of him is enough. It is read: nothing changes.
        const uint64_t unread[10] = {kThread, make_told(2), kMessagesApp};
        add_reminder(w.reminders, 0, unread), add_reminder(w.reminders, 1, unread), w.unread = 1;
        assert(pin(true, 701) == Pinned::yes && reminders(w.reminders, 1) == 1 && load<uint32_t>(mine()) == kReminder && w.unread == 1);
        assert(w.asked == asked);

        put(w.reminders, uint64_t{0}); // a save was loaded with the message still unread: new lists, his from the game's
        put(w.handler, uint64_t{0});
        w.reminders = make_reminders();
        add_reminder(w.reminders, 0, unread), add_reminder(w.reminders, 1, unread), w.unread = 1;
        assert(pin(true, 701) == Pinned::yes && x.direct && reminders(w.reminders, 1) == 1 && told() == 2 && w.asked == asked);

        put(w.reminders, uint64_t{0});
        put(w.handler, uint64_t{0});
        w.reminders = make_reminders();
        w.unread = 2; // it counts some it shows no reminder of
        assert(pin(true, 701) == Pinned::yes && x.direct && reminders(w.reminders, 1) == 1 && told() == 2);

        assert(pin(false, 701) == Pinned::no && reminders(w.reminders, 1) == 0);
        assert(pin(false, 701) == Pinned::no);
        w.finish = false;
        assert(pin(true, 701) == Pinned::failed);
    }
    for (const bool deaf : {false, true}) { // the game's handler is of no help: the list of conversations, then
        Messages x;
        start(x);
        w.live = make_model(w.slots + kRun);
        w.reminders = make_reminders();
        w.deaf = deaf, w.mute = !deaf;
        assert(x.send(J, false, w.slots) == Sent::ok && x.pin(true, 700, true, w.slots) == Pinned::yes && !x.direct && w.made == 2);
        assert(reminders(w.reminders, 0) == 1 && load<uint32_t>(reminder(w.reminders, 0, 0)) == kReminder);
        const int asked = w.asked;
        assert(x.pin(true, 700, false, w.slots) == Pinned::yes && w.asked == asked && w.made == 2); // not again and again
        w.deaf = w.mute = false;
        w.unread = 0;
        assert(x.pin(true, 700, true, w.slots) == Pinned::yes && x.direct && reminders(w.reminders, 0) == 1); // later it is
    }
    Messages x; // another build of the program it lives in: never called
    start(x);
    put(at(w.modes) + 0xF8, kGameModesCode + 1);
    w.live = make_model(w.slots + kRun);
    w.reminders = make_reminders();
    assert(x.send(J, false, w.slots) == Sent::ok && x.pin(true, 700, true, w.slots) == Pinned::yes && !x.direct && !w.asked && w.made == 2);
}

void test_putting_away()
{
    Messages x;
    start(x);
    assert(!x.put_away() && !w.away);
    make(kHolderType, 0xC0); // one that was never set up
    assert(!x.put_away() && !w.away);
    put(make(kHolderType, 0xC0) + 0x60, make(kListsType, 0x20));
    assert(x.put_away() && w.away == 1);
    put(at(w.vm) + 0x20, at(w.shared)); // another script's turn
    assert(!x.put_away() && w.away == 1);
    put(at(w.vm) + 0x20, at(w.story));
    w.finish = false;
    assert(!x.put_away());
}

void test_script_call()
{
    const uint8_t game[kCallKnown] = {0x41, 0x57, 0x41, 0x56, 0x41, 0x54, 0x56, 0x57, 0x55, 0x53, 0x48, 0x83, 0xEC, 0x30, 0x48, 0x8B,
                                      0x41, 0x08, 0x48, 0x89, 0xCE, 0x65, 0x48, 0x8B, 0x0C, 0x25, 0x58, 0x00, 0x00, 0x00, 0x4C, 0x89,
                                      0xCB, 0x44, 0x89, 0xC5, 0x49, 0x89, 0xD6, 0x44, 0x8B, 0xB8, 0x48, 0x03, 0x00, 0x00}; // from 1.0.2.1
    const auto with = [&](size_t from, std::vector<uint8_t> bytes) {
        std::vector<uint8_t> code(game, game + sizeof game);
        std::copy(bytes.begin(), bytes.end(), code.begin() + from);
        return script_call_at(code.data());
    };
    assert(with(0, {}) == Call::game);
    assert(with(21, {0xE8, 1, 2, 3, 4, 0x90, 0x90, 0x90, 0x90}) == Call::game); // the rewritten load
    const std::vector<uint8_t> native{0xE9, 1, 2, 3, 4, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC}; // VODKA Continued
    assert(with(0, native) == Call::hooked);
    assert(with(0, {0xE9, 1, 2, 3, 4}) == Call::hooked);
    assert(with(0, {0xFF, 0x25, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8}) == Call::hooked);
    assert(with(0, {0x48}) == Call::other);
    assert(with(14, {0x90}) == Call::other && with(45, {0x01}) == Call::other); // another build
    std::vector<uint8_t> other(kCallKnown, 0xCC); // a jump, and nothing of the game after it
    std::copy(native.begin(), native.end(), other.begin());
    assert(script_call_at(other.data()) == Call::other);
}

} // namespace

int main()
{
    test_script_call();
    test_answers();
    test_choosing();
    test_open_conversation();
    test_name();
    test_sending();
    test_loading_again();
    test_tidying();
    test_reminders();
    test_putting_away();
    std::puts("messages: all passed");
}
