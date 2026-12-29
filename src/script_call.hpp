// How the game's function that runs a script function (kCallRva) is recognised. No Windows, no game: tests use it too.
#pragma once

#include <cstdint>
#include <cstring>

namespace tips {

constexpr uint8_t kCallStart[] = {0x41, 0x57, 0x41, 0x56, 0x41, 0x54, 0x56, 0x57, 0x55, 0x53, 0x48, 0x83, 0xEC, 0x30};
constexpr uint8_t kCallNext[] = {0x48, 0x8B, 0x41, 0x08, 0x48, 0x89, 0xCE};
constexpr size_t kCallTls = 9; // a load of thread-local data; runners that map the game as a DLL rewrite it
constexpr uint8_t kCallRest[] = {0x4C, 0x89, 0xCB, 0x44, 0x89, 0xC5, 0x49, 0x89, 0xD6, 0x44, 0x8B, 0xB8, 0x48, 0x03, 0x00, 0x00};
constexpr size_t kCallKnown = sizeof kCallStart + sizeof kCallNext + kCallTls + sizeof kCallRest;

enum class Call { other, game, hooked };

// hooked: the game's function with a jump of someone else's hook over its start, as the native renderer of
// VODKA Continued puts there (E9 and int3 up to the 14th byte). The hook goes on to the function, so it can be called.
inline Call script_call_at(const uint8_t* code) // kCallKnown bytes
{
    const uint8_t* const next = code + sizeof kCallStart;
    if (std::memcmp(next, kCallNext, sizeof kCallNext) != 0 ||
        std::memcmp(next + sizeof kCallNext + kCallTls, kCallRest, sizeof kCallRest) != 0)
        return Call::other;
    if (std::memcmp(code, kCallStart, sizeof kCallStart) == 0)
        return Call::game;
    constexpr uint8_t far_jump[] = {0xFF, 0x25, 0x00, 0x00, 0x00, 0x00}; // jmp [rip+0] and the address
    return code[0] == 0xE9 || std::memcmp(code, far_jump, sizeof far_jump) == 0 ? Call::hooked : Call::other;
}

} // namespace tips
