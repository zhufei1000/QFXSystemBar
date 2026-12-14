-- Exercise the real launchers. Lua can check dispatch and ownership, but
-- only an in-game hardware click exercises Blizzard's taint tracking.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a"):gsub("\r\n", "\n")
    file:close()
    return source
end

local combat, modified, ctrl, combined, replacement = false, false, false, false, false
local open, sizes = {}, { 32, 32, 0, 32, 36 }
local ns = {}
local function forbidden() error("addon Lua entered Blizzard's bag/item path") end
local env = setmetatable({
    ns = ns, MICRO_ICON_PATH = "", qfxButtonPool = {},
    InCombatLockdown = function() return combat end,
    IsModifiedClick = function() return modified end,
    IsControlKeyDown = function() return ctrl end,
    CursorHasItem = function() return false end,
    issecurevariable = function(key) assert(key == "ToggleAllBags"); return not replacement end,
    ToggleAllBags = forbidden, OpenBag = forbidden, IsBagOpen = forbidden,
    C_Container = { UseContainerItem = forbidden, GetContainerNumSlots = function(id) return sizes[id] end },
    Enum = { BagIndex = { ReagentBag = 5 } },
    ContainerFrameSettingsManager = {
        IsUsingCombinedBags = function(_, id) return combined and (not id or id < 5) end,
    },
    ContainerFrameCombinedBags = { IsShown = function() return combined and open[0] end },
    ContainerFrameContainer = { ContainerFrames = {} },
}, { __index = _G })
env._G = env
for id, name in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
    "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot" }) do
    local bagID = id - 1
    env[name] = { Click = forbidden, SetScript = forbidden, SetAttribute = forbidden }
    env.ContainerFrameContainer.ContainerFrames[id] = {
        IsShown = function() return (not combined or bagID == 5) and open[bagID] end,
        GetID = function() return bagID end,
    }
end

local function noop() end
env.CreateFrame = function(_, _, _, template)
    local btn = { template = template, scripts = {}, attrs = {} }
    function btn:SetAttribute(key, value)
        assert(not combat, "wrote click attributes in combat")
        self.attrs[key] = value
    end
    function btn:SetScript(event, callback)
        assert(event ~= "OnClick" or not template, "replaced Blizzard's action handler")
        self.scripts[event] = callback
    end
    function btn:CreateFontString() return setmetatable({}, { __index = function() return noop end }) end
    for _, name in ipairs({ "SetFrameStrata", "SetHitRectInsets", "RegisterForClicks", "RegisterForDrag",
        "EnableMouse", "SetClipsChildren" }) do btn[name] = noop end
    return btn
end
local core = read("QFXSystemBar/QFXSystemBar.lua")
local catalog = assert(core:match("(    local qfxMenuDefinitions = {}.-)%s+%-%- Mouse%-button glyphs"))
local actions = assert(core:match("(    local function CreateOrGetMenuButton.-)\n    local function BuildVisibleButtons"))
local function menu()
    assert(loadfile("QFXSystemBar/Compat.lua", "t", env))("QFXSystemBar", ns)
    local def = assert(load(catalog .. "\nreturn buttonDefByID.Bags", "catalog", "t", env))()
    local create, assign = assert(load(actions .. "\nreturn CreateOrGetMenuButton, AssignButtonAction", "actions", "t", env))()
    local btn = create(def)
    assign(btn, def)
    return btn
end
local btn = menu()
assert(btn.template:find("SecureActionButtonTemplate") and btn.attrs.useOnKeyDown == false)
local function check(button, mouse, expected)
    button.scripts.PreClick(button, mouse, false)
    local a = button.attrs
    if expected == "backpack" then
        assert(a.type == "click" and a.clickbutton == env.MainMenuBarBackpackButton)
    elseif expected then
        assert(a.type == "macro" and a.macrotext == expected, tostring(a.macrotext))
    else
        assert(a.type == nil, "unrelated click opened bags")
    end
    button.scripts.PostClick(button, mouse, false)
    assert(not a.macrotext and a.type == (button == btn and "click" or nil))
end
local backpack = "/click MainMenuBarBackpackButton"
local reagent = "/click CharacterReagentBag0Slot"
check(btn, "LeftButton", backpack .. "\n/click CharacterBag0Slot\n/click CharacterBag1Slot\n/click CharacterBag3Slot\n" .. reagent)
open = { [0] = true, true, false, false, true, true }
check(btn, "RightButton", "/click CharacterBag1Slot")
open[2] = true
check(btn, "LeftButton", "backpack")
combined, open = true, {}
check(btn, "LeftButton", backpack .. "\n" .. reagent)
open[0] = true
check(btn, "LeftButton", reagent)
open[5] = true
check(btn, "LeftButton", reagent .. "\n" .. backpack)
modified = true
check(btn, "LeftButton", "backpack")
modified, replacement = false, true
check(btn, "LeftButton", "backpack")
replacement, combat = false, true
check(btn, "LeftButton", "backpack")
combat, open = false, {}

local info = read("QFXSystemBar_InfoBar/InfoBar.lua")
local currency, clears = 0, 0
env.modules, env.RefreshInfoBarItem, env.BlockInCombat = {}, noop, env.InCombatLockdown
env.GetInfoBarTextFont, env.GetInfoBarFontSize = noop, noop
env.SafeCall = function(f, ...) f(...) end
env.ToggleCharacter = function(tab) assert(tab == "TokenFrame"); currency = currency + 1 end
ns.ShowInfoBarGoldTooltip = noop
ns.HandleInfoBarGoldCtrlClick = function() clears = clears + 1 end
local dispatch = assert(info:match("local function HandleClick.-\nend\n"))
local module = assert(info:match("local function CreateTextModule.-\nend\n"))
local create = assert(load("local showSlots\n" .. dispatch .. module .. "return CreateTextModule", "gold", "t", env))()
local gold = create("left", "gold")
assert(gold.template == "InsecureActionButtonTemplate" and not gold.scripts.OnMouseUp)
check(gold, "LeftButton")
check(gold, "RightButton")
check(gold, "LeftButton", backpack .. "\n" .. reagent)
ctrl = true
check(gold, "LeftButton")
ctrl, combat = false, true
check(gold, "LeftButton")
combat = false
gold.qfxInfoBarSuppressClick = true
check(gold, "LeftButton")
check(gold, "RightButton")
check(gold, "LeftButton")
assert(currency == 2 and clears == 1)

env.WOW_PROJECT_CAMELOT, env.WOW_PROJECT_ID = 18, 18
local toggles = 0
env.ToggleAllBags = function() toggles = toggles + 1 end
local forever = menu()
assert(not forever.template)
forever.scripts.OnClick(forever, "LeftButton")
assert(toggles == 1)
print("BagClick_test: Retail native dispatch, bag layouts, combat, gold shortcuts and Forever passed")
