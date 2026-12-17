-- InfoBar text cells must yield width to labels that need it instead of
-- clipping inside fixed equal-width cells with unused space elsewhere.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a"):gsub("\r\n", "\n")
    file:close()
    return text
end

local infoBar = read("QFXSystemBar_InfoBar/InfoBar.lua")
local options = read("QFXSystemBar_Config/Options.lua")
local layoutSource = assert(infoBar:match("(local INFOBAR_TEXT_HORIZONTAL_PADDING = 5.-\nlocal function LayoutInfoBarModules.-\nend\n)"))
assert(infoBar:find("ClampNumber(slot and DB()[slot.heightKey], 12, 80, default)", 1, true),
    "runtime bar-height clamp still rejects heights above 40")
assert(options:match("key = heightKey,.-max = 80,.-step = 1,"), "height slider upper bound was not raised with the runtime clamp")
assert(not infoBar:find("SetClipsChildren(true)", 1, true), "an InfoBar constructor still enables child clipping")

local function FakeInfoBarButton(id, textWidth, span, stringHeight)
    local b = {
        id = id, shown = false, width = 0, height = 0, x = 0,
        qfxInfoBarSpan = span or 1,
    }
    b.text = {
        shown = true, stringWidth = textWidth, stringHeight = stringHeight or 0,
        boxWidth = 0, boxHeight = 0,
        ClearAllPoints = function() end,
        SetPoint = function() end,
        SetSize = function(self, width, height) self.boxWidth, self.boxHeight = width, height end,
        SetJustifyH = function() end,
        SetJustifyV = function() end,
        IsShown = function(self) return self.shown end,
        GetUnboundedStringWidth = function(self) return self.stringWidth end,
        GetStringHeight = function(self) return self.stringHeight end,
    }
    function b:SetParent() end
    function b:GetFrameLevel() return 1 end
    function b:SetFrameLevel() end
    function b:ClearAllPoints() end
    function b:SetSize(width, height) self.width, self.height = width, height end
    function b:SetClipsChildren(clips) self.clips = clips end
    function b:SetPoint(_, _, _, x) self.x = x end
    function b:Show() self.shown = true end
    function b:Hide() self.shown = false end
    function b:IsShown() return self.shown end
    return b
end

local stripWidth, fontSize, stripHeight = 450, 20, 25
local env = setmetatable({
    ns = {},
    bars = { left = { GetFrameLevel = function() return 1 end } },
    GetSlot = function() return {} end,
    GetBarWidth = function() return stripWidth end,
    GetBarHeight = function() return stripHeight end,
    GetInfoBarTextBoxHeight = function(strip, size) return math.max(math.ceil(size * 1.9) + 4, strip or 0) end,
    GetInfoBarFontSize = function() return fontSize end,
    HideMeetingStoneFloatingPanel = function() end,
}, { __index = _G })
env._G = env
local layout = assert(load(layoutSource .. "\nreturn LayoutInfoBarModules", "info bar text layout", "t", env))()

local function Layout(buttons, totalSpan, allowOverflow)
    layout("left", buttons, totalSpan or #buttons)
    local offset = 0
    for _, button in ipairs(buttons) do
        assert(math.abs(button.x - offset) < 0.01, "cell gap or overlap at " .. button.id)
        offset = offset + button.width
        assert(not button.clips, button.id .. " must never clip its text or icons")
    end
    if allowOverflow then
        assert(offset >= stripWidth - 0.01, "overflow layout shrank below the strip")
    else
        assert(math.abs(offset - stripWidth) < 0.01, "cells do not fill the strip")
    end
end

-- Four labels fit in 450 px globally, but "combat log" needs more than its
-- 112.5 px quarter. It borrows from the shorter labels' padding.
local labels = {
    FakeInfoBarButton("ilvl", 85), FakeInfoBarButton("mplus", 85),
    FakeInfoBarButton("combatlog", 112), FakeInfoBarButton("fps", 97),
}
Layout(labels, 4)
for _, button in ipairs(labels) do
    local need = math.ceil(button.text.stringWidth) + 5
    assert(button.width >= need - 0.001, button.id .. " is still narrower than its text")
    assert(button.text.boxWidth >= button.text.stringWidth, button.id .. " text box is narrower than its measured string")
    assert(not button.clips, "ordinary text cells must never be clipped")
end
assert(math.abs(labels[3].width - 117) < 0.01, "long label did not receive exactly its measured need")
assert(labels[1].width > 100, "short cell gave away more than the long cell's deficit")

-- At the size-20 edge the four real labels can exceed the round-number total
-- need by a pixel or two. Every cell keeps its full measured need and extends
-- past the configured background by that pixel; no text rect is compressed.
local tight = {
    FakeInfoBarButton("ilvl", 100), FakeInfoBarButton("mplus", 92),
    FakeInfoBarButton("combatlog", 107), FakeInfoBarButton("fps", 132),
}
Layout(tight, 4, true)
for _, button in ipairs(tight) do
    local need = math.ceil(button.text.stringWidth) + 5
    assert(math.abs(button.width - need) < 0.001, button.id .. " was compressed below its measured need")
    assert(button.text.boxWidth >= button.text.stringWidth, button.id .. " text box is narrower than its glyphs")
end

-- Once the strings genuinely need more than the strip, every measured text
-- cell keeps its full width and every unmeasured icon keeps its grid share.
-- The row extends past the background instead of shrinking or clipping it;
-- the user can raise Info Bar Width to cover the content.
local oversubscribed = {
    FakeInfoBarButton("combatlog", 155), FakeInfoBarButton("zone", 145),
    FakeInfoBarButton("ilvl", 120), FakeInfoBarButton("fps", 160),
}
local requirements = { 160, 150, 125, 165 }
Layout(oversubscribed, 4, true)
for index, button in ipairs(oversubscribed) do
    assert(math.abs(button.width - requirements[index]) < 0.001, "oversubscribed text cell was compressed or clipped")
    assert(button.text.boxWidth >= button.text.stringWidth, "oversubscribed text box is narrower than its glyphs")
end
assert(math.abs(oversubscribed[4].x + oversubscribed[4].width - 600) < 0.01, "overflowing row did not preserve contiguous full needs")

-- Hidden text children represent icon cells; unmeasured cells keep their
-- weighted share while a long measured label borrows a short label's slack.
local iconsAndText = {
    FakeInfoBarButton("profession", 0, 1), FakeInfoBarButton("combatlog", 180),
    FakeInfoBarButton("crest_mythic", 0, 0.4), FakeInfoBarButton("crest_hero", 0, 0.4),
    FakeInfoBarButton("ilvl", 40),
}
iconsAndText[1].text.shown = false
iconsAndText[3].text.shown = false
iconsAndText[4].text.shown = false
Layout(iconsAndText, 3.8)
local narrowShare = iconsAndText[3].width
assert(math.abs(iconsAndText[4].width - narrowShare) < 0.001, "crest cells stopped sharing width")
assert(math.abs(iconsAndText[3].x - (iconsAndText[1].width + iconsAndText[2].width)) < 0.001, "icons shifted out of their weighted cells")
assert(not iconsAndText[1].clips and not iconsAndText[3].clips, "icon cells must not clip their textures")
for _, button in ipairs(iconsAndText) do
    assert(button.width > 0, "an icon cell collapsed to zero width")
end
assert(math.abs(iconsAndText[2].width - 185) < 0.01, "long text did not receive its measured width")
assert(iconsAndText[5].width > 45 and iconsAndText[5].width < 60, "short text did not retain its fair share of the remaining slack")

-- At some small point sizes the rasterized CJK/fallback line box is taller
-- than a 1.9x estimate. The child rect must use the real GetStringHeight, not
-- just the formula or the editable background height.
fontSize, stripHeight = 13, 25
local tallMetrics = {
    FakeInfoBarButton("ilvl", 70, 1, 33), FakeInfoBarButton("mplus", 70, 1, 33),
    FakeInfoBarButton("combatlog", 78, 1, 34), FakeInfoBarButton("fps", 70, 1, 33),
}
Layout(tallMetrics, 4)
assert(tallMetrics[2].height == 37, "13 pt text box did not grow to measured 33 px + outline room")
assert(tallMetrics[3].height == 38, "13 pt tall fallback metric was clipped at the formula height")
for _, button in ipairs(tallMetrics) do
    assert(button.text.boxHeight == button.height, "text child height differs from its button clip rect")
    assert(button.text.boxHeight >= button.text.stringHeight + 4, "outline headroom is missing from the measured child rect")
end

-- Raising the editable background height must increase its visual frame
-- freely without making the font size or measured text widths depend on it.
local widthsAtShort = {}
for index, button in ipairs(tallMetrics) do widthsAtShort[index] = button.width end
stripHeight = 80
Layout(tallMetrics, 4)
for index, button in ipairs(tallMetrics) do
    assert(button.height == 80, "tall info bar did not expand the text cell vertically")
    assert(math.abs(button.width - widthsAtShort[index]) < 0.001, "changing bar height changed text widths")
end

-- A larger font is limited by neither a short background nor the old 40 px
-- height-slider ceiling; the measured box is independent of the strip size.
fontSize, stripHeight = 20, 40
local oversized = { FakeInfoBarButton("ilvl", 70, 1, 46), FakeInfoBarButton("fps", 70, 1, 46) }
Layout(oversized, 2)
for _, button in ipairs(oversized) do
    assert(button.height >= 50, "measured text taller than the old height ceiling was capped")
    assert(button.text.boxHeight >= button.text.stringHeight + 4, "large measured text lost its outline headroom")
end

print("InfoBarTextLayout_test: measured cells never clip, overflow is preserved for bar resizing, and icon/crest shares survive layout")
