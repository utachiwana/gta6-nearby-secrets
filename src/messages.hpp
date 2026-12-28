// A conversation of our own in the phone of GTA VI 1.0.2.1.
//
// The game's scripts learn everything about a text message from a few natives: what it is, whose conversation it
// belongs to, who takes part, which place it shows. Those natives are hooked (plugin.cpp), and this file answers for
// our conversation. It is one for both characters: the game puts a conversation on the phone of everyone who takes part.
// A message is sent by the game's own function, so it comes with the game's sound and notification, is unread at first
// and is saved like any other.
//
// The save. The messages live in one array of slots, a run of them per conversation. Ours comes after all of the
// game's, so nothing of the game's moves. The number of the data's version is another one too: a save made without the
// mod is rebuilt by the game's own update code when it is loaded (that gives the array its extra room), and a save
// made with the mod is rebuilt again when it is loaded without it, which drops the messages the game does not know.
//
// No Windows here: everything about memory and the script machine comes through Env, so tests/ runs this file on a
// made-up game.
#pragma once

#include <atomic>
#include <cstdint>
#include <cstring>
#include <memory>
#include <mutex>
#include <unordered_map>
#include <vector>

namespace tips {

struct NativeCtx {
    uint64_t* args;
    uint64_t* result;
    int32_t arg_count; // below zero: the game asks for the native's hash, not for the native
    int32_t reserved;
};

constexpr uint32_t joaat(const char* s)
{
    uint32_t h = 0;
    for (; *s; ++s) {
        h += static_cast<uint8_t>(*s >= 'A' && *s <= 'Z' ? *s + 32 : *s);
        h += h << 10;
        h ^= h >> 6;
    }
    h += h << 3;
    h ^= h >> 11;
    return h + (h << 15);
}

// The upper 12 bits of our messages; the rest is a serial number. The first build had a conversation for each character, numbered
// 0x57E.....: the game drops those when it loads such a save, as it does without the mod.
constexpr uint32_t kPrefix = 0x57F00000u, kPrefixMask = 0xFFF00000u;
// This name and the one of the reminder are from the mod's working name: they are in saves, so they stay.
constexpr uint32_t kThread = joaat("street_tips_conversation");
constexpr uint32_t kPlayer[2] = {joaat("player_jason"), joaat("player_lucia")};
constexpr int32_t kRun = 64;            // saved slots of the conversation
constexpr int kKeep = 56;               // messages kept in it: the oldest goes when the next one comes
constexpr int32_t kVersion = 0x53540101; // added to the version of the game's data
constexpr uint32_t kPlaceCard = 0x04000000u, kShortTyping = 0x200u; // flags of a message

// Script types by their hashes, and functions of the script library `shared` by their offsets.
constexpr uint64_t kModelType = 0x8AA3A8529A0B53B0ull, kOwnerType = 0x01822F87B44ADA98ull,
                   kListsType = 0x95C0B0401FF5DD18ull, kContactsType = 0x9060DBE9DC0BF0C9ull;
constexpr uint64_t kCardType = 0xBF5E4BB31863F4BBull; // of `gamemodes`: a place shown in an open conversation, its words at 0x10
constexpr uint32_t kScreensProgram = joaat("gamemodes"); // the phone's screens and the notifications
constexpr uint32_t kSharedProgram = 0x08D17348u, kStoryProgram = 0x5B5EEFFEu, kSharedCode = 10298695u;
constexpr uint32_t kSend = 0x6E57ED, kDelete = 0x32271C, kKnown = 0x343CC0, kPhone = 0x343DBF;
// The reminders on the phone's home screen: one list for each character, made anew whenever a save is loaded.
constexpr uint64_t kRemindersType = 0xE44199CED817E6F0ull, kReminderListType = 0x7BD93274EDF8583Full;
constexpr uint32_t kMakeReminder = 0x2659D9, kAddReminder = 0x54EF09, kDropReminder = 0x54F0FB;
constexpr uint32_t kMessagesApp = 0xDE4C1007u; // the app a reminder opens
constexpr uint32_t kReminder = joaat("street_tips_reminder");
constexpr uint64_t kMessagesIcon = 0x3656CF6A2E116706ull; // the small picture the game gives such reminders
// What makes a reminder of an unread message, in `gamemodes.story000`. Its two functions want an object that holds the
// number of a message: the list of a conversation gives one.
constexpr uint32_t kGameModesProgram = 0x0E8E47D1u, kGameModesCode = 4507087u;
constexpr uint64_t kUnreadType = 0xBA1A76B5C6390D00ull, kThreadListType = 0x37FBC8516B7EF210ull;
constexpr uint32_t kIsUnread = 0x15E3A0, kWasRead = 0x15E9C8, kBoxMessage = 0x13E1F0;
// What holds the phone: its function for putting it away is the one the game calls itself.
constexpr uint64_t kHolderType = 0xA9F90F25011700E2ull;
constexpr uint32_t kPutAway = 0x94F07D;
constexpr size_t kReminderCells = 10; // {id, what the app is told, app | name, text, -, -, picture, badge, -, -}
constexpr uint64_t kHeader = 0x00FFFFFFFFFFFFFFull;

// People of the story. The game names a conversation only when its other side is among the player's contacts, so one
// of those stands in for ours; the name and the picture shown are ours.
constexpr uint32_t kPeople[] = {
    joaat("boobie"), joaat("drequan"), joaat("randy"), joaat("raul"), joaat("brian"), joaat("cal"), joaat("karim"),
    joaat("nicole"), joaat("billy"), joaat("andy"), joaat("andrea"), joaat("andres"), joaat("annabelle"),
    joaat("bailey"), joaat("chester"), joaat("danny"), joaat("donnie"), joaat("dook"), joaat("dunk"), joaat("felipe"),
    joaat("freddie"), joaat("giorgio"), joaat("jeremy"), joaat("joey"), joaat("kat"), joaat("kenton"), joaat("kirk"),
    joaat("kyle"), joaat("levi"), joaat("linda"), joaat("liz"), joaat("mattia"), joaat("noah"), joaat("raina"),
    joaat("rb_shaw"), joaat("roxy"), joaat("santino"), joaat("shanese"), joaat("sparky"), joaat("tyrone"),
    joaat("valentina"), joaat("vicki"), joaat("wyman"), joaat("yolanda"), joaat("zach"), 0x3A5A51D5u, 0x2A1F61B7u,
    0xC3990870u, 0x2C83E35Cu, 0x3BF4D69Fu,
};

struct Range {
    uint64_t begin, end;
};

struct Env {
    bool (*readable)(uint64_t at, size_t size) = nullptr;
    uint64_t (*vm)() = nullptr;                        // the script machine of this thread, 0 for none
    void (*heaps)(std::vector<Range>& out) = nullptr;  // the readable parts of the script heap
    Range (*young)() = nullptr;                        // the part of it where objects do not stay in place
    bool (*call)(uint64_t vm, uint64_t program, uint32_t offset, const uint64_t* args, uint32_t count,
                 uint64_t* result, uint32_t cells) = nullptr; // runs a script function, false when it did not finish
    void (*selected)(uint32_t message, bool on) = nullptr; // the player chose the place of a message
    void (*changed)(uint64_t object) = nullptr;            // tells the game's screens to read an object again
    void (*log)(const char* text) = nullptr;
};

template <class T>
T load(uint64_t at)
{
    T v;
    std::memcpy(&v, reinterpret_cast<const void*>(at), sizeof v);
    return v;
}

struct Message {
    alignas(16) uint8_t record[48]{}; // as the game's own table has it
    alignas(16) float pos[4]{};
    uint32_t card[2]{}; // the words on the place: not on the map, on the map
    uint32_t hash = 0;
    bool picked = false;
    bool known = false; // the script has said what it is

    template <class T>
    void put(size_t at, T v)
    {
        std::memcpy(record + at, &v, sizeof v);
    }
};

enum class Sent { ok, later, twice, failed };
enum class Pinned { yes, no, later, failed };

class Messages {
public:
    Env env;
    uint32_t name_label = 0, old_label = 0; // his name; the words of a message we know nothing of any more
    uint64_t picture = 0;
    const char* why = ""; // why the last send() did not work
    int kept = 0;         // after a send: how many messages of his the save data holds; 0: the new one is not there

    static bool ours(uint32_t hash) { return (hash & kPrefixMask) == kPrefix && (hash & ~kPrefixMask) != 0u; }

    // Who is played now: 0 for Jason, 1 for Lucia.
    void set_player(int who) { who_ = who; }

    void define(uint32_t hash, uint32_t text, bool place, uint32_t card, uint32_t card_on, float x, float y, float z, bool picked)
    {
        std::lock_guard guard(lock_);
        Message& m = at(hash);
        by_place_.erase(place_key(m));
        m.put<uint32_t>(0x10, text);
        m.put<uint32_t>(0x28, place ? kPlaceCard | kShortTyping : kShortTyping);
        m.card[0] = card, m.card[1] = card_on;
        m.known = true;
        m.pos[0] = x, m.pos[1] = y, m.pos[2] = z;
        m.picked = picked;
        if (place)
            by_place_[place_key(m)] = &m;
    }
    void pick(uint32_t hash, bool on)
    {
        uint32_t was = 0, now = 0;
        {
            std::lock_guard guard(lock_);
            const auto it = all_.find(hash);
            if (it == all_.end())
                return;
            if (it->second->picked != on && hash == last_chosen_) // the phone may still show what the player chose
                was = it->second->card[!on], now = it->second->card[on];
            it->second->picked = on;
        }
        show_card(was, now);
    }
    // The script has started over: nothing is known of any message, and tidy() takes them all.
    void forget()
    {
        std::lock_guard guard(lock_);
        for (auto& [hash, m] : all_) {
            m->known = m->picked = false;
            m->put<uint32_t>(0x10, old_label);
            m->put<uint32_t>(0x28, kShortTyping);
        }
        by_place_.clear();
    }
    void set_words(uint32_t old, uint32_t name, uint64_t image)
    {
        std::lock_guard guard(lock_);
        old_label = old, name_label = name, picture = image;
    }

    // ---- What the natives answer. Each returns true when it answered and the game's own must not run. ----

    bool message_data(const NativeCtx* c)
    {
        const uint32_t hash = static_cast<uint32_t>(c->args[0]);
        note_model();
        if (!ours(hash))
            return false;
        std::lock_guard guard(lock_);
        Message& m = at(hash);
        m.put<uint32_t>(0x14, stand_in_[who_]);
        if (!m.known) // read while a save was loading, maybe before his words were here
            m.put<uint32_t>(0x10, old_label);
        if (c->args[1])
            *reinterpret_cast<uint8_t*>(c->args[1]) = 1;
        *c->result = reinterpret_cast<uint64_t>(m.record);
        return true;
    }
    bool thread_data(const NativeCtx* c, int32_t game_slots)
    {
        if (static_cast<uint32_t>(c->args[0]) != kThread)
            return false;
        uint8_t* r = thread_;
        const auto put = [r](size_t at, auto v) { std::memcpy(r + at, &v, sizeof v); };
        put(0x00, picture);
        put(0x08, kThread);
        put(0x0C, name_label);
        put(0x18, game_slots);
        put(0x1C, kRun);
        if (c->args[1])
            *reinterpret_cast<uint8_t*>(c->args[1]) = 1;
        *c->result = reinterpret_cast<uint64_t>(r);
        return true;
    }
    // Both characters take part, so both have the conversation on their phones and among the reminders. But the screens
    // show three people as a group, and the story has the partner react to a message: those hear of two, him first, for
    // they take the first one who is not the player for the other side.
    bool participants(const NativeCtx* c)
    {
        if (static_cast<uint32_t>(c->args[0]) != kThread)
            return false;
        const int who = who_;
        if (asks_for_two()) {
            two_[0] = stand_in_[who], two_[1] = kPlayer[who];
            return span(c, two_, 2, 4);
        }
        all_people_[0] = kPlayer[0], all_people_[1] = kPlayer[1], all_people_[2] = stand_in_[who];
        return span(c, all_people_, 3, 4);
    }
    bool places(const NativeCtx* c)
    {
        const uint32_t hash = static_cast<uint32_t>(c->args[0]);
        if (!ours(hash))
            return false;
        std::lock_guard guard(lock_);
        Message& m = at(hash);
        return span(c, m.pos, has_place(m), 16);
    }
    bool cards(const NativeCtx* c)
    {
        const uint32_t hash = static_cast<uint32_t>(c->args[0]);
        if (!ours(hash))
            return false;
        std::lock_guard guard(lock_);
        Message& m = at(hash);
        return span(c, &m.card[m.picked], has_place(m), 4);
    }
    static int32_t version(int32_t game) { return game + kVersion; }
    static int32_t slots(int32_t game) { return game > 0 ? game + kRun : game; }

    // The phone treats a place as chosen when the waypoint is on it. Ours is chosen when its circle is on the map.
    bool waypoint_active(const NativeCtx* c)
    {
        std::lock_guard guard(lock_);
        const Message* m = in_frames(1);
        if (!m)
            return false;
        *c->result = m->picked;
        return true;
    }
    bool waypoint_coords(const NativeCtx* c)
    {
        std::lock_guard guard(lock_);
        const Message* m = in_frames(1);
        if (!m || !m->picked)
            return false;
        c->result[0] = place_key(*m);
        uint32_t z;
        std::memcpy(&z, &m->pos[2], 4);
        c->result[1] = z;
        return true;
    }
    bool waypoint_set(const NativeCtx*) { return choose(true); }
    bool waypoint_off(const NativeCtx*) { return choose(false); }

    // The name and the picture of the one who stands in, asked for because of a message of ours.
    bool person_name(const NativeCtx* c)
    {
        std::lock_guard guard(lock_);
        if (!stands_in(c) || !name_label || !in_frames(5))
            return false;
        *c->result = static_cast<uint64_t>(static_cast<int64_t>(static_cast<int32_t>(name_label)));
        return true;
    }
    bool person_picture(const NativeCtx* c)
    {
        std::lock_guard guard(lock_);
        if (!stands_in(c) || !picture || !in_frames(5))
            return false;
        *c->result = picture;
        return true;
    }

    // ---- Sending. On the script thread, between two runs of the story script. ----

    // `quiet`: without the sound and the notification, as it comes right after another one.
    Sent send(uint32_t hash, bool quiet, int32_t game_slots)
    {
        uint64_t vm = 0, shared = 0;
        if (const Sent s = ready(vm, shared); s != Sent::ok)
            return s;
        uint64_t model = locate();
        if (!model)
            return Sent::later;

        std::vector<uint32_t> run;
        if (!read_run(model, game_slots, run))
            return no("the save has no room for his messages", Sent::failed);
        for (const uint32_t h : run)
            if (h == hash)
                return no("already sent", Sent::twice);
        for (size_t old = 0; run.size() - old >= static_cast<size_t>(kKeep); ++old) {
            const uint64_t args[] = {model, run[old]};
            uint64_t gone = 0;
            if (!env.call(vm, shared, kDelete, args, 2, &gone, 1))
                return no("an old message could not be deleted", Sent::failed);
            if (!(model = locate())) // the call may have moved it
                return Sent::later;
        }

        if (const Sent s = find_stand_in(vm, shared, model); s != Sent::ok)
            return s;

        // What the game's missions send: unread (4096), with a notification (the byte at 13).
        const uint64_t args[] = {model, hash | 0x0010000000000000ull, 4096ull | (quiet ? 0ull : 1ull << 40), 0};
        uint64_t got = 0;
        if (!env.call(vm, shared, kSend, args, 4, &got, 1))
            return no("the game's send function did not finish", Sent::failed);
        if (static_cast<uint32_t>(got) != hash)
            return no("the game did not take the message", Sent::failed);
        why = "";
        run.clear();
        kept = 0;
        if ((model = locate()) && read_run(model, game_slots, run))
            for (const uint32_t h : run)
                kept = h == hash ? static_cast<int>(run.size()) : kept;
        return Sent::ok;
    }

    // ---- Like sending: on the script thread, between two runs of the story script. ----

    // Deletes his messages the script has said nothing about: it has started over, or the save is an old one. A few at a
    // time; `deleted` is how many went.
    Sent tidy(int32_t game_slots, int& deleted)
    {
        deleted = 0;
        uint64_t vm = 0, shared = 0;
        if (const Sent s = ready(vm, shared); s != Sent::ok)
            return s;
        uint64_t model = locate();
        if (!model)
            return Sent::later;
        std::vector<uint32_t> run;
        if (!read_run(model, game_slots, run))
            return no("the save has no room for his messages", Sent::failed);
        for (const uint32_t hash : run) {
            if (!ours(hash) || is_known(hash))
                continue;
            if (deleted == 8)
                return Sent::ok;
            const uint64_t args[] = {model, hash};
            uint64_t gone = 0;
            if (!env.call(vm, shared, kDelete, args, 2, &gone, 1) || !static_cast<uint8_t>(gone))
                return no("an old message could not be deleted", Sent::failed);
            ++deleted;
            if (!(model = locate())) // the call may have moved it
                return Sent::later;
        }
        if (!run.empty())
            (void)find_stand_in(vm, shared, model); // the one played now may know other people than the one before
        return Sent::ok;
    }

    // Keeps him among the reminders of both characters once he has written, or takes him out. `again`: also try once more to
    // have the reminder open his conversation.
    Pinned pin(bool want, uint32_t text, bool again, int32_t game_slots)
    {
        uint64_t vm = 0, shared = 0;
        if (const Sent s = ready(vm, shared); s != Sent::ok)
            return s == Sent::failed ? Pinned::failed : Pinned::later;
        const uint64_t root = load<uint64_t>(vm + 0x20);
        if (!reminders_class_ && !(reminders_class_ = find_type(root, kSharedProgram, kRemindersType)))
            return no("the class of the reminders was not found", Pinned::later);
        if (!unread_class_ && (unread_class_ = find_type(root, kGameModesProgram, kUnreadType))) {
            const uint64_t program = load<uint64_t>(unread_class_ + 0x50);
            if (!env.readable(program, 0x100) || load<uint32_t>(program + 0xF8) != kGameModesCode)
                unread_class_ = 0;
        }
        const uint64_t model = locate();
        if (!model)
            return Pinned::later;
        std::vector<uint32_t> run;
        const bool wrote = read_run(model, game_slots, run) && !run.empty();
        if (as_it_should_be(want, wrote, text, again)) // nearly always; looking through the memory takes time
            return want ? Pinned::yes : Pinned::no;
        // More than one set after a save is loaded again. The old ones are of no use to the game, and changing them does no
        // harm. A call may move a set, so each is looked up again by its place among them.
        size_t sets = 0;
        for (size_t n = 0; n < (sets = find_all(reminders_class_).size()) && n < 6; ++n)
            for (int who = 0; who < 2; ++who) {
                const Pinned done = want ? put_in(vm, shared, n, who, wrote, text, again) : take_out(vm, shared, n, who);
                if (done == Pinned::failed)
                    return done;
            }
        if (!sets)
            return no("the reminders are not in memory yet", Pinned::later);
        direct = true;
        for (const uint64_t set : find_all(reminders_class_))
            for (int who = 0; who < 2; ++who) {
                const Rows r = rows(set, who);
                if (r.list && want && wrote && (!r.mine || !opens(r.mine)))
                    direct = false;
            }
        return want ? Pinned::yes : Pinned::no;
    }
    // Has the player put the phone away. It takes a moment; false when it could not be asked for now.
    bool put_away()
    {
        uint64_t vm = 0, shared = 0;
        if (ready(vm, shared) != Sent::ok)
            return false;
        if (!holder_class_ && !(holder_class_ = find_type(load<uint64_t>(vm + 0x20), kSharedProgram, kHolderType)))
            return no("what holds the phone was not found", false);
        size_t asked = 0;
        const auto holder = [&](size_t n) -> uint64_t { // a call may move them
            const std::vector<uint64_t> all = find_all(holder_class_, 0x60);
            return n < all.size() ? all[n] : 0;
        };
        for (uint64_t one; asked < 4 && (one = holder(asked)) != 0; ++asked) {
            uint64_t ignored = 0;
            if (!env.call(vm, shared, kPutAway, &one, 1, &ignored, 1))
                return no("the phone could not be put away", false);
        }
        return asked > 0 || no("nothing holds the phone", false);
    }
    bool direct = false; // after pin(): the reminder opens his conversation, not the list of all of them

    uint32_t stand_in() const { return stand_in_[who_]; }
    int cards_shown = -1; // after a choice: how many open cards got their new words

private:
    std::mutex lock_;
    std::unordered_map<uint32_t, std::unique_ptr<Message>> all_;
    std::unordered_map<uint64_t, Message*> by_record_, by_place_;
    alignas(16) uint8_t thread_[32]{};
    alignas(16) uint32_t two_[2]{}, all_people_[3]{};
    std::atomic<int> who_{0};
    uint32_t stand_in_[2] = {joaat("randy"), joaat("randy")}; // for each character: they know different people
    uint64_t model_class_ = 0;
    uint32_t last_chosen_ = 0;
    uint32_t mark_ = 0; // of the save data in use, see note_model()
    uint64_t reminders_class_ = 0, unread_class_ = 0, holder_class_ = 0;

    template <class R>
    R no(const char* reason, R result)
    {
        why = reason;
        return result;
    }
    bool is_known(uint32_t hash)
    {
        std::lock_guard guard(lock_);
        const auto it = all_.find(hash);
        return it != all_.end() && it->second->known;
    }
    // The script machine, when it is the story script's turn, and the script library.
    Sent ready(uint64_t& vm, uint64_t& shared)
    {
        vm = env.vm();
        if (!vm || !env.readable(vm, 0x98) || load<uint8_t>(vm + 0x10) != 1)
            return no("no script machine", Sent::later);
        const uint64_t root = load<uint64_t>(vm + 0x20);
        if (!env.readable(root, 0x150) || load<uint32_t>(root + 0x10) != kStoryProgram)
            return no("not the story script", Sent::later);
        if (!model_class_ && !(model_class_ = find_type(root, kSharedProgram, kModelType)))
            return no("the class of the phone's messages was not found", Sent::later);
        shared = load<uint64_t>(model_class_ + 0x50);
        if (!env.readable(shared, 0x100) || load<uint32_t>(shared + 0x10) != kSharedProgram ||
            load<uint32_t>(shared + 0xF8) != kSharedCode)
            return no("the game's scripts are of another version", Sent::failed);
        return Sent::ok;
    }
    // Someone the character played now has among the contacts.
    Sent find_stand_in(uint64_t vm, uint64_t shared, uint64_t model)
    {
        const uint64_t contacts = load<uint64_t>(model + 0x10);
        uint64_t phone = 0;
        if (!env.call(vm, shared, kPhone, &contacts, 1, &phone, 1))
            return no("the phone could not be read", Sent::failed);
        if (static_cast<uint32_t>(phone) == 0)
            return no("the player has no phone now", Sent::later);
        for (const uint32_t person : kPeople) {
            const uint64_t args[] = {contacts, person, static_cast<uint32_t>(phone)};
            uint64_t known = 0;
            if (!env.call(vm, shared, kKnown, args, 3, &known, 1))
                return no("the contacts could not be read", Sent::failed);
            if (static_cast<uint8_t>(known)) {
                stand_in_[who_] = person;
                break;
            }
        }
        return Sent::ok;
    }
    // The objects of a class; `link` is a field of theirs that points to another object, as it does in all that are in use.
    std::vector<uint64_t> find_all(uint64_t type_class, size_t link = 0x18) const
    {
        std::vector<Range> parts;
        env.heaps(parts);
        std::vector<uint64_t> out;
        for (const Range& part : parts)
            for (uint64_t at = part.begin; at + link + 8 <= part.end; at += 8)
                if ((load<uint64_t>(at) & kHeader) == type_class && !(load<uint64_t>(at + link) & 7) && load<uint64_t>(at + link) &&
                    (out.empty() || out.back() != at))
                    out.push_back(at);
        return out;
    }
    // A dictionary of the script machine: an array of {hash, next | key | value} of 24 bytes.
    uint64_t in_map(uint64_t map, uint32_t key, uint64_t type) const
    {
        if (!map || (map & 7) || !env.readable(map, 0x20))
            return 0;
        const uint64_t entries = load<uint64_t>(map + 0x10);
        const uint32_t count = load<uint32_t>(map + 0x18);
        if (!count || count > 1024 || !entries || (entries & 7) || !env.readable(entries, 0x28 + 24ull * count))
            return 0;
        for (uint32_t i = 0; i < count; ++i) {
            const uint64_t entry = entries + 0x28 + 24ull * i;
            if (load<uint32_t>(entry + 8) == key && is(load<uint64_t>(entry + 16), type))
                return load<uint64_t>(entry + 16);
        }
        return 0;
    }
    // A character's reminders in a set: his, and the one the game makes itself for unread messages of his.
    struct Rows {
        uint64_t list = 0, mine = 0, games = 0;
    };
    Rows rows(uint64_t set, int who) const
    {
        Rows r;
        r.list = in_map(load<uint64_t>(set + 0x18), kPlayer[who], kReminderListType);
        if (!r.list)
            return r;
        const uint64_t array = load<uint64_t>(r.list + 8);
        const uint32_t length = load<uint32_t>(r.list + 0x10);
        if (!length || length > 256 || !array || (array & 7) || !env.readable(array, 0x28 + 8 * kReminderCells * length))
            return r;
        for (uint32_t n = length; n-- > 0;) {
            const uint64_t one = array + 0x28 + 8 * kReminderCells * n;
            if (load<uint32_t>(one + 0x10) != kMessagesApp)
                continue;
            if (load<uint32_t>(one) == kReminder)
                r.mine = one;
            else if (load<uint32_t>(one) == kThread)
                r.games = one;
        }
        return r;
    }
    // What the app is told by a reminder: an object with a list. An empty one tells it nothing.
    bool opens(uint64_t row) const
    {
        const uint64_t told = load<uint64_t>(row + 8);
        if (!told || (told & 7) || !env.readable(told, 0x10))
            return false;
        const uint64_t list = load<uint64_t>(told + 8);
        return list && !(list & 7) && env.readable(list, 0x18) && load<uint32_t>(list + 0x10) > 0;
    }
    bool as_it_should_be(bool want, bool wrote, uint32_t text, bool again) const
    {
        const std::vector<uint64_t> all = find_all(reminders_class_);
        for (const uint64_t set : all)
            for (int who = 0; who < 2; ++who) {
                const Rows r = rows(set, who);
                if (!r.list || (want && !r.mine && !wrote))
                    continue;
                if (want ? !r.mine || r.games || (again && !opens(r.mine)) || load<uint32_t>(r.mine + 0x14) != name_label ||
                               load<uint32_t>(r.mine + 0x18) != text || load<uint64_t>(r.mine + 0x30) != picture
                         : r.mine != 0)
                    return false;
            }
        return !all.empty();
    }
    uint64_t nth(size_t n) const
    {
        const std::vector<uint64_t> all = find_all(reminders_class_);
        return n < all.size() ? all[n] : 0;
    }
    bool drop(uint64_t vm, uint64_t shared, size_t n, uint32_t id, int who)
    {
        const uint64_t args[] = {nth(n), id, kMessagesApp, kPlayer[who]};
        uint64_t ignored = 0;
        return args[0] && env.call(vm, shared, kDropReminder, args, 4, &ignored, 1);
    }
    Pinned take_out(uint64_t vm, uint64_t shared, size_t n, int who)
    {
        if (const uint64_t set = nth(n); !set || !rows(set, who).mine)
            return Pinned::no;
        return drop(vm, shared, n, kReminder, who) ? Pinned::no : no("a reminder could not be taken out", Pinned::failed);
    }
    // The game's own answer to an unread message (`read`: to one that was read), for the last one in his conversation.
    bool as_unread(uint64_t vm, uint64_t shared, size_t n, bool read)
    {
        const uint64_t set = nth(n), model = set ? locate() : 0;
        if (!model || !unread_class_)
            return false;
        const auto handler = [&]() -> uint64_t {
            for (const uint64_t one : find_all(unread_class_))
                if (load<uint64_t>(one + 0x18) == nth(n))
                    return one;
            return 0;
        };
        const uint64_t messages = in_map(load<uint64_t>(load<uint64_t>(model + 0x20) + 0x10), kThread, kThreadListType);
        if (!messages || !handler())
            return false;
        const uint32_t count = load<uint32_t>(messages + 0x10);
        if (!count || count > 64)
            return false;
        const uint64_t which[] = {messages, count - 1};
        uint64_t boxed = 0, ignored = 0;
        if (!env.call(vm, shared, kBoxMessage, which, 2, &boxed, 1) || !boxed || (boxed & 7) || !env.readable(boxed, 16) ||
            !ours(load<uint32_t>(boxed + 8)))
            return false;
        const uint64_t args[] = {handler(), boxed};
        return args[0] && env.call(vm, load<uint64_t>(unread_class_ + 0x50), read ? kWasRead : kIsUnread, args, 2, &ignored, 1);
    }
    Pinned put_in(uint64_t vm, uint64_t shared, size_t n, int who, bool wrote, uint32_t text, bool again)
    {
        Rows r;
        const auto look = [&] {
            const uint64_t set = nth(n);
            r = set ? rows(set, who) : Rows{};
        };
        look();
        if (!r.list || (!wrote && !r.mine))
            return Pinned::yes; // no such character now, or nothing to open yet
        const bool try_again = again && r.mine && !opens(r.mine);
        if (wrote && (!r.mine || try_again)) {
            bool asked = false;
            for (int i = 0; i < 3 && !r.games; ++i) { // the game counts unread ones: it may think it has made one
                if (!as_unread(vm, shared, n, false))
                    break;
                asked = true;
                look();
                if (!r.games && (!as_unread(vm, shared, n, true) || !as_unread(vm, shared, n, true)))
                    break;
            }
            look();
            const bool can_open = r.games && opens(r.games);
            if (r.mine && can_open) {
                if (!drop(vm, shared, n, kReminder, who))
                    return no("a reminder could not be taken out", Pinned::failed);
                look();
            }
            if (!r.mine) {
                uint64_t add[2 + 16]{};
                if (!can_open) { // then with nothing to tell the app
                    const uint64_t make[] = {picture, name_label, text, kMessagesApp};
                    if (!env.call(vm, shared, kMakeReminder, make, 4, add + 2, kReminderCells))
                        return no("a reminder could not be made", Pinned::failed);
                    if (static_cast<uint32_t>(add[4]) != kMessagesApp || add[4] >> 32 != name_label || add[8] != picture)
                        return no("a reminder of another form", Pinned::failed);
                } else {
                    if (!r.games)
                        return no("a reminder went away", Pinned::later);
                    add[3] = load<uint64_t>(r.games + 8);
                    add[4] = kMessagesApp | static_cast<uint64_t>(name_label) << 32;
                    add[5] = text;
                    add[8] = picture;
                    add[9] = kMessagesIcon;
                }
                add[0] = nth(n), add[1] = kPlayer[who], add[2] = kReminder;
                uint64_t ignored = 0;
                if (!add[0] || !env.call(vm, shared, kAddReminder, add, 2 + kReminderCells, &ignored, 1))
                    return no("a reminder could not be added", Pinned::failed);
            }
            if (asked && !as_unread(vm, shared, n, true))
                why = "the game's own reminder stayed";
            look();
        }
        if (r.mine) { // plain numbers, read when the phone's screen is made
            std::memcpy(reinterpret_cast<void*>(r.mine + 0x14), &name_label, 4);
            std::memcpy(reinterpret_cast<void*>(r.mine + 0x18), &text, 4);
            std::memcpy(reinterpret_cast<void*>(r.mine + 0x30), &picture, 8);
            if (r.games && !drop(vm, shared, n, kThread, who)) // one of him is enough
                return no("a reminder could not be taken out", Pinned::failed);
        }
        return Pinned::yes;
    }
    static uint64_t place_key(const Message& m) { return load<uint64_t>(reinterpret_cast<uint64_t>(m.pos)); }
    static int32_t has_place(const Message& m)
    {
        return (load<uint32_t>(reinterpret_cast<uint64_t>(m.record) + 0x28) & kPlaceCard) != 0;
    }
    static bool span(const NativeCtx* c, const void* data, int32_t count, int32_t size)
    {
        c->result[0] = reinterpret_cast<uint64_t>(data);
        c->result[1] = static_cast<uint32_t>(count) | static_cast<uint64_t>(size) << 32;
        return true;
    }
    bool stands_in(const NativeCtx* c) const
    {
        const uint32_t person = static_cast<uint32_t>(c->args[0]);
        return person == stand_in_[0] || person == stand_in_[1];
    }

    Message& at(uint32_t hash) // under the lock
    {
        auto& slot = all_[hash];
        if (!slot) { // from a save, and nobody has told us its words
            slot = std::make_unique<Message>();
            slot->hash = hash;
            slot->put<uint32_t>(0x08, hash);
            slot->put<uint32_t>(0x0C, kThread);
            slot->put<uint32_t>(0x10, old_label);
            slot->put<uint32_t>(0x28, kShortTyping);
            by_record_[reinterpret_cast<uint64_t>(slot->record)] = slot.get();
        }
        return *slot;
    }

    // Script functions that are running now, the innermost first: {code, program, arguments, locals, ...}, 0x38 bytes each.
    template <class F>
    void frames(int depth, F&& f) const
    {
        const uint64_t vm = env.vm();
        if (!vm)
            return;
        const uint64_t base = load<uint64_t>(vm + 0x40);
        uint64_t frame = load<uint64_t>(vm + 0x48);
        for (int i = 0; i < depth && base && frame >= base; ++i, frame -= 0x38) {
            const uint64_t args = load<uint64_t>(frame + 0x10);
            if (args < 0x10000 || (args & 7) || f(args))
                return;
        }
    }
    // Who asks for the people: see participants(). A frame has the program of its function at 0x08.
    bool asks_for_two() const
    {
        const uint64_t vm = env.vm();
        const uint64_t frame = vm ? load<uint64_t>(vm + 0x48) : 0;
        if (!frame || frame < load<uint64_t>(vm + 0x40))
            return false;
        const uint64_t program = load<uint64_t>(frame + 0x08), args = load<uint64_t>(frame + 0x10);
        if (!env.readable(program, 0x14))
            return false;
        const uint32_t name = load<uint32_t>(program + 0x10);
        if (name == kScreensProgram)
            return true;
        // In the story's part only what makes the reminders is to know of both.
        return name == kGameModesProgram && !(args >= 0x10000 && !(args & 7) && is(load<uint64_t>(args), kUnreadType));
    }
    // The message of ours those functions were given: by its hash, by its record or by its place.
    Message* in_frames(int depth) const
    {
        Message* found = nullptr;
        frames(depth, [&](uint64_t args) {
            for (int i = 0; i < 12 && !found; ++i) {
                const uint64_t cell = load<uint64_t>(args + 8u * i);
                if (const auto r = by_record_.find(cell); r != by_record_.end())
                    found = r->second;
                else if (const auto p = by_place_.find(cell); p != by_place_.end())
                    found = p->second;
                else if (ours(static_cast<uint32_t>(cell)))
                    if (const auto h = all_.find(static_cast<uint32_t>(cell)); h != all_.end())
                        found = h->second.get();
            }
            return found != nullptr;
        });
        return found;
    }
    bool choose(bool on)
    {
        uint32_t hash, was, now;
        {
            std::lock_guard guard(lock_);
            Message* m = in_frames(1);
            if (!m)
                return false;
            m->picked = on;
            hash = last_chosen_ = m->hash;
            was = m->card[!on], now = m->card[on];
        }
        show_card(was, now);
        env.selected(hash, on);
        return true;
    }

    // The phone reads the words of a place when a conversation opens. The one that is open now is changed the way the
    // game's own script does it for its places: new words in the card, and a word to the screens that it has changed.
    void show_card(uint32_t was, uint32_t now)
    {
        if (!was || !now || was == now || !env.changed)
            return;
        cards_shown = 0;
        std::vector<Range> parts;
        env.heaps(parts);
        for (const Range& part : parts)
            for (uint64_t at = part.begin; at + 0x68 <= part.end; at += 8) {
                if (load<uint32_t>(at + 0x10) != was || !is(at, kCardType))
                    continue;
                std::memcpy(reinterpret_cast<void*>(at + 0x10), &now, sizeof now);
                env.changed(at);
                ++cards_shown;
            }
    }

    uint64_t class_of(uint64_t object) const { return load<uint64_t>(object) & kHeader; }
    bool is(uint64_t object, uint64_t type) const
    {
        if (!object || (object & 7) || !env.readable(object, 0x50))
            return false;
        const uint64_t c = class_of(object);
        return c && !(c & 7) && env.readable(c, 0x88) && load<uint64_t>(c + 0x10) == type;
    }
    bool is_model(uint64_t object) const
    {
        return is(object, kModelType) && is(load<uint64_t>(object + 0x10), kContactsType) &&
               is(load<uint64_t>(object + 0x18), kOwnerType) && is(load<uint64_t>(object + 0x20), kListsType);
    }

    // Loading a save leaves the messages of the one before in memory for a while. The live ones are those the game's
    // own code works with: their save data gets a mark in three bytes no field uses, which moves along with it.
    static uint32_t mark_of(uint64_t model)
    {
        return load<uint32_t>(load<uint64_t>(model + 0x18) + 0x24) >> 8;
    }
    void note_model()
    {
        frames(4, [&](uint64_t args) {
            const uint64_t object = load<uint64_t>(args);
            bool heap = false;
            std::vector<Range> parts;
            if (model_class_ ? (env.readable(object, 8) && !(object & 7) && class_of(object) == model_class_)
                             : object > 0x10000 && !(object & 7))
                env.heaps(parts);
            for (const Range& r : parts)
                heap = heap || (object >= r.begin && object + 0x50 <= r.end);
            if (!heap || !is_model(object))
                return false;
            std::lock_guard guard(lock_);
            model_class_ = class_of(object);
            if (!mark_ || mark_of(object) != mark_) {
                mark_ = (mark_ ? mark_ + 1 : 0x535401u) & 0xFFFFFFu;
                std::memcpy(reinterpret_cast<void*>(load<uint64_t>(object + 0x18) + 0x25), &mark_, 3);
            }
            return true;
        });
    }
    uint64_t locate()
    {
        std::vector<Range> parts;
        env.heaps(parts);
        const Range young = env.young();
        uint64_t old_one = 0, young_one = 0, any = 0;
        int olds = 0, youngs = 0, anys = 0;
        std::vector<uint64_t> seen;
        for (const Range& part : parts)
            for (uint64_t at = part.begin; at + 0x50 <= part.end; at += 8) {
                const uint64_t c = load<uint64_t>(at) & kHeader;
                if (c != model_class_ || !is_model(at))
                    continue;
                bool again = false;
                for (const uint64_t s : seen)
                    again = again || s == at;
                if (again)
                    continue;
                seen.push_back(at);
                any = at, ++anys;
                if (!mark_ || mark_of(at) != mark_)
                    continue;
                if (at >= young.begin && at < young.end)
                    young_one = at, ++youngs;
                else
                    old_one = at, ++olds;
            }
        if (olds == 1)
            return old_one;
        if (olds == 0 && youngs == 1)
            return young_one;
        if (olds == 0 && youngs == 0 && anys == 1)
            return any;
        why = anys == 0 ? "the phone's messages are not in memory yet" : "the phone's messages are there more than once";
        return 0;
    }
    // A class of a program the story script imports, by its hash.
    uint64_t find_type(uint64_t root, uint32_t library, uint64_t hash) const
    {
        const uint32_t imports = load<uint32_t>(root + 0x144);
        const uint64_t table = load<uint64_t>(root + 0x148);
        if (!imports || imports > 512 || !env.readable(table, 24ull * imports))
            return 0;
        for (uint32_t i = 0; i < imports; ++i) {
            const uint64_t program = load<uint64_t>(table + 24ull * i);
            if (load<uint32_t>(table + 24ull * i + 8) != library || !env.readable(program, 0x150))
                continue;
            const uint64_t types = load<uint64_t>(program + 0x30);
            for (uint32_t n = 0; n < 100000; ++n) {
                const uint64_t type = types + 0x88ull * n;
                if (n % 256 == 0 && !env.readable(type, 0x88) )
                    return 0;
                if (n % 256 != 0 && (type >> 12) != ((type + 0x87) >> 12) && !env.readable(type, 0x88))
                    return 0;
                if (load<uint32_t>(type + 0x1C) != n || load<uint64_t>(type + 0x50) != program)
                    return 0;
                if (load<uint64_t>(type + 0x10) == hash)
                    return type;
            }
        }
        return 0;
    }

    bool read_run(uint64_t model, int32_t first, std::vector<uint32_t>& out) const
    {
        const uint64_t array = load<uint64_t>(load<uint64_t>(model + 0x18) + 0x10);
        if (!env.readable(array, 0x28) || first <= 0)
            return false;
        const uint32_t length = load<uint32_t>(array + 0x08);
        if (length < static_cast<uint32_t>(first + kRun) || length > 0x100000u ||
            !env.readable(array + 0x28 + 8ull * first, 8ull * kRun))
            return false;
        for (int32_t i = 0; i < kRun; ++i)
            if (const uint32_t h = load<uint32_t>(array + 0x28 + 8ull * (first + i)))
                out.push_back(h);
        return true;
    }
};

} // namespace tips
