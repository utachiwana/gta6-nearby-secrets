// Nearby Secrets 1.1.0 - the part of the mod that is not Luau: his conversation in the phone.
//
// A VISE plugin for GTA VI 1.0.2.1. It hooks the natives the game's scripts ask about text messages (messages.hpp says
// what each is for) and talks to scripts/nearby_secrets.luau by VISE events. All payloads are a line of numbers:
//   nearby-secrets:words   name old picture         labels of his name and of a message without words, his picture (hex)
//   nearby-secrets:define  hash text card shown x y z on  a message: labels (the place's own, and when it is on the map), its place, whether its circle is on the map;
//                       hash text                a message without a place. text 0: only the place is shown. Several are divided by ';'
//   nearby-secrets:who     0|1                      who is played now: Jason or Lucia
//   nearby-secrets:send    hash 0|1                 send it, with 1 without sound and notification; the answer is
//   nearby-secrets:sent    hash ok|later|twice|failed
//   nearby-secrets:pick    hash 0|1                 the circle was drawn or taken away by the script
//   nearby-secrets:chosen  hash 0|1                 the player chose the place in the message
//   nearby-secrets:forget                           nothing said about any message counts any more
//   nearby-secrets:tend    0|1 text 0|1             delete his messages the script does not know; keep him among the
//                                                reminders (1) or not, with this label under his name; the last one: if
//                                                it does not open his conversation, try that again. The answer is
//   nearby-secrets:tended  deleted yes|no|later|failed
//   nearby-secrets:away                             put the phone away; when that works, the answer is
//   nearby-secrets:leaving
//   nearby-secrets:hello                            asks for nearby-secrets:ready <version>, or
//   nearby-secrets:off     why                      there will be no messages in this session. No answer: not yet

#include <vise.hpp>
#include <vise_natives.hpp>

#include <windows.h>

#include <atomic>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <string>

#include "messages.hpp"
#include "script_call.hpp"

namespace {

constexpr char kModVersion[] = "1.1.0";

using tips::NativeCtx;
using Handler = void(NativeCtx*);

constexpr uint64_t kTlsIndexRva = 0x06E08B2Cu, kYoungRva = 0x0ABCE178u, kHeapRva = 0x0ABCE1E8u, kCallRva = 0x03DE1F10u, kChangedRva = 0x044CCAB0u;
constexpr uint8_t kChangedStart[] = {0x56, 0x48, 0x83, 0xEC, 0x30, 0x83, 0x79, 0x10, 0x00, 0x48, 0x89, 0xCE}; // UIEVENTS::_EVENTS_UI_NOTIFY_OBJECT_CHANGED

vise::Host host{nullptr};
tips::Messages messages;
uint64_t image = 0, image_size = 0;
std::atomic<bool> on{false}; // the hooks answer. Until all of them are in place each goes on to the game
std::string off;             // why there will be no messages in this session
int tries = 0;               // to hook the game

void logf(vise_log_level_t level, const char* format, ...)
{
    char text[512];
    va_list args;
    va_start(args, format);
    const int n = std::vsnprintf(text, sizeof text, format, args);
    va_end(args);
    if (n > 0)
        host.log(level, std::string_view(text, static_cast<size_t>(n) < sizeof text ? n : sizeof text - 1));
}

// ---- Memory and the script machine ----

bool readable(uint64_t at, size_t size)
{
    if (at < 0x10000u || at + size < at || at + size > 0x00007FFFFFFF0000ull)
        return false;
    while (size) {
        MEMORY_BASIC_INFORMATION m{};
        if (!VirtualQuery(reinterpret_cast<const void*>(at), &m, sizeof m) || m.State != MEM_COMMIT ||
            (m.Protect & (PAGE_GUARD | PAGE_NOACCESS)) || !(m.Protect & 0xEEu))
            return false;
        const uint64_t end = reinterpret_cast<uint64_t>(m.BaseAddress) + m.RegionSize;
        if (at + size <= end)
            return true;
        size -= static_cast<size_t>(end - at);
        at = end;
    }
    return true;
}

// The machine that runs the script this thread is in. It is in the game's thread-local data; under VODKA the game is
// a DLL, so the slot of that data is looked for once.
bool machine_ok(uint64_t vm)
{
    if (!readable(vm, 0x98))
        return false;
    const uint64_t table = tips::load<uint64_t>(vm), thread = tips::load<uint64_t>(vm + 8);
    return table >= image && table < image + image_size && readable(thread + 0x348, 4) &&
           tips::load<uint32_t>(thread + 0x348) != 0;
}
uint64_t script_machine()
{
    static std::atomic<int> slot{-1};
    uint64_t slots;
    __asm__ volatile("movq %%gs:0x58, %0" : "=r"(slots));
    if (slots < 0x10000u)
        return 0;
    const auto in = [slots](int i) -> uint64_t {
        const uint64_t block = tips::load<uint64_t>(slots + 8ull * i);
        return block < 0x10000u ? 0 : tips::load<uint64_t>(block + 0x1478);
    };
    if (const int known = slot.load(std::memory_order_relaxed); known >= 0)
        return in(known);
    const auto probe = [&](int i) -> uint64_t {
        if (!readable(slots + 8ull * i, 8))
            return 0;
        const uint64_t block = tips::load<uint64_t>(slots + 8ull * i);
        if (!readable(block + 0x1470, 16))
            return 0;
        const uint64_t vm = tips::load<uint64_t>(block + 0x1478);
        return machine_ok(vm) ? vm : 0;
    };
    const uint32_t own = tips::load<uint32_t>(image + kTlsIndexRva);
    for (int i = -1; i < 128; ++i) {
        const int at = i < 0 ? static_cast<int>(own) : i;
        if (at < 0 || at >= 128)
            continue;
        if (const uint64_t vm = probe(at)) {
            slot.store(at, std::memory_order_relaxed);
            return vm;
        }
    }
    return 0;
}

tips::Range young_part()
{
    const uint64_t base = tips::load<uint64_t>(image + kYoungRva);
    return {base, base ? base + 0x200000u : 0};
}
void heap_parts(std::vector<tips::Range>& out)
{
    const uint64_t base = tips::load<uint64_t>(image + kHeapRva);
    const tips::Range whole[] = {{base, base ? base + 0x1000000u : 0}, young_part()};
    for (const tips::Range& r : whole)
        for (uint64_t at = r.begin; at && at < r.end;) {
            MEMORY_BASIC_INFORMATION m{};
            if (!VirtualQuery(reinterpret_cast<const void*>(at), &m, sizeof m))
                break;
            uint64_t end = reinterpret_cast<uint64_t>(m.BaseAddress) + m.RegionSize;
            end = end < r.end ? end : r.end;
            if (m.State == MEM_COMMIT && !(m.Protect & (PAGE_GUARD | PAGE_NOACCESS))) {
                if (!out.empty() && out.back().end == at)
                    out.back().end = end;
                else
                    out.push_back({at, end});
            }
            at = end;
        }
}

// Runs a function of a script library, as VISE's story flow does (core/src/story_flow.cpp).
bool script_call(uint64_t vm, uint64_t program, uint32_t offset, const uint64_t* args, uint32_t count, uint64_t* result, uint32_t cells)
{
    struct Function {
        uint32_t offset, zero;
        uint64_t program;
    } f{offset, 0, program};
    using Call = void (*)(uint64_t, Function*, uint32_t, const uint64_t*, uint64_t*, uint32_t);
    auto* state = reinterpret_cast<volatile uint8_t*>(vm + 0x10);
    const uint8_t before = *state;
    *state = 1;
    reinterpret_cast<Call>(image + kCallRva)(vm, &f, count, args, result, cells);
    const bool done = *state == 2;
    *state = before;
    return done;
}

void chosen(uint32_t hash, bool chosen_now) // from the phone's own script: VISE hands it on at its next tick
{
    logf(VISE_LOG_INFO, "nearby secrets: message %08X %s, %d open card(s) changed", hash, chosen_now ? "chosen" : "let go",
         messages.cards_shown);
    char text[48];
    std::snprintf(text, sizeof text, "\"%u %d\"", hash, chosen_now);
    (void)host.emit_event("nearby-secrets:chosen", text, VISE_EVENT_EMIT_DEFERRED);
}

void changed(uint64_t object)
{
    uint64_t args[4]{object}, result[4]{};
    NativeCtx c{args, result, 1, 0};
    reinterpret_cast<Handler*>(image + kChangedRva)(&c);
}

// ---- The hooks ----

struct Hook {
    uint64_t rva;
    uint8_t start[13];
    uint8_t length;
    Handler* detour;
    Handler* game;
    vise_handle_t handle;
};
extern Hook hooks[];
enum { kData, kThreadData, kPeople, kPlaces, kCards, kVersion, kSlots, kActive, kCoords, kOff, kSet, kName, kPicture, kHooks };

int32_t ask(int which) // a native without arguments, from the game itself
{
    uint64_t none[4]{}, result[4]{};
    NativeCtx c{none, result, 0, 0};
    hooks[which].game(&c);
    return static_cast<int32_t>(result[0]);
}

template <int Which, class F>
void detour(NativeCtx* c, F&& answer)
{
    if (!on || c->arg_count < 0 || !c->result || !answer(c))
        hooks[Which].game(c);
}
void on_data(NativeCtx* c) { detour<kData>(c, [](auto* x) { return messages.message_data(x); }); }
void on_thread(NativeCtx* c) { detour<kThreadData>(c, [](auto* x) { return messages.thread_data(x, ask(kSlots)); }); }
void on_people(NativeCtx* c) { detour<kPeople>(c, [](auto* x) { return messages.participants(x); }); }
void on_places(NativeCtx* c) { detour<kPlaces>(c, [](auto* x) { return messages.places(x); }); }
void on_cards(NativeCtx* c) { detour<kCards>(c, [](auto* x) { return messages.cards(x); }); }
void on_active(NativeCtx* c) { detour<kActive>(c, [](auto* x) { return messages.waypoint_active(x); }); }
void on_coords(NativeCtx* c) { detour<kCoords>(c, [](auto* x) { return messages.waypoint_coords(x); }); }
void on_name(NativeCtx* c) { detour<kName>(c, [](auto* x) { return messages.person_name(x); }); }
void on_picture(NativeCtx* c) { detour<kPicture>(c, [](auto* x) { return messages.person_picture(x); }); }
void on_off(NativeCtx* c) // these two return nothing
{
    if (!on || c->arg_count < 0 || !messages.waypoint_off(c))
        hooks[kOff].game(c);
}
void on_set(NativeCtx* c)
{
    if (!on || c->arg_count < 0 || !messages.waypoint_set(c))
        hooks[kSet].game(c);
}
void on_version(NativeCtx* c)
{
    hooks[kVersion].game(c);
    if (on && c->arg_count >= 0 && c->result && ask(kSlots) > 0)
        *c->result = static_cast<uint64_t>(static_cast<int64_t>(messages.version(static_cast<int32_t>(*c->result))));
}
void on_slots(NativeCtx* c)
{
    hooks[kSlots].game(c);
    if (on && c->arg_count >= 0 && c->result)
        *c->result = static_cast<uint64_t>(messages.slots(static_cast<int32_t>(*c->result)));
}

// How the functions begin.
#define START_A {0x56, 0x57, 0x48, 0x83, 0xEC, 0x28, 0x83, 0x79, 0x10, 0x00, 0x48, 0x89, 0xCE}, 13
#define START_B {0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x30, 0x83, 0x79, 0x10, 0x00, 0x48, 0x89}, 13
#define START_C {0x56, 0x48, 0x83, 0xEC, 0x20, 0x83, 0x79, 0x10, 0x00, 0x78, 0x21}, 11
Hook hooks[] = {
    {0x03CD34F0, START_A, &on_data, nullptr, {}},      // MISC::_GET_TEXT_MESSAGE_DATA
    {0x03CD2490, START_A, &on_thread, nullptr, {}},    // MISC::_GET_MESSAGE_THREAD_DATA
    {0x03CD35A0, START_B, &on_people, nullptr, {}},      // MISC::_GET_TEXT_MESSAGE_THREAD_PARTICIPANTS
    {0x03CD2360, START_B, &on_places, nullptr, {}},      // MISC::_GET_LINKED_ITEMS
    {0x03CD23C0, START_B, &on_cards, nullptr, {}},       // MISC::_GET_LINKED_KEYS
    {0x03CD34A0, START_A, &on_version, nullptr, {}},   // MISC::_GET_TEXT_MESSAGE_DATA_VERSION
    {0x03CD3550, START_A, &on_slots, nullptr, {}},     // MISC::_GET_TEXT_MESSAGE_SLOT_COUNT
    {0x044C0DE0, START_A, &on_active, nullptr, {}},    // MAP::IS_WAYPOINT_ACTIVE
    {0x044BE440, START_B, &on_coords, nullptr, {}},        // MAP::_GET_WAYPOINT_COORDS
    {0x044C4050, START_C, &on_off, nullptr, {}},         // MAP::SET_WAYPOINT_OFF
    {0x044C3730, START_A, &on_set, nullptr, {}},       // HUD::_SET_NEW_WAYPOINT_AT_COORD
    {0x04BCDF80, START_A, &on_name, nullptr, {}},      // PERSCHAR::_GET_PERSCHAR_NAME
    {0x04BCDD30, START_A, &on_picture, nullptr, {}},   // PERSCHAR::_GET_PERSCHAR_DISPLAY_NAME (a picture)
};
static_assert(sizeof hooks / sizeof *hooks == kHooks);

// ---- Events ----

std::string text_of(vise_str_view_t payload) // a JSON string without anything to unescape
{
    std::string s(payload.data ? payload.data : "", payload.data ? payload.len : 0);
    return s.size() >= 2 && s.front() == '"' && s.back() == '"' ? s.substr(1, s.size() - 2) : std::string();
}

void VISE_CALL on_words(void*, vise_str_view_t, vise_str_view_t payload)
{
    unsigned name = 0, old = 0;
    unsigned long long picture = 0;
    if (std::sscanf(text_of(payload).c_str(), "%u %u %llx", &name, &old, &picture) == 3)
        messages.set_words(old, name, picture);
}
void VISE_CALL on_define(void*, vise_str_view_t, vise_str_view_t payload)
{
    const std::string all = text_of(payload);
    for (size_t at = 0; at < all.size();) {
        size_t end = all.find(';', at);
        end = end == std::string::npos ? all.size() : end;
        const std::string one = all.substr(at, end - at);
        at = end + 1;
        unsigned hash = 0, text = 0, card = 0, shown = 0;
        double x = 0, y = 0, z = 0;
        int picked = 0;
        const int n = std::sscanf(one.c_str(), "%u %u %u %u %lf %lf %lf %d", &hash, &text, &card, &shown, &x, &y, &z, &picked);
        if ((n != 2 && n != 8) || !tips::Messages::ours(hash)) {
            logf(VISE_LOG_WARN, "nearby secrets: a message was not understood: %s", one.c_str());
            continue;
        }
        messages.define(hash, text, n == 8, card, shown, static_cast<float>(x), static_cast<float>(y), static_cast<float>(z), picked != 0);
    }
}
void VISE_CALL on_send(void*, vise_str_view_t, vise_str_view_t payload)
{
    unsigned hash = 0;
    int quiet = 0;
    if (std::sscanf(text_of(payload).c_str(), "%u %d", &hash, &quiet) != 2 || !tips::Messages::ours(hash))
        return;
    const tips::Sent sent = on ? messages.send(hash, quiet != 0, ask(kSlots)) : tips::Sent::failed;
    const char* names[] = {"ok", "later", "twice", "failed"};
    if (sent == tips::Sent::ok)
        logf(VISE_LOG_INFO, "nearby secrets: message %08X sent, %d of his in the save data, stand-in %08X", hash,
             messages.kept, messages.stand_in());
    else if (sent != tips::Sent::later)
        logf(VISE_LOG_WARN, "nearby secrets: message %08X not sent: %s", hash, messages.why);
    else {
        static std::string said;
        if (said != messages.why)
            logf(VISE_LOG_INFO, "nearby secrets: message %08X waits: %s", hash, messages.why);
        said = messages.why;
    }
    char text[48];
    std::snprintf(text, sizeof text, "\"%u %s\"", hash, names[static_cast<int>(sent)]);
    (void)host.emit_event("nearby-secrets:sent", text);
}
void VISE_CALL on_who(void*, vise_str_view_t, vise_str_view_t payload) { messages.set_player(text_of(payload) == "1"); }
void VISE_CALL on_forget(void*, vise_str_view_t, vise_str_view_t) { messages.forget(); }
void VISE_CALL on_tend(void*, vise_str_view_t, vise_str_view_t payload)
{
    unsigned want = 0, label = 0, again = 0;
    if (!on || std::sscanf(text_of(payload).c_str(), "%u %u %u", &want, &label, &again) != 3)
        return;
    static std::string said;
    const auto say = [](vise_log_level_t level, const std::string& what) {
        if (said != what)
            logf(level, "nearby secrets: %s", what.c_str());
        said = what;
    };
    int deleted = 0;
    const tips::Sent tidy = messages.tidy(ask(kSlots), deleted);
    if (deleted)
        logf(VISE_LOG_INFO, "nearby secrets: %d old message(s) deleted", deleted);
    std::string why = tidy == tips::Sent::ok ? "" : messages.why;
    const tips::Pinned pin = messages.pin(want != 0, label, again != 0, ask(kSlots));
    const char* names[] = {"yes", "no", "later", "failed"};
    if (pin == tips::Pinned::yes || pin == tips::Pinned::no)
        say(VISE_LOG_INFO, std::string(want ? "he is among the reminders" : "he is not among the reminders") +
                               (want ? messages.direct ? ", opening his conversation" : ", opening the list" : "") + (why.empty() ? "" : "; " + why));
    else
        say(pin == tips::Pinned::failed ? VISE_LOG_WARN : VISE_LOG_INFO, std::string("reminders: ") + messages.why);
    char text[48];
    // A save not looked at yet counts as something left to delete.
    std::snprintf(text, sizeof text, "\"%d %s\"", tidy == tips::Sent::later ? -1 : deleted, names[static_cast<int>(pin)]);
    (void)host.emit_event("nearby-secrets:tended", text);
}
void VISE_CALL on_away(void*, vise_str_view_t, vise_str_view_t)
{
    if (!on)
        return;
    const bool asked = messages.put_away();
    logf(VISE_LOG_INFO, "nearby secrets: phone: %s", asked ? "put away" : messages.why);
    if (asked)
        (void)host.emit_event("nearby-secrets:leaving", "\"\"");
}
void VISE_CALL on_pick(void*, vise_str_view_t, vise_str_view_t payload)
{
    unsigned hash = 0;
    int picked = 0;
    if (std::sscanf(text_of(payload).c_str(), "%u %d", &hash, &picked) == 2)
        messages.pick(hash, picked != 0);
}
void VISE_CALL on_hello(void*, vise_str_view_t, vise_str_view_t)
{
    if (on)
        (void)host.emit_event("nearby-secrets:ready", std::string("\"") + kModVersion + "\"");
    else if (!off.empty())
        (void)host.emit_event("nearby-secrets:off", "\"" + off + "\"");
}

// ---- Start ----

void give_up(const char* format, ...) // the script then writes on the screen
{
    char text[300];
    va_list args;
    va_start(args, format);
    std::vsnprintf(text, sizeof text, format, args);
    va_end(args);
    off = text;
    logf(VISE_LOG_WARN, "nearby secrets: %s; his messages are off", text);
}

bool find_game()
{
    vise_target_image_info_v1 target{};
    target.size = sizeof target;
    if (host.target_image(&target) != VISE_OK || !target.base_address) {
        give_up("the game was not recognised");
        return false;
    }
    image = target.base_address;
    image_size = target.image_size;
    if (image_size <= kHeapRva) {
        give_up("the game is smaller than build 1.0.2.1");
        return false;
    }
    const auto* call = reinterpret_cast<const uint8_t*>(image + kCallRva);
    const tips::Call found = tips::script_call_at(call);
    if (found == tips::Call::other) {
        char bytes[3 * tips::kCallKnown + 1]{};
        for (size_t i = 0; i < tips::kCallKnown; ++i)
            std::snprintf(bytes + 3 * i, 4, " %02X", call[i]);
        give_up("the function at %llX is not that of build 1.0.2.1:%s", static_cast<unsigned long long>(kCallRva), bytes);
        return false;
    }
    if (found == tips::Call::hooked)
        logf(VISE_LOG_INFO, "nearby secrets: the function at %llX is hooked by the runner or another mod; going through it",
             static_cast<unsigned long long>(kCallRva));
    messages.env = {&readable, &script_machine, &heap_parts, &young_part, &script_call, &chosen, nullptr, nullptr};
    if (std::memcmp(reinterpret_cast<const void*>(image + kChangedRva), kChangedStart, sizeof kChangedStart) == 0)
        messages.env.changed = &changed;
    else
        host.log(VISE_LOG_WARN, "nearby secrets: an open conversation will not show a choice until it is opened again");
    return true;
}

// Those that are in place already wait for the rest. VISE cannot hook a function while a thread is in its first bytes and
// says to try again later.
void hook_game()
{
    constexpr int most = 60;
    ++tries;
    for (Hook& k : hooks) {
        if (vise_handle_valid(k.handle))
            continue;
        vise_hook_desc_v1 d{};
        d.size = sizeof d;
        d.target_rva = k.rva;
        d.detour = reinterpret_cast<void*>(k.detour);
        d.original = reinterpret_cast<void**>(&k.game);
        d.expected = k.length ? k.start : nullptr;
        d.expected_len = k.length;
        const auto st = host.register_hook(&d, &k.handle);
        if (st == VISE_OK)
            continue;
        if (st == VISE_ERR_UNAVAILABLE && tries < most) {
            if (tries == 1)
                logf(VISE_LOG_INFO, "nearby secrets: the function at %llX is busy, trying again", static_cast<unsigned long long>(k.rva));
            return;
        }
        // All or nothing: half of the answers would leave the game with a message it knows only half of.
        for (Hook& done : hooks)
            if (vise_handle_valid(done.handle)) {
                (void)host.unregister_hook(done.handle);
                done.handle = {};
            }
        give_up("the function at %llX cannot be hooked (status %d, %s)", static_cast<unsigned long long>(k.rva), static_cast<int>(st),
                st == VISE_ERR_ALREADY_REGISTERED ? "another VISE plugin has it" : st == VISE_ERR_UNAVAILABLE ? "busy all the time"
                                                                                : "not as in build 1.0.2.1, or hooked by something else");
        return;
    }
    on = true;
    logf(VISE_LOG_INFO, "nearby secrets %s: his conversation is ready", kModVersion);
}
void VISE_CALL on_tick(void*, double dt)
{
    static double wait = 0;
    if (on || !off.empty() || (wait += dt) < 1)
        return;
    wait = 0;
    hook_game();
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* api, vise_plugin_info_v1* info)
{
    const vise::Host h(api);
    if (const auto st = h.check(); st != VISE_OK)
        return st;
    if (host)
        return VISE_ERR_ALREADY_REGISTERED;
    if (const auto st = vise::fill_info(info, "nearby-secrets", kModVersion, "Nearby Secrets contributors"); st != VISE_OK)
        return st;
    host = h;
    vise_handle_t ignored{};
    (void)host.subscribe_event("nearby-secrets:words", &on_words, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:define", &on_define, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:who", &on_who, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:send", &on_send, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:pick", &on_pick, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:forget", &on_forget, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:tend", &on_tend, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:away", &on_away, nullptr, &ignored);
    (void)host.subscribe_event("nearby-secrets:hello", &on_hello, nullptr, &ignored);
    if (find_game())
        hook_game();
    if (!on && off.empty() && host.register_tick(&on_tick, nullptr, &ignored) != VISE_OK)
        give_up("the game was busy, and VISE gives no ticks to try again");
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* api)
{
    if (host.get() == api)
        on = false;
}
