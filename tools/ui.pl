# The changes to VISE's UI kit, see tools/ui.sh. Stops if the kit is not as expected.
use strict; use warnings; local $/;
my ($t, $f);
sub change { my ($old, $new) = @_; my $n = () = $t =~ /\Q$old\E/g; die "$f: $n times: $old\n" if $n != 1; $t =~ s/\Q$old\E/$new/ }
for my $name (@ARGV) {
    $f = $name;
    open my $in, '<:raw', $f or die $f; $t = <$in>; close $in; $t =~ s/\r\n/\n/g;
    # Its files and pictures have their place in our folder.
    $t =~ s/require\("ui_kit/require("nearby_secrets\/ui_kit/g;
    $t =~ s/pcall\(require, "ui_kit/pcall(require, "nearby_secrets\/ui_kit/g;
    $t =~ s/lib\/ui_kit_atlas\.png/lib\/nearby_secrets\/ui_kit_atlas.png/;
    $t =~ s/"vise_ui_kit_atlas"/"nearby_secrets_ui_kit_atlas"/;
    if ($f eq 'ui_kit_draw.luau') {
        change('local function check_look()
', '-- Nearby Secrets: letters of our own instead of the game\'s, or nil for the game\'s again.
local own_letters: any = nil
function Draw.use_letters(letters: any)
    if own_letters == letters then
        return
    end
    own_letters = letters
    Text = letters or Kit
    TW, TH = Text.width, Text.height
    ICONS = Text.icons or {}
    state.look_asked = -math.huge
    index_glyphs()
end
-- string.upper leaves Russian letters as they are.
function Draw.upper(text: string): string
    return (string.gsub(string.upper(text), "[\208\209][\128-\191]", function(c)
        local a, b = string.byte(c, 1, 2)
        if a == 208 and b >= 176 then
            return string.char(208, b - 32)
        elseif a == 209 and b <= 143 then
            return string.char(208, b + 32)
        elseif a == 209 and b == 145 then
            return "\208\129"
        end
        return c
    end))
end

local function check_look()
');
        change('    if Text ~= Kit or state.time', '    if own_letters ~= nil then
        return
    end
    if Text ~= Kit or state.time');
        change('    Text, TW, TH = Kit, Kit.width, Kit.height
', '    own_letters = nil
    Text, TW, TH = Kit, Kit.width, Kit.height
');
        change('    local r = ICONS[name]
    if r ~= nil then
        local key, hash = text_source()
', '    if own_letters ~= nil and (Kit.icons or {})[name] ~= nil and state.atlas_key ~= nil then -- they are in the kit\'s picture
        local k = Kit.icons[name]
        piece(state.atlas_key, state.atlas_hash, x, y, w, h, c, (k[1] + k[3] * f[1]) / Kit.width, (k[2] + k[4] * f[2]) / Kit.height,
            (k[1] + k[3] * f[3]) / Kit.width, (k[2] + k[4] * f[4]) / Kit.height, nil, "icon")
        return true
    end
    local r = ICONS[name]
    if r ~= nil then
        local key, hash = text_source()
');
    }
    if ($f eq 'ui_kit_parts.luau') {
        # No "1 / 3" at a choice: 360 sprites are all a frame has.
        change('        plain(tostring(n), right - G.choice_total_right, mid, color, "right")
        plain("/", right - G.choice_slash_right, mid, color, "center")
        local iw = plain(tostring(row.index or 1), right - G.choice_index_right, mid, color, "right")
        local wx = right - G.choice_index_right - iw - G.choice_gap
', '        local wx = right - G.choice_total_right
');
        change('        local n = #(row.options or {})
        local a = G.arrow
', '        local a = G.arrow
');
    }
    if ($f eq 'ui_kit_page.luau') { # the words at its buttons; no palms: the picture ends in the middle of the screen
        change('Parts.backdrop(not top)', 'Parts.backdrop(false)');
        change('{ "accept", "Select" }', '{ "accept", (Draw :: any).word_select or "Select" }');
        change('{ "back", if top then "Exit" else "Back" }', '{ "back", (Draw :: any).word_back or "Back" }');
    }
    $t =~ s/string\.upper\(/(Draw :: any).upper(/g if $f =~ /^ui_kit_(parts|page)\.luau$/;
    open my $out, '>:raw', $f or die $f; print $out $t; close $out;
}
