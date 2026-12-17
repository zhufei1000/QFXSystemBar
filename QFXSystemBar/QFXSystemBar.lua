local addonName, ns = ...
local L = setmetatable({}, {
    __index = function(_, key)
        if ns and ns.T then return ns.T(key) end
        local locale = ns and ns.L
        return (locale and locale[key]) or key
    end,
})
local function T(value)
    if ns and ns.T then return ns.T(value) end
    if value == nil then return "" end
    if type(value) ~= "string" then return tostring(value) end
    return L[value] or value
end

-- ========================================================================
-- QFX system bar
-- ========================================================================
do
    local function LoadMeetingStoneBridge()
        if ns.MeetingStoneBridgeLoaded then return true end
        if ns.LoadOptionalAddOn then
            ns.LoadOptionalAddOn("QFXSystemBar_MeetingStone")
        elseif C_AddOns and C_AddOns.LoadAddOn then
            pcall(C_AddOns.LoadAddOn, "QFXSystemBar_MeetingStone")
        elseif LoadAddOn then
            pcall(LoadAddOn, "QFXSystemBar_MeetingStone")
        end
        return ns.MeetingStoneBridgeLoaded == true
    end
    ns.EnsureMeetingStoneBridgeLoaded = LoadMeetingStoneBridge

    local ShouldLoadMeetingStoneBridge

    local function QueueMeetingStoneBridgeStartupLoad()
        if ns.MeetingStoneBridgeLoaded or not ShouldLoadMeetingStoneBridge then return false end
        if not ShouldLoadMeetingStoneBridge() then return false end

        if ns.QueueStartupLoad then
            return ns.QueueStartupLoad("meetingstone-bridge", function()
                if ShouldLoadMeetingStoneBridge() then LoadMeetingStoneBridge() end
            end)
        end

        return LoadMeetingStoneBridge()
    end

    local function IsMeetingStoneInfoBarSavedActive()
        local db = QFXSystemBarDB
        if not db or db.isInfoBar ~= true then return false end
        local slots = ns.InfoBarSlots
        if type(slots) == "table" then
            for _, slot in pairs(slots) do
                if type(slot) == "table" and db[slot.barEnabledKey] == true then
                    local items = db[slot.enabledKey]
                    if type(items) == "table" and items.meetingstone == true then return true end
                end
            end
        end
        -- InfoBar may still be waiting in the login queue, so its slot
        -- descriptors are not guaranteed to exist yet. Mirror their enabled
        -- checks from SavedVariables to avoid loading the bridge for a hidden
        -- bar merely because its saved item map still contains MeetingStone.
        local savedSlots = {
            { enabled = db.infoBarLeftEnabled, items = db.infoBarLeftItems },
            { enabled = db.infoBarLeftBottomEnabled, items = db.infoBarLeftBottomItems },
            { enabled = db.infoBarRightEnabled, items = db.infoBarRightItems },
        }
        for _, slot in ipairs(savedSlots) do
            if slot.enabled == true and type(slot.items) == "table" and slot.items.meetingstone == true then return true end
        end
        return false
    end

    ShouldLoadMeetingStoneBridge = function()
        local db = QFXSystemBarDB
        return db and (
            db.isCustomMicroMenuMeetingStone == true
            or db.qfxMeetingStoneOriginalPanelSetting ~= nil
            or IsMeetingStoneInfoBarSavedActive()
        )
    end
    ns.ShouldLoadMeetingStoneBridge = ShouldLoadMeetingStoneBridge
    ns.QueueMeetingStoneBridgeStartupLoad = QueueMeetingStoneBridgeStartupLoad

    local function CallMeetingStoneBridge(method, ...)
        local before = ns[method]
        if LoadMeetingStoneBridge() and ns[method] and ns[method] ~= before then
            return ns[method](...)
        end
        return nil
    end

    function ns.HideMeetingStoneFloatingPanel()
        return CallMeetingStoneBridge("HideMeetingStoneFloatingPanel")
    end

    function ns.RestoreMeetingStoneFloatingPanel()
        return CallMeetingStoneBridge("RestoreMeetingStoneFloatingPanel")
    end

    function ns.SyncMeetingStoneFloatingPanel()
        return CallMeetingStoneBridge("SyncMeetingStoneFloatingPanel")
    end

    function ns.QueueMeetingStoneFloatingSync()
        return CallMeetingStoneBridge("QueueMeetingStoneFloatingSync")
    end

    local GetPremadeAddonDisplayNameStub
    GetPremadeAddonDisplayNameStub = function()
        if LoadMeetingStoneBridge() and ns.GetPremadeAddonDisplayName ~= GetPremadeAddonDisplayNameStub then
            return ns.GetPremadeAddonDisplayName()
        end
        return "MeetingStone"
    end
    ns.GetPremadeAddonDisplayName = GetPremadeAddonDisplayNameStub

    local GetPremadeAddonInfoBarTextStub
    GetPremadeAddonInfoBarTextStub = function()
        if LoadMeetingStoneBridge() and ns.GetPremadeAddonInfoBarText ~= GetPremadeAddonInfoBarTextStub then
            return ns.GetPremadeAddonInfoBarText()
        end
        return nil
    end
    ns.GetPremadeAddonInfoBarText = GetPremadeAddonInfoBarTextStub

    local ShowPremadeAddonTooltipStub
    ShowPremadeAddonTooltipStub = function(owner)
        if LoadMeetingStoneBridge() and ns.ShowPremadeAddonTooltip ~= ShowPremadeAddonTooltipStub then
            return ns.ShowPremadeAddonTooltip(owner)
        end
        return false
    end
    ns.ShowPremadeAddonTooltip = ShowPremadeAddonTooltipStub

    local ConfirmMeetingStoneButtonVisibilityStub
    ConfirmMeetingStoneButtonVisibilityStub = function(checked, checkbox, applyFunc)
        if LoadMeetingStoneBridge() and ns.ConfirmMeetingStoneButtonVisibility ~= ConfirmMeetingStoneButtonVisibilityStub then
            return ns.ConfirmMeetingStoneButtonVisibility(checked, checkbox, applyFunc)
        end
        if type(applyFunc) == "function" then applyFunc(checked and true or false) end
    end
    ns.ConfirmMeetingStoneButtonVisibility = ConfirmMeetingStoneButtonVisibilityStub

    local function ToggleMeetingStone(owner, button)
        if LoadMeetingStoneBridge() and ns.ToggleMeetingStone then
            return ns.ToggleMeetingStone(owner, button)
        end
        print("|cFF33FF99QFX|r - |cFFEE8800" .. T("MeetingStone is not loaded.") .. "|r")
    end

    -- QFX micro-menu command catalog
    -- -------------------------------------------------------------------
    local MICRO_ICON_PATH = "Interface\\AddOns\\QFXSystemBar\\Media\\MicroMenu\\"

    local function PrintQFXWarning(messageKey)
        print("|cFF33FF99QFX|r - |cFFEE8800" .. T(messageKey) .. "|r")
    end

    local function OpenQFXCalendarFromClock()
        if InCombatLockdown and InCombatLockdown() then
            PrintQFXWarning("Unavailable in combat. Please try again after combat ends.")
            return
        end
        if not CalendarFrame and C_AddOns and C_AddOns.LoadAddOn then
            pcall(C_AddOns.LoadAddOn, "Blizzard_Calendar")
        end
        local toggleCalendar = ToggleCalendar
        if toggleCalendar then
            toggleCalendar()
        end
    end

    local function FormatCollectedMemory(kbValue)
        local amount = tonumber(kbValue) or 0
        if amount > 1024 then
            return ("%.2f MB"):format(amount / 1024)
        end
        return ("%d KB"):format(math.max(0, math.floor(amount + 0.5)))
    end

    local function RunClockMemoryCleanup()
        local updateMemoryUsage = UpdateAddOnMemoryUsage
        if updateMemoryUsage then
            updateMemoryUsage()
        end
        local startKB = collectgarbage("count") or 0
        collectgarbage("collect")
        local savedKB = startKB - (collectgarbage("count") or startKB)
        print(("|cFF33FF99QFX|r - |cFF4499FF%s %s|r"):format(T("Cleaned"), FormatCollectedMemory(savedKB)))
    end

    local function OnClockButtonClick(_, mouseButton)
        local action = mouseButton or "LeftButton"
        if action == "LeftButton" then
            OpenQFXCalendarFromClock()
        elseif action == "RightButton" then
            RunClockMemoryCleanup()
        elseif action == "MiddleButton" then
            if InCombatLockdown and InCombatLockdown() then
                PrintQFXWarning("Unavailable in combat. Please try again after combat ends.")
                return
            end
            if ReloadUI then ReloadUI() end
        end
    end

    local AdjustMasterVolume, ShowVolumeButtonText, RequestBadgeUpdate, RefreshBadgeValue, UpdateButtonBadge
    local function OnVolumeButtonClick(self, mouseButton)
        local action = mouseButton or "LeftButton"
        if action ~= "LeftButton" and action ~= "RightButton" then
            return
        end
        local delta = (action == "LeftButton") and 5 or -5
        if AdjustMasterVolume then
            AdjustMasterVolume(delta)
        end
        if ShowVolumeButtonText then
            ShowVolumeButtonText(self)
        end
    end

    local function OnMainMenuButtonClick(_, mouseButton)
        local action = mouseButton or "LeftButton"
        if action == "RightButton" then
            if InCombatLockdown and InCombatLockdown() then
                PrintQFXWarning("Unavailable in combat. Please try again after combat ends.")
                return
            end
            local toggle = ToggleFrame
            if toggle then
                toggle(AddonList)
            end
            return
        end
        if action ~= "LeftButton" then
            return
        end
        if InCombatLockdown and InCombatLockdown() then
            PrintQFXWarning("Unavailable in combat. Please try again after combat ends.")
            return
        end
        local toggle = ToggleFrame
        if toggle then
            toggle(GameMenuFrame)
        end
    end

    local function ToggleMDT(_, button)
        if button and button ~= "LeftButton" then return end
        if ns.Compat and not ns.Compat.HasRetailProgression() then return end
        local api = _G.MythicDungeonToolsAPI
        local slash = SlashCmdList and SlashCmdList.MYTHICDUNGEONTOOLS
        if not (api and type(api.ShowInterface) == "function") and type(slash) ~= "function" then
            -- Resolve at click time so MDT remains optional and its UI keeps
            -- its own lazy-loading and window-toggle behavior.
            if InCombatLockdown and InCombatLockdown() then
                PrintQFXWarning("Unavailable in combat. Please try again after combat ends.")
                return
            end
            if ns.LoadOptionalAddOn then ns.LoadOptionalAddOn("MythicDungeonTools") end
            api = _G.MythicDungeonToolsAPI
            slash = SlashCmdList and SlashCmdList.MYTHICDUNGEONTOOLS
        end
        if api and type(api.ShowInterface) == "function" then
            api:ShowInterface()
        elseif type(slash) == "function" then
            slash("")
        else
            PrintQFXWarning("Mythic Dungeon Tools is not loaded.")
        end
    end

    local function ToggleGreatVault(_, button)
        if button and button ~= "LeftButton" then return end
        if ns.Compat and not ns.Compat.HasRetailProgression() then
            PrintQFXWarning("The Great Vault is unavailable.")
            return
        end
        local frame = WeeklyRewardsFrame
        if not frame then
            if ns.LoadOptionalAddOn then ns.LoadOptionalAddOn("Blizzard_WeeklyRewards") end
            frame = WeeklyRewardsFrame
        end
        if frame then
            -- Direct visibility also works in combat and avoids the UIPanel
            -- fit check closing other open panels.
            frame:SetShown(not frame:IsShown())
        else
            PrintQFXWarning("The Great Vault is unavailable.")
        end
    end

    local function OpenMRT(_, button)
        if button and button ~= "LeftButton" then return end
        -- MRT's public entry points only open its ordinary options frame.
        -- Use actual visibility to follow other launchers and the native close button.
        local optionsFrame = _G.MRTOptionsFrame
        if optionsFrame and optionsFrame:IsShown() then
            optionsFrame:Hide()
            return
        end
        local open = _G.MRT_MinimapClickFunction
        local slash = SlashCmdList and SlashCmdList.mrtSlash
        if type(open) ~= "function" and type(slash) ~= "function" then
            if InCombatLockdown and InCombatLockdown() then
                PrintQFXWarning("Unavailable in combat. Please try again after combat ends.")
                return
            end
            if ns.LoadOptionalAddOn then ns.LoadOptionalAddOn("MRT") end
            open = _G.MRT_MinimapClickFunction
            slash = SlashCmdList and SlashCmdList.mrtSlash
        end
        if type(open) == "function" then
            open()
        elseif type(slash) == "function" then
            slash("")
        else
            PrintQFXWarning("MRT is not loaded.")
        end
    end

    ns.ToggleMDT = ToggleMDT
    ns.ToggleGreatVault = ToggleGreatVault
    ns.ToggleMRT = OpenMRT

    local macroVisibilityFrames = setmetatable({}, { __mode = "k" })

    local function ConfigureMacroButton(btn)
        if InCombatLockdown and InCombatLockdown() then return end
        -- Only enabled buttons reach this setup. Initialize the native panel out
        -- of combat so its close-button target is ready for the first click.
        if not MacroFrame and MacroFrame_LoadUI then MacroFrame_LoadUI() end
        local frame = MacroFrame
        local closeButton = frame and frame.CloseButton
        if not frame or not closeButton then
            btn:SetScript("PreClick", nil)
            btn:SetScript("PostClick", nil)
            btn:SetAttribute("type1", nil)
            btn:SetAttribute("type2", nil)
            btn:EnableMouse(false)
            PrintQFXWarning("The macro window is unavailable.")
            return
        end

        btn:SetScript("PreClick", nil)
        btn:SetScript("PostClick", nil)
        if not macroVisibilityFrames[btn] then
            -- A protected child mirrors the parent's effective visibility.
            -- Restricted code can inspect this explicitly protected frame in
            -- combat; it must not acquire a handle to the ordinary MacroFrame.
            local visibility = CreateFrame("Frame", nil, frame, "SecureHandlerBaseTemplate")
            visibility:SetSize(1, 1)
            visibility:SetPoint("TOPLEFT", frame, "TOPLEFT")
            visibility:Show()
            macroVisibilityFrames[btn] = visibility
            btn:SetFrameRef("macroVisibility", visibility)
            -- The wrapper runs in the restricted hardware-click context, then
            -- preserves the native secure OnClick and its close/save path.
            btn:WrapScript(btn, "OnClick", [[
                if button ~= "LeftButton" then return false end
                local visibility = self:GetFrameRef("macroVisibility")
                self:SetAttribute("type1", visibility:IsVisible() and "click" or "macro")
            ]])
        end
        btn:SetAttribute("type1", "macro")
        btn:SetAttribute("macrotext1", "/macro")
        btn:SetAttribute("clickbutton1", closeButton)
        btn:SetAttribute("type2", nil)
        btn:SetAttribute("clickbutton2", nil)
        btn:EnableMouse(true)
    end

    local function ResolveNativeMicroButton(def)
        if not def or not def.nativeBtn then return nil end
        return _G[def.nativeBtn]
    end

    local qfxMenuDefinitions = {}
    local buttonDefByID = {}

    local function AddMicroMenuButton(def)
        if not def or not def.id then return end
        def.textureKey = def.textureKey or def.id
        def.var = def.var or ("isCustomMicroMenu" .. def.id)
        def.label = def.label or def.labelKey
        def.tooltip = def.tooltip or def.labelKey
        qfxMenuDefinitions[#qfxMenuDefinitions + 1] = def
        buttonDefByID[def.id] = def
    end

    local function AddNativeMicroButton(id, textureFile, labelKey, tooltipKey, nativeButtonName, badgeKey)
        local nativeDef = {}
        nativeDef.id = id
        nativeDef.texture = MICRO_ICON_PATH .. textureFile
        nativeDef.labelKey = labelKey
        nativeDef.tooltipKey = tooltipKey
        nativeDef.badgeKey = badgeKey
        nativeDef.isSecure = nativeButtonName ~= false
        nativeDef.secureAction = "nativeClick"
        nativeDef.nativeBtn = nativeButtonName
        AddMicroMenuButton(nativeDef)
    end

    AddNativeMicroButton("Character", "Character.tga", "Character", "Show the character info button.", "CharacterMicroButton", "durability")
    AddNativeMicroButton("Social", "Friends.tga", "Social", "Show the social button.", "QuickJoinToastButton", "friends")
    AddNativeMicroButton("Profession", "Profession.tga", "Profession", "Show the profession button.", "ProfessionMicroButton")
    AddNativeMicroButton("PlayerSpells", "SpellBook.tga", ns.Compat and ns.Compat.GetMenuLabelKey("PlayerSpells", "Talents & Spells") or "Talents & Spells", "Show the talents and spellbook button.", ns.Compat and ns.Compat.GetTalentButtonName() or "PlayerSpellsMicroButton")
    if ns.Compat and ns.Compat.IsForever then
        buttonDefByID.PlayerSpells.tooltipKey = "Talents"
        AddNativeMicroButton("SpellBook", "SpellBook.tga", "Spellbook", "Show the spellbook button.", "SpellbookMicroButton")
        buttonDefByID.SpellBook.textureKey = "EJ"
        AddNativeMicroButton("Legacy", "Legacy.blp", "Legacy", "Show the Legacy button.", "LegacyMicroButton")
    end
    AddNativeMicroButton("Achievement", "Achievements.tga", "Achievements", "Show the achievements button.", "AchievementMicroButton")
    AddNativeMicroButton("QuestLog", "MissionReports.tga", "Quests", "Show the quest log button.", "QuestLogMicroButton")

    AddMicroMenuButton((function()
        local clockDef = {
            ["id"] = "Time",
            ["var"] = "isCustomMicroMenuTime",
            ["isText"] = true,
            ["labelKey"] = "Time",
            ["tooltipKey"] = "Show the time button.",
            ["isSecure"] = false,
        }
        clockDef.onClick = OnClockButtonClick
        return clockDef
    end)())

    AddNativeMicroButton("Housing", "Home.tga", "Housing", "Show the housing button.", "HousingMicroButton")
    AddMicroMenuButton({
        ["id"] = "Hearthstone",
        ["texture"] = MICRO_ICON_PATH .. "Hearthstone.tga",
        ["labelKey"] = "Hearthstone",
        ["tooltipKey"] = "Show the hearthstone button.",
        ["isSecure"] = true,
        ["secureAction"] = "hearthstone",
    })
    AddNativeMicroButton("Guild", "Guild.tga", "Guild / Communities", "Show the guild and communities button.", "GuildMicroButton", "guild")
    AddNativeMicroButton("LFD", "GroupFinder.tga", "Group Finder", "Show the group finder button.", "LFDMicroButton")
    AddMicroMenuButton({
        ["id"] = "MeetingStone",
        ["texture"] = MICRO_ICON_PATH .. "MeetingStone.tga",
        ["labelKey"] = "MeetingStone",
        ["tooltipKey"] = "Show the MeetingStone button.",
        ["isSecure"] = false,
        ["onClick"] = function(self, button) ToggleMeetingStone(self, button) end,
    })
    AddNativeMicroButton("Collections", "Collections.tga", "Collections", "Show the collections button.", "CollectionsMicroButton")
    AddNativeMicroButton("EJ", "EncounterJournal.tga", "Adventure Guide", "Show the adventure guide button.", "EJMicroButton")
    AddNativeMicroButton("Store", "BlizzardShop.tga", "Shop", "Show the shop button.", "StoreMicroButton")
    AddMicroMenuButton({
        ["id"] = "Bags",
        ["texture"] = MICRO_ICON_PATH .. "Bags.tga",
        ["labelKey"] = "Bags",
        ["tooltipKey"] = "Show the bags button.",
        ["badgeKey"] = "bags",
        ["isSecure"] = not (ns.Compat and ns.Compat.IsForever),
        ["secureAction"] = "bags",
        ["onClick"] = ns.Compat and ns.Compat.ToggleForeverBags,
    })
    AddMicroMenuButton({
        ["id"] = "Volume",
        ["texture"] = MICRO_ICON_PATH .. "Volume.tga",
        ["labelKey"] = "Volume",
        ["tooltipLines"] = { "Left Click: Volume Up", "Right Click: Volume Down" },
        ["badgeKey"] = "volume",
        ["isSecure"] = false,
        ["onClick"] = OnVolumeButtonClick,
    })
    AddMicroMenuButton({
        ["id"] = "MainMenu",
        ["texture"] = MICRO_ICON_PATH .. "GameMenu.tga",
        ["labelKey"] = "Game Menu",
        ["tooltipKey"] = "Show the game menu button.",
        ["isSecure"] = false,
        ["onClick"] = OnMainMenuButtonClick,
    })

    AddMicroMenuButton({
        ["id"] = "Macro",
        ["texture"] = MICRO_ICON_PATH .. "Macro.tga",
        ["labelKey"] = "Macros",
        ["tooltipKey"] = "Show the macros button.",
        ["tooltipLines"] = { "Left Click: Toggle Macros" },
        ["isSecure"] = true,
        ["secureAction"] = "macroWindow",
    })
    AddMicroMenuButton({
        ["id"] = "MDT",
        ["texture"] = MICRO_ICON_PATH .. "MDT-256.blp",
        ["textureFilter"] = "TRILINEAR",
        ["labelKey"] = "MDT",
        ["tooltipKey"] = "Show the Mythic Dungeon Tools button.",
        ["tooltipLines"] = { "Left Click: Toggle MDT" },
        ["isSecure"] = false,
        ["forceWhiteIcon"] = true,
        ["onClick"] = ToggleMDT,
    })

    AddMicroMenuButton({
        ["id"] = "GreatVault",
        ["texture"] = MICRO_ICON_PATH .. "GreatVault-256.blp",
        ["textureFilter"] = "TRILINEAR",
        ["labelKey"] = "Great Vault",
        ["tooltipKey"] = "Show the Great Vault button.",
        ["isSecure"] = false,
        ["forceWhiteIcon"] = true,
        ["onClick"] = ToggleGreatVault,
    })
    AddMicroMenuButton({
        ["id"] = "MRT",
        ["texture"] = MICRO_ICON_PATH .. "MRT-256.blp",
        ["textureFilter"] = "TRILINEAR",
        ["labelKey"] = "MRT",
        ["tooltipKey"] = "Show the Method Raid Tools button.",
        ["tooltipLines"] = { "Left Click: Toggle MRT" },
        ["isSecure"] = false,
        ["forceWhiteIcon"] = true,
        ["onClick"] = OpenMRT,
    })

    -- Mouse-button glyphs shared with the info-bar tooltips: tooltip lines
    -- lead with the mouse icon instead of spelling out "Left Click" (see
    -- FormatMouseTooltipLine below).
    local MOUSE_BUTTON_ICONS = {
        ["Left Click"] = "|TInterface\\TUTORIALFRAME\\UI-TUTORIAL-FRAME:11:11:0:0:512:512:12:66:230:307|t ",
        ["Middle Click"] = "|TInterface\\TUTORIALFRAME\\UI-TUTORIAL-FRAME:11:11:0:0:512:512:12:66:430:507|t ",
        ["Right Click"] = "|TInterface\\TUTORIALFRAME\\UI-TUTORIAL-FRAME:11:11:0:0:512:512:12:66:330:407|t ",
    }

    local HEARTHSTONE_SIDE_SETTINGS = {
        {
            dbKey = "customMicroMenuHearthstoneLeft",
            mouseButton = "LeftButton",
            defaultValue = "6948",
            typeAttribute = "type1",
            macroAttribute = "macrotext1",
            labelKey = "Left Click",
        },
        {
            dbKey = "customMicroMenuHearthstoneMiddle",
            mouseButton = "MiddleButton",
            defaultValue = "none",
            typeAttribute = "type3",
            macroAttribute = "macrotext3",
            labelKey = "Middle Click",
        },
        {
            dbKey = "customMicroMenuHearthstoneRight",
            mouseButton = "RightButton",
            defaultValue = ns.HEARTHSTONE_RANDOM_VALUE or "random",
            typeAttribute = "type2",
            macroAttribute = "macrotext2",
            labelKey = "Right Click",
        },
    }

    local function GetHearthstoneActionName(value)
        if ns.GetHearthstoneActionName then return ns.GetHearthstoneActionName(value) end
        if tostring(value or "none") == "none" then return T("No Action") end
        return tostring(value or "")
    end

    local function BuildHearthstoneMacro(value, randomKey)
        if ns.BuildHearthstoneMacro then return ns.BuildHearthstoneMacro(value, randomKey) end
        value = tostring(value or "none")
        if value == "none" or value == "" then return nil end
        local itemID = tonumber(value)
        return itemID and ("/use item:" .. itemID) or nil
    end

    local function ConfigureHearthstoneButton(btn, mouseButton)
        if not btn then return end
        local db = QFXSystemBarDB or ns.defaults or {}
        for _, side in ipairs(HEARTHSTONE_SIDE_SETTINGS) do
            local value = db[side.dbKey]
            if value == nil then value = side.defaultValue end
            if not mouseButton or (side.mouseButton == mouseButton and value == (ns.HEARTHSTONE_RANDOM_VALUE or "random")) then
                local macro = BuildHearthstoneMacro(value, side.dbKey)
                if macro then
                    btn:SetAttribute(side.typeAttribute, "macro")
                    btn:SetAttribute(side.macroAttribute, macro)
                else
                    btn:SetAttribute(side.typeAttribute, nil)
                    btn:SetAttribute(side.macroAttribute, nil)
                end
            end
        end
        if not mouseButton then btn:EnableMouse(true) end
    end

    local function HearthstoneButtonPreClick(btn, mouseButton, down)
        if down or (InCombatLockdown and InCombatLockdown()) then return end
        -- Refresh only the clicked random action before secure OnClick runs.
        ConfigureHearthstoneButton(btn, mouseButton)
    end

    local function GetHearthstoneTooltipLines()
        local db = QFXSystemBarDB or ns.defaults or {}
        local lines = { T("Hearthstone") }
        for _, side in ipairs(HEARTHSTONE_SIDE_SETTINGS) do
            local value = db[side.dbKey]
            if value == nil then value = side.defaultValue end
            if tostring(value or "none") ~= "none" and tostring(value or "") ~= "" then
                local icon = MOUSE_BUTTON_ICONS[side.labelKey]
                lines[#lines + 1] = (icon or (T(side.labelKey) .. ": ")) .. GetHearthstoneActionName(value)
            end
        end
        if #lines == 1 then
            lines[#lines + 1] = T("No Action")
        end
        return lines
    end

    local coreNormalizeButtonID = ns.NormalizeMicroMenuButtonID
    local function NormalizeButtonID(id)
        if coreNormalizeButtonID then
            local normalized = coreNormalizeButtonID(id)
            if normalized then return normalized end
        end
        if type(id) ~= "string" then return nil end
        return id
    end
    ns.NormalizeMicroMenuButtonID = NormalizeButtonID

    local function CopyDefaultButtonOrder()
        local order = {}
        local seen = {}
        for _, id in ipairs(ns.defaultMicroMenuButtonOrder or {}) do
            local normalized = NormalizeButtonID(id)
            if normalized and buttonDefByID[normalized] and not seen[normalized] then
                order[#order + 1] = normalized
                seen[normalized] = true
            end
        end
        for _, def in ipairs(qfxMenuDefinitions) do
            if not seen[def.id] then
                order[#order + 1] = def.id
                seen[def.id] = true
            end
        end
        return order
    end

    local function NormalizeButtonOrder()
        QFXSystemBarDB = QFXSystemBarDB or {}
        local raw = QFXSystemBarDB.customMicroMenuButtonOrder
        if type(raw) ~= "table" then raw = CopyDefaultButtonOrder() end

        local seen, order = {}, {}
        for _, rawID in ipairs(raw) do
            local id = NormalizeButtonID(rawID)
            if buttonDefByID[id] and not seen[id] then
                order[#order + 1] = id
                seen[id] = true
            end
        end
        for _, def in ipairs(qfxMenuDefinitions) do
            if not seen[def.id] then
                order[#order + 1] = def.id
                seen[def.id] = true
            end
        end
        QFXSystemBarDB.customMicroMenuButtonOrder = order
        return order
    end

    local function GetOrderedButtonDefs()
        local ordered = {}
        for _, id in ipairs(NormalizeButtonOrder()) do
            local def = buttonDefByID[id]
            if def then ordered[#ordered + 1] = def end
        end
        return ordered
    end

    function ns.GetMicroMenuButtonOrder()
        local copy = {}
        for _, id in ipairs(NormalizeButtonOrder()) do copy[#copy + 1] = id end
        return copy
    end

    function ns.MoveMicroMenuButton(id, delta)
        local order = NormalizeButtonOrder()
        local index
        for i, v in ipairs(order) do
            if v == id then index = i; break end
        end
        if not index then return end
        local target = index + (delta or 0)
        if target < 1 or target > #order then return end
        order[index], order[target] = order[target], order[index]
        QFXSystemBarDB.customMicroMenuButtonOrder = order
        if ns.OnMicroMenuChanged then ns.OnMicroMenuChanged() end
    end

    -- Reorder only the currently visible buttons while preserving the slots and
    -- relative order of disabled buttons.  The config preview uses a compact
    -- visible-only strip, so its drop index is intentionally visible-only too.
    function ns.MoveMicroMenuButtonTo(id, visibleIndex)
        local order = NormalizeButtonOrder()
        local db = QFXSystemBarDB or {}
        local icons = {}
        local clock
        local from

        for _, value in ipairs(order) do
            local def = buttonDefByID[value]
            if def and db[def.var] == true and (not ns.IsMicroMenuButtonAvailable or ns.IsMicroMenuButtonAvailable(def.id)) then
                if def.isText and not clock then
                    clock = value
                else
                    icons[#icons + 1] = value
                end
            end
        end
        if id == clock then return end -- the clock is intentionally fixed at center

        local visible = {}
        local leftCount = math.floor(#icons / 2)
        for index = 1, leftCount do visible[#visible + 1] = icons[index] end
        if clock then visible[#visible + 1] = clock end
        for index = leftCount + 1, #icons do visible[#visible + 1] = icons[index] end
        for index, value in ipairs(visible) do if value == id then from = index break end end
        if not from then return end

        visibleIndex = math.floor(tonumber(visibleIndex) or from)
        if visibleIndex < 1 then visibleIndex = 1 end
        if visibleIndex > #visible then visibleIndex = #visible end
        if visibleIndex == from then return end

        table.remove(visible, from)
        table.insert(visible, visibleIndex, id)

        -- Remove the fixed clock from the user's displayed drop sequence, then
        -- keep a cross-center drop on the requested side of the clock.
        local desiredIcons = {}
        local desiredClockIndex
        local desiredIDIndex
        for index, value in ipairs(visible) do
            if value == clock then
                desiredClockIndex = index
            else
                desiredIcons[#desiredIcons + 1] = value
                if value == id then desiredIDIndex = #desiredIcons end
            end
        end
        if clock and desiredClockIndex and desiredIDIndex then
            local idDisplayIndex
            for index, value in ipairs(visible) do if value == id then idDisplayIndex = index break end end
            local targetIconIndex = desiredIDIndex
            if idDisplayIndex and idDisplayIndex < desiredClockIndex and targetIconIndex > leftCount then
                -- With a single enabled icon leftCount is 0; position 0 is out of
                -- bounds for table.insert, so the left group starts at slot 1.
                targetIconIndex = math.max(1, leftCount)
            elseif idDisplayIndex and idDisplayIndex > desiredClockIndex and targetIconIndex <= leftCount then
                targetIconIndex = leftCount + 1
            end
            if targetIconIndex ~= desiredIDIndex then
                table.remove(desiredIcons, desiredIDIndex)
                table.insert(desiredIcons, targetIconIndex, id)
            end
        end

        local nextVisible = 1
        for index, value in ipairs(order) do
            local def = buttonDefByID[value]
            if def and not def.isText and db[def.var] == true and (not ns.IsMicroMenuButtonAvailable or ns.IsMicroMenuButtonAvailable(def.id)) then
                order[index] = desiredIcons[nextVisible]
                nextVisible = nextVisible + 1
            end
        end
        QFXSystemBarDB.customMicroMenuButtonOrder = order
        if ns.OnMicroMenuChanged then ns.OnMicroMenuChanged() end
    end

    function ns.ResetMicroMenuButtonOrder()
        QFXSystemBarDB = QFXSystemBarDB or {}
        QFXSystemBarDB.customMicroMenuButtonOrder = CopyDefaultButtonOrder()
        if ns.OnMicroMenuChanged then ns.OnMicroMenuChanged() end
    end

    -- -------------------------------------------------------------------
    -- Hover tooltip: text-only, no background or border
    -- -------------------------------------------------------------------
    local qfxHoverTooltip

    local function EnsureQFXHoverTooltip()
        if qfxHoverTooltip then return qfxHoverTooltip end
        qfxHoverTooltip = CreateFrame("Frame", "QFXSystemBarHoverTooltip", UIParent)
        qfxHoverTooltip:SetFrameStrata("TOOLTIP")
        qfxHoverTooltip:EnableMouse(false)
        qfxHoverTooltip.lines = {}
        qfxHoverTooltip:Hide()
        return qfxHoverTooltip
    end

    -- The action text comes from the localized "Left Click: <action>" key
    -- with its button-name prefix stripped (localized label first, ":" / "："
    -- / "-" separator as fallback), so each locale keeps its own wording.
    local function StripMouseLineSeparators(text)
        local trimmed = text:gsub("^%s+", "")
        local first = trimmed:sub(1, 1)
        while first == ":" or first == "-" or first == " " do
            trimmed = trimmed:sub(2):gsub("^%s+", "")
            first = trimmed:sub(1, 1)
        end
        if trimmed:sub(1, 3) == "：" then
            trimmed = trimmed:sub(4):gsub("^%s+", "")
        end
        return trimmed
    end

    local function FormatMouseTooltipLine(lineKey)
        if type(lineKey) ~= "string" then return T(lineKey) end
        local text = T(lineKey)
        if type(text) ~= "string" then return text end

        local label, icon
        for candidate, candidateIcon in pairs(MOUSE_BUTTON_ICONS) do
            if lineKey:sub(1, #candidate + 1) == candidate .. ":" then
                label, icon = candidate, candidateIcon
                break
            end
        end
        if not icon then return text end

        local rest
        local localizedLabel = T(label)
        if type(localizedLabel) == "string" and localizedLabel ~= ""
            and text:sub(1, #localizedLabel) == localizedLabel then
            rest = StripMouseLineSeparators(text:sub(#localizedLabel + 1))
        end
        if not rest or rest == "" then
            local asciiPos = text:find(":", 1, true)
            local fullPos = text:find("：", 1, true)
            local cut
            if asciiPos and (not fullPos or asciiPos < fullPos) then
                cut = asciiPos + 1
            elseif fullPos then
                cut = fullPos + #"："
            end
            if cut then rest = StripMouseLineSeparators(text:sub(cut)) end
        end
        if rest and rest ~= "" then return icon .. rest end
        return text
    end

    local function ShowQFXHoverTooltip(owner, lines)
        if not owner then return end
        local tip = EnsureQFXHoverTooltip()
        tip.owner = owner
        local maxW, lineH, gap = 0, 0, 2
        for i, text in ipairs(lines or {}) do
            local fs = tip.lines[i]
            if not fs then
                fs = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetJustifyH("CENTER")
                fs:SetShadowColor(0, 0, 0, 1)
                fs:SetShadowOffset(1, -1)
                tip.lines[i] = fs
            end
            fs:ClearAllPoints()
            fs:SetPoint("TOP", tip, "TOP", 0, -((i - 1) * 14))
            fs:SetText(text or "")
            fs:Show()
            maxW = math.max(maxW, fs:GetStringWidth() or 0)
            lineH = lineH + 14
        end
        for i = #(lines or {}) + 1, #tip.lines do
            tip.lines[i]:Hide()
        end
        tip:SetSize(math.max(24, maxW + 4), math.max(14, lineH + gap))
        tip:ClearAllPoints()
        local _, centerY = owner:GetCenter()
        local screenHeight = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or GetScreenHeight() or 768
        if not centerY or centerY <= screenHeight / 2 then
            tip:SetPoint("BOTTOM", owner, "TOP", 0, 5)
        else
            tip:SetPoint("TOP", owner, "BOTTOM", 0, -5)
        end
        tip:Show()
    end

    -- Game Menu button hover readout (hover-only, zero idle cost).
    -- Same system readout as the info-bar fps item (FPS, home/world latency,
    -- memory total), collapsed by default: hold Shift to expand the per-addon
    -- memory list. Footer hints document this button's own clicks (Left: game
    -- menu, Right: addon list). The ticker below only runs while the tooltip
    -- is visible (same 1s cadence as the info-bar fps tooltip) and stops on
    -- leave. Click actions from the info-bar tooltip (collect memory / CPU
    -- view) are intentionally not copied: this button's clicks are taken.
    local qfxGameMenuTooltipTicker
    local qfxGameMenuTooltipOwner
    local GAME_MENU_TOOLTIP_INTERVAL = 1

    local function StopGameMenuTooltipTicker()
        if qfxGameMenuTooltipTicker then
            if qfxGameMenuTooltipTicker.Cancel then pcall(qfxGameMenuTooltipTicker.Cancel, qfxGameMenuTooltipTicker) end
            qfxGameMenuTooltipTicker = nil
        end
        qfxGameMenuTooltipOwner = nil
    end

    local function ColorQFXMenuFPS(fps)
        fps = tonumber(fps or 0) or 0
        if fps < 15 then return "|cffD80909" .. fps .. "|r" end
        if fps < 30 then return "|cffE8DA0F" .. fps .. "|r" end
        return "|cff0CD809" .. fps .. "|r"
    end

    local function ColorQFXMenuLatency(latency)
        latency = tonumber(latency or 0) or 0
        if latency < 250 then return "|cff0CD809" .. latency .. "|r" end
        if latency < 500 then return "|cffE8DA0F" .. latency .. "|r" end
        return "|cffD80909" .. latency .. "|r"
    end

    -- Standalone addon-memory scan (mirrors the info-bar fps tooltip, without
    -- depending on the load-on-demand InfoBar module). 30s cache like InfoBar.
    local qfxMenuAddonInfo = {}
    local qfxMenuAddonListBuilt
    local qfxMenuLastMemoryScan
    local qfxMenuCachedMemoryTotal = 0

    local function BuildQFXMenuAddonList()
        if qfxMenuAddonListBuilt then return end
        qfxMenuAddonListBuilt = true
        wipe(qfxMenuAddonInfo)
        local addons = C_AddOns
        local num = addons and addons.GetNumAddOns and addons.GetNumAddOns() or 0
        for i = 1, num do
            local name, title, _, loadable = addons.GetAddOnInfo(i)
            if loadable then qfxMenuAddonInfo[#qfxMenuAddonInfo + 1] = { index = i, name = name, title = title or name, memory = 0, loaded = false } end
        end
    end

    local function IsQFXMenuAddonLoaded(index)
        if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(index) end
        if _G.IsAddOnLoaded then return _G.IsAddOnLoaded(index) end
        return false
    end

    local function FormatQFXMenuMemory(value)
        value = tonumber(value or 0) or 0
        if value > 1024 then return string.format("%.1f mb", value / 1024) end
        return string.format("%.0f kb", value)
    end

    local function UpdateQFXMenuAddonMemory()
        BuildQFXMenuAddonList()
        local now = GetTime and GetTime() or 0
        if qfxMenuLastMemoryScan and now - qfxMenuLastMemoryScan < 30 then
            return qfxMenuCachedMemoryTotal
        end
        qfxMenuLastMemoryScan = now
        local updateMemory = UpdateAddOnMemoryUsage or (C_AddOns and C_AddOns.UpdateAddOnMemoryUsage)
        local getMemory = GetAddOnMemoryUsage or (C_AddOns and C_AddOns.GetAddOnMemoryUsage)
        if updateMemory then pcall(updateMemory) end
        local total = 0
        for _, data in ipairs(qfxMenuAddonInfo) do
            data.loaded = IsQFXMenuAddonLoaded(data.index)
            if data.loaded and getMemory then
                data.memory = getMemory(data.name) or 0
                total = total + data.memory
            else
                data.memory = 0
            end
        end
        table.sort(qfxMenuAddonInfo, function(a, b)
            if a.memory == b.memory then return tostring(a.title) < tostring(b.title) end
            return a.memory > b.memory
        end)
        qfxMenuCachedMemoryTotal = total
        return total
    end

    local function ShowGameMenuTooltip(frame)
        if not frame then return end
        qfxGameMenuTooltipOwner = frame
        GameTooltip:SetOwner(frame, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        local _, centerY = frame:GetCenter()
        local screenHeight = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or GetScreenHeight() or 768
        if not centerY or centerY <= screenHeight / 2 then
            GameTooltip:SetPoint("BOTTOM", frame, "TOP", 0, 8)
        else
            GameTooltip:SetPoint("TOP", frame, "BOTTOM", 0, -8)
        end
        GameTooltip:ClearLines()
        local fps = math.floor((GetFramerate and GetFramerate() or 0) + 0.5)
        local home, world = 0, 0
        if GetNetStats then
            local _, _, h, w = GetNetStats()
            home, world = h or 0, w or 0
        end
        GameTooltip:AddDoubleLine("FPS", ColorQFXMenuFPS(fps), 0, .6, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(T("Home Latency"), ColorQFXMenuLatency(home) .. " ms", .6, .8, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(T("World Latency"), ColorQFXMenuLatency(world) .. " ms", .6, .8, 1, 1, 1, 1)
        GameTooltip:AddLine(" ")
        local total = UpdateQFXMenuAddonMemory()
        GameTooltip:AddDoubleLine(T("System"), FormatQFXMenuMemory(total), 0, .6, 1, .6, .8, 1)
        -- Collapsed by default: only the hidden-count hint shows. Hold Shift
        -- to expand the full per-addon memory list (rebuilt by the 1s hover
        -- ticker, so pressing/releasing Shift updates within a second).
        local expanded = IsShiftKeyDown and IsShiftKeyDown()
        if expanded then
            GameTooltip:AddLine(" ")
            for _, data in ipairs(qfxMenuAddonInfo) do
                if data.loaded then
                    GameTooltip:AddDoubleLine(data.title, FormatQFXMenuMemory(data.memory), 1, 1, 1, .6, .8, 1)
                end
            end
        else
            local loaded = 0
            for _, data in ipairs(qfxMenuAddonInfo) do
                if data.loaded then loaded = loaded + 1 end
            end
            if loaded > 0 then
                local hiddenFmt = T("%d Hidden")
                local hiddenText = hiddenFmt:find("%%d") and (hiddenFmt:format(loaded)) or (loaded .. " hidden")
                GameTooltip:AddDoubleLine(hiddenText, T("Hold Shift"), .6, .8, 1, .6, .8, 1)
            end
        end
        -- This button's clicks stay as-is (Left: game menu, Right: addon list);
        -- the info-bar fps tooltip's memory/CPU click actions are not copied.
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(" ", MOUSE_BUTTON_ICONS["Left Click"] .. T("Open Game Menu") .. " ", 1, 1, 1, .6, .8, 1)
        GameTooltip:AddDoubleLine(" ", MOUSE_BUTTON_ICONS["Right Click"] .. T("Open AddOns") .. " ", 1, 1, 1, .6, .8, 1)
        GameTooltip:Show()
        if not qfxGameMenuTooltipTicker and C_Timer and C_Timer.NewTicker then
            qfxGameMenuTooltipTicker = C_Timer.NewTicker(GAME_MENU_TOOLTIP_INTERVAL, function()
                local owner = qfxGameMenuTooltipOwner
                local menu = _G.QFXSystemBarFrame
                if not owner or not owner:IsShown() or not owner:IsMouseOver() or not menu or menu:GetAlpha() <= 0 or not GameTooltip:IsOwned(owner) then
                    StopGameMenuTooltipTicker()
                    if owner and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
                    return
                end
                ShowGameMenuTooltip(owner)
            end)
        end
    end

    local function HideQFXTooltip()
        if ns.StopGreatVaultTooltip then ns.StopGreatVaultTooltip() end
        StopGameMenuTooltipTicker()
        if qfxHoverTooltip then qfxHoverTooltip:Hide(); qfxHoverTooltip.owner = nil end
        GameTooltip:Hide()
    end

    local function ShowOldStyleButtonTooltip(frame, def)
        if def and def.id == "GreatVault" then
            ns.ShowGreatVaultTooltip(frame)
            return
        end
        if def and def.id == "MainMenu" then
            ShowGameMenuTooltip(frame)
            return
        end
        if def and def.secureAction == "hearthstone" then
            ShowQFXHoverTooltip(frame, GetHearthstoneTooltipLines())
            return
        end
        if def and def.id == "MeetingStone" then
            if ns.ShowPremadeAddonTooltip and ns.ShowPremadeAddonTooltip(frame) then
                HideQFXTooltip()
                return
            end
            local name = (ns.GetPremadeAddonDisplayName and ns.GetPremadeAddonDisplayName()) or "MeetingStone"
            ShowQFXHoverTooltip(frame, { name })
            return
        end
        if def and def.tooltipLines then
            local lines = {}
            if def.labelKey or def.label then
                lines[#lines + 1] = T(def.labelKey or def.label)
            end
            for _, lineKey in ipairs(def.tooltipLines) do
                lines[#lines + 1] = FormatMouseTooltipLine(lineKey)
            end
            ShowQFXHoverTooltip(frame, lines)
            return
        end
        ShowQFXHoverTooltip(frame, { T((def and (def.labelKey or def.label or def.tooltipKey or def.tooltip)) or "") })
    end

    local function ShowOldStyleClockTooltip(frame)
        ShowQFXHoverTooltip(frame, {
            FormatMouseTooltipLine("Left Click: Open Calendar"),
            FormatMouseTooltipLine("Right Click: Clean Memory"),
            FormatMouseTooltipLine("Middle Click: Reload UI"),
        })
    end

    -- -------------------------------------------------------------------
    -- QFX palette helpers
    -- -------------------------------------------------------------------
    local playerClassRGB
    local clockTintRGB = { r = 1, g = 1, b = 1 }

    local function ReadPlayerClassRGB()
        if playerClassRGB == nil then
            local _, classToken = UnitClass("player")
            playerClassRGB = (RAID_CLASS_COLORS and classToken and RAID_CLASS_COLORS[classToken]) or false
        end
        local color = playerClassRGB
        if not color then
            return 1, 1, 1
        end
        return color.r or 1, color.g or 1, color.b or 1
    end

    local function ReadHexColorSetting(dbKey, defaultHex)
        local hex = (QFXSystemBarDB and QFXSystemBarDB[dbKey]) or defaultHex or "FFFFFFFF"
        local ok, color = pcall(CreateColorFromHexString, hex)
        if ok and color then
            return color:GetRGB()
        end
        return 1, 1, 1
    end

    local function ResolveClockTint()
        local db = QFXSystemBarDB or {}
        local choice = db.customMicroMenuClockColorMode or "class"
        if choice == "custom" then
            return ReadHexColorSetting("customMicroMenuClockCustomColor", db.customMicroMenuTextColor or "FFFFFFFF")
        elseif choice == "original" then
            return 1, 1, 1
        end
        return ReadPlayerClassRGB()
    end

    local function RefreshClockTintCache()
        local r, g, b = ResolveClockTint()
        clockTintRGB.r, clockTintRGB.g, clockTintRGB.b = r, g, b
    end

    local function ResolveIconTint()
        local db = QFXSystemBarDB or {}
        local choice = db.customMicroMenuIconColorMode or "class"
        if choice == "original" then
            return nil
        elseif choice == "custom" then
            return ReadHexColorSetting("customMicroMenuIconCustomColor", db.customMicroMenuTextColor or "FFFFFFFF")
        end
        return ReadPlayerClassRGB()
    end


    -- -------------------------------------------------------------------
    -- Button extra text counters
    -- -------------------------------------------------------------------
    local qfxButtonPool = {}
    local badgeValues = { friends = 0, guild = nil, bags = 0, durability = nil, volume = nil }
    local badgeUpdatePending = {}
    local RefreshQFXClockWidgets, StartQFXClockTicker, StopQFXClockTicker, RefreshPulseTickerState
    local IsMicroMenuEnabledNow

    local function GetBadgeColorRGB(badgeKey)
        local db = QFXSystemBarDB or {}
        local mode = db.customMicroMenuBadgeColorMode or "original"
        if mode == "class" then return ReadPlayerClassRGB() end
        if mode == "custom" then return ReadHexColorSetting("customMicroMenuBadgeCustomColor", db.customMicroMenuBadgeTextColor or "FFFFFFFF") end
        return 1, 1, 1
    end

    local function IsBadgeEnabled(key)
        local db = QFXSystemBarDB or ns.defaults or {}
        local map = ns.microMenuBadgeSettingByKey or {}
        local settingKey = map[key]
        if settingKey then
            return db[settingKey] ~= false
        end

        -- Backward-compatible fallback for very old builds that only had the
        -- multi-select customMicroMenuBadgeDisplay table.
        local display = db and db.customMicroMenuBadgeDisplay
        return type(display) == "table" and display[key] and true or false
    end

    local function ClampPercent(value)
        value = tonumber(value) or 0
        if value < 0 then return 0 end
        if value > 100 then return 100 end
        return value
    end

    local function GetMasterVolumePercent()
        local raw
        if C_CVar and C_CVar.GetCVar then
            raw = C_CVar.GetCVar("Sound_MasterVolume")
        elseif GetCVar then
            raw = GetCVar("Sound_MasterVolume")
        end
        local value = tonumber(raw)
        if not value then return 0 end
        return ClampPercent(math.floor((value * 100) + 0.5))
    end

    local function SetMasterVolumePercent(percent)
        local clamped = ClampPercent(percent)
        local cvarValue = ("%.2f"):format(clamped / 100)
        if C_CVar and C_CVar.SetCVar then
            C_CVar.SetCVar("Sound_MasterVolume", cvarValue)
        elseif SetCVar then
            SetCVar("Sound_MasterVolume", cvarValue)
        end
        return clamped
    end

    AdjustMasterVolume = function(delta)
        return SetMasterVolumePercent(GetMasterVolumePercent() + (tonumber(delta) or 0))
    end

    -- Volume uses the same managed badge text as friends, durability, guild,
    -- and bag slots, but it remains hover-only. Do not create a separate
    -- centered FontString; this keeps font, color, position, and refresh
    -- behavior unified while preserving the old "show on mouseover" behavior.
    local function IsVolumeBadge(def)
        return def and def.badgeKey == "volume"
    end

    local function HideVolumeButtonText(btn)
        if not btn then return end
        btn.qfxVolumeBadgeHover = nil
        if btn.qfxBadgeText and btn.qfxDefinition and IsVolumeBadge(btn.qfxDefinition) then
            btn.qfxBadgeText:Hide()
        end
    end

    local function ShouldShowBadgeOnButton(btn, def)
        if IsVolumeBadge(def) then
            return btn and btn.qfxVolumeBadgeHover == true
        end
        return true
    end

    ShowVolumeButtonText = function(btn)
        if not btn then return end
        btn.qfxVolumeBadgeHover = true
        RefreshBadgeValue("volume")
        UpdateButtonBadge(btn, btn.qfxDefinition)
    end

    local function GetOnlineFriendCount()
        local total = 0

        if C_FriendList and C_FriendList.GetNumOnlineFriends then
            local ok, count = pcall(C_FriendList.GetNumOnlineFriends)
            if ok and count then total = total + count end
        elseif GetNumFriends and GetFriendInfo then
            local ok, count = pcall(GetNumFriends)
            if ok and count then
                for i = 1, count do
                    local okInfo, _, _, _, _, connected = pcall(GetFriendInfo, i)
                    if okInfo and connected then total = total + 1 end
                end
            end
        end

        if BNGetNumFriends then
            local ok, _, online = pcall(BNGetNumFriends)
            if ok and online then total = total + online end
        end

        return total
    end

    local function GetOnlineGuildCount()
        if not IsInGuild or not IsInGuild() then return nil end
        if GetNumGuildMembers then
            local ok, _, online = pcall(GetNumGuildMembers)
            if ok and online then return online end
        end
        return 0
    end

    local function GetFreeBagSlots()
        local free = 0
        local getFree = C_Container and C_Container.GetContainerNumFreeSlots
        if not getFree then return 0 end

        for bag = 0, NUM_BAG_SLOTS or 4 do
            local ok, count = pcall(getFree, bag)
            if ok and count then free = free + count end
        end

        local reagentBag = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
        if reagentBag then
            local ok, count = pcall(getFree, reagentBag)
            if ok and count then free = free + count end
        end

        return free
    end

    local function GetEquippedDurabilityPercentText()
        -- Display only: calculate a text badge from equipped item durability.
        -- This does not touch the character icon texture, secure attributes,
        -- button size, or the micro-menu layout.
        local percent = ns.GetEquippedDurabilityPercent and ns.GetEquippedDurabilityPercent()
        return percent ~= nil and tostring(percent) or nil
    end

    RefreshBadgeValue = function(kind)
        if kind == "friends" or kind == "all" then
            badgeValues.friends = GetOnlineFriendCount()
        end
        if kind == "guild" or kind == "all" then
            badgeValues.guild = GetOnlineGuildCount()
        end
        if kind == "bags" or kind == "all" then
            badgeValues.bags = GetFreeBagSlots()
        end
        if kind == "durability" or kind == "all" then
            badgeValues.durability = GetEquippedDurabilityPercentText()
        end
        if kind == "volume" or kind == "all" then
            badgeValues.volume = GetMasterVolumePercent()
        end
    end

    local function StopBadgeHeartbeat(btn)
        if btn and btn.qfxBadgeHeartbeat then btn.qfxBadgeHeartbeat:Stop() end
        if btn and btn.qfxBadgeText then btn.qfxBadgeText:SetAlpha(1) end
    end

    local function IsLowDurabilityBadge(def, value)
        if not def or def.badgeKey ~= "durability" then return false end
        local percent = tonumber(value)
        return percent ~= nil and percent < 50
    end

    local function EnsureBadgeText(btn)
        if not btn.qfxBadgeText then
            btn.qfxBadgeText = btn:CreateFontString(nil, "OVERLAY")
            btn.qfxBadgeText:SetJustifyH("RIGHT")
            btn.qfxBadgeText:SetJustifyV("BOTTOM")
            btn.qfxBadgeText:SetShadowColor(0, 0, 0, 1)
            btn.qfxBadgeText:SetShadowOffset(1, -1)
            if btn.qfxBadgeText.SetDrawLayer then btn.qfxBadgeText:SetDrawLayer("OVERLAY", 7) end

            -- A FontString must have a font before any SetText() call.
            -- Set a safe default immediately so nil/hidden counters, such as
            -- guild count on characters without a guild, can be hidden safely.
            local defaultIconSize = btn.qfxIconSize or (QFXSystemBarDB and QFXSystemBarDB.customMicroMenuIconSize) or 30
            local defaultFontSize = ns.GetMicroMenuBadgeFontSize(defaultIconSize)
            btn.qfxBadgeText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", defaultFontSize, "OUTLINE")
        end
        return btn.qfxBadgeText
    end

    local function EnsureBadgeHeartbeat(btn)
        if not btn or not btn.qfxBadgeText then return nil end
        if btn.qfxBadgeHeartbeat then return btn.qfxBadgeHeartbeat end

        local ag = btn.qfxBadgeText:CreateAnimationGroup()
        ag:SetLooping("REPEAT")

        local fadeOut = ag:CreateAnimation("Alpha")
        fadeOut:SetFromAlpha(1)
        fadeOut:SetToAlpha(0.22)
        fadeOut:SetDuration(0.45)
        fadeOut:SetOrder(1)

        local fadeIn = ag:CreateAnimation("Alpha")
        fadeIn:SetFromAlpha(0.22)
        fadeIn:SetToAlpha(1)
        fadeIn:SetDuration(0.45)
        fadeIn:SetOrder(2)

        ag:SetScript("OnPlay", function()
            if btn.qfxBadgeText then btn.qfxBadgeText:SetAlpha(1) end
        end)
        ag:SetScript("OnStop", function()
            if btn.qfxBadgeText then btn.qfxBadgeText:SetAlpha(1) end
        end)

        btn.qfxBadgeHeartbeat = ag
        return ag
    end

    local function StartBadgeHeartbeat(btn, def)
        if not btn or not def or not btn.qfxBadgeText then return end
        local value = badgeValues[def.badgeKey]
        if not IsBadgeEnabled(def.badgeKey) or not IsLowDurabilityBadge(def, value) then return end
        local ag = EnsureBadgeHeartbeat(btn)
        if ag and not ag:IsPlaying() then
            btn.qfxBadgeText:SetAlpha(1)
            ag:Play()
        end
    end

    local function ApplyBadgeVisualState(btn, def, value, refreshLayout)
        local iconSize = btn.qfxIconSize or (QFXSystemBarDB and QFXSystemBarDB.customMicroMenuIconSize) or 30
        local fontSize = ns.GetMicroMenuBadgeFontSize(iconSize)
        local isLowDurability = IsLowDurabilityBadge(def, value)
        local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        local text = EnsureBadgeText(btn)

        text:SetFont(fontPath, fontSize, "OUTLINE")
        -- The menu host uses SecureFrameTemplate, so anchoring a child region is
        -- protected. In combat keep the last out-of-combat anchor; the text,
        -- colour and visibility below are all unprotected and still update.
        if refreshLayout and not (InCombatLockdown and InCombatLockdown()) then
            text:ClearAllPoints()
            text:SetPoint("BOTTOMRIGHT", btn.mmIcon or btn, "BOTTOMRIGHT", 2, -2)
        end

        -- Keep the durability number on the same color system as other extra text.
        -- Low durability warning is alpha heartbeat only; no orange color, glow, or thick outline.
        local r, g, b = GetBadgeColorRGB(def and def.badgeKey)
        text:SetTextColor(r, g, b)
        text:SetShadowColor(0, 0, 0, 1)
        text:SetShadowOffset(1, -1)
        if isLowDurability then
            StartBadgeHeartbeat(btn, def)
        else
            StopBadgeHeartbeat(btn)
        end
    end

    UpdateButtonBadge = function(btn, def)
        if not btn or not def or not def.badgeKey then
            if btn and btn.qfxBadgeText then btn.qfxBadgeText:Hide() end
            StopBadgeHeartbeat(btn)
            return
        end

        local text = EnsureBadgeText(btn)
        local value = badgeValues[def.badgeKey]
        if not IsBadgeEnabled(def.badgeKey) or value == nil or not ShouldShowBadgeOnButton(btn, def) then
            text:Hide()
            StopBadgeHeartbeat(btn)
            return
        end

        ApplyBadgeVisualState(btn, def, value, true)
        text:SetText(tostring(value))
        text:Show()
    end

    local function UpdateBadgeTextOnly(btn, def)
        -- Runtime counter refresh path: only touch the existing FontString and heartbeat state.
        -- Never rebuild buttons, move frames, resize buttons, or modify secure attributes here.
        if not btn or not def or not def.badgeKey or not btn.qfxBadgeText then return end

        local value = badgeValues[def.badgeKey]
        if not IsBadgeEnabled(def.badgeKey) or value == nil or not ShouldShowBadgeOnButton(btn, def) then
            -- Only hide nil/disabled/hover-gated counters. Do not call SetText("") here;
            -- this runtime path must not rebuild the button or refresh icon textures.
            btn.qfxBadgeText:Hide()
            StopBadgeHeartbeat(btn)
            return
        end

        ApplyBadgeVisualState(btn, def, value, false)
        btn.qfxBadgeText:SetText(tostring(value))
        btn.qfxBadgeText:Show()
    end

    local function UpdateAllBadges(refreshValues)
        -- Full badge style/layout refresh. This is used only from button rebuilds or UI option changes.
        -- Event-driven count updates use UpdateBadgeTextOnly() instead.
        if refreshValues then RefreshBadgeValue("all") end
        for id, btn in pairs(qfxButtonPool or {}) do
            UpdateButtonBadge(btn, buttonDefByID[id])
        end
    end

    local function UpdateBadgeTextsOnly(kind)
        kind = kind or "all"
        for id, btn in pairs(qfxButtonPool or {}) do
            local def = buttonDefByID[id]
            if def and def.badgeKey and (kind == "all" or kind == def.badgeKey) then
                UpdateBadgeTextOnly(btn, def)
            end
        end
    end

    RequestBadgeUpdate = function(kind, delay)
        if not IsMicroMenuEnabledNow() then return end
        kind = kind or "all"
        if badgeUpdatePending[kind] then return end
        badgeUpdatePending[kind] = true
        if C_Timer and C_Timer.After then
            C_Timer.After(delay or 0.2, function()
                badgeUpdatePending[kind] = nil
                local previous = badgeValues[kind]
                RefreshBadgeValue(kind)
                -- Bursty events often leave the displayed counter unchanged
                -- (bag swaps, roster churn, durability events at 100%).
                -- Skip FontString/color/shadow writes in that case; full
                -- configuration refreshes still use UpdateAllBadges.
                if kind == "all" or previous ~= badgeValues[kind] then UpdateBadgeTextsOnly(kind) end
                if RefreshPulseTickerState then RefreshPulseTickerState() end
            end)
        else
            badgeUpdatePending[kind] = nil
            local previous = badgeValues[kind]
            RefreshBadgeValue(kind)
            if kind == "all" or previous ~= badgeValues[kind] then UpdateBadgeTextsOnly(kind) end
            if RefreshPulseTickerState then RefreshPulseTickerState() end
        end
    end

    ns.RefreshMicroMenuBadges = function(refreshValues)
        UpdateAllBadges(refreshValues)
        if ns.UpdateMicroMenuEventRegistration then ns.UpdateMicroMenuEventRegistration() end
    end

    -- Settings-only light path for font/colour changes. Re-style the already
    -- visible counters from cached values without rescanning durability, bags,
    -- friends or guild and without re-anchoring every badge FontString.
    ns.RefreshMicroMenuBadgeStyles = function()
        UpdateBadgeTextsOnly("all")
    end

    -- -------------------------------------------------------------------
    -- Icon styles and normalization
    -- -------------------------------------------------------------------
    -- Supports four icon styles: ElvUI WindTools GameBar-inspired icons plus three web icon sets.
    -- Each icon set is normalized into the same button cell size for consistent alignment.
    local ICON_STYLE_OPTIONS = {
        original = {
            folder = "Interface\\AddOns\\QFXSystemBar\\Media\\MicroMenu\\",
            files = {
                Character    = "Character.tga",
                Social       = "Friends.tga",
                Profession   = "Profession.tga",
                PlayerSpells = "SpellBook.tga",
                Achievement  = "Achievements.tga",
                QuestLog     = "MissionReports.tga",
                Housing      = "Home.tga",
                Hearthstone  = "Hearthstone.tga",
                Guild        = "Guild.tga",
                LFD          = "GroupFinder.tga",
                MeetingStone = "MeetingStone.tga",
                Collections  = "Collections.tga",
                EJ           = "EncounterJournal.tga",
                Store        = "BlizzardShop.tga",
                Bags         = "Bags.tga",
                Volume       = "Volume.tga",
                MainMenu     = "GameMenu.tga",
                Macro        = "Macro.tga",
            },
        },
        gameicons = {
            folder = "Interface\\AddOns\\QFXSystemBar\\Media\\MicroMenu\\GameIcons\\",
            files = { Legacy = "Legacy.blp", Character = "Character.blp", Social = "Social.blp", Profession = "Profession.blp", PlayerSpells = "PlayerSpells.blp", Achievement = "Achievement.blp", QuestLog = "QuestLog.blp", Housing = "Housing.blp", Hearthstone = "Hearthstone.blp", Guild = "Guild.blp", LFD = "LFD.blp", MeetingStone = "MeetingStone.blp", Collections = "Collections.blp", EJ = "EJ.blp", Store = "Store.blp", Bags = "Bags.blp", Volume = "Volume.blp", MainMenu = "MainMenu.blp", Macro = "Macro.blp" },
        },
        lucide = {
            folder = "Interface\\AddOns\\QFXSystemBar\\Media\\MicroMenu\\Lucide\\",
            files = { Legacy = "Legacy.blp", Character = "Character.blp", Social = "Social.blp", Profession = "Profession.blp", PlayerSpells = "PlayerSpells.blp", Achievement = "Achievement.blp", QuestLog = "QuestLog.blp", Housing = "Housing.blp", Hearthstone = "Hearthstone.blp", Guild = "Guild.blp", LFD = "LFD.blp", MeetingStone = "MeetingStone.blp", Collections = "Collections.blp", EJ = "EJ.blp", Store = "Store.blp", Bags = "Bags.blp", Volume = "Volume.blp", MainMenu = "MainMenu.blp", Macro = "Macro.blp" },
        },
        tabler = {
            folder = "Interface\\AddOns\\QFXSystemBar\\Media\\MicroMenu\\Tabler\\",
            files = { Legacy = "Legacy.blp", Character = "Character.blp", Social = "Social.blp", Profession = "Profession.blp", PlayerSpells = "PlayerSpells.blp", Achievement = "Achievement.blp", QuestLog = "QuestLog.blp", Housing = "Housing.blp", Hearthstone = "Hearthstone.blp", Guild = "Guild.blp", LFD = "LFD.blp", MeetingStone = "MeetingStone.blp", Collections = "Collections.blp", EJ = "EJ.blp", Store = "Store.blp", Bags = "Bags.blp", Volume = "Volume.blp", MainMenu = "MainMenu.blp", Macro = "Macro.blp" },
        },
    }

    -- Shared utility artwork has its own padding, independent of the theme.
    -- Square crops enclose the alpha bounds plus one pixel on the longest
    -- side, matching the other normalized icons without stretching the logo.
    local SHARED_ICON_TEX_COORDS = {
        MDT        = { 0.0234375, 0.9765625, 0.0234375, 0.9765625 },
        MRT        = { 0.078125, 0.890625, 0.078125, 0.890625 },
        GreatVault = { 0.1171875, 0.8828125, 0.0859375, 0.8515625 },
    }

    local ICON_TEX_COORDS = {
        original = {},
        gameicons = {
            Macro         = { 0.046875, 0.976562, 0.023438, 0.960938 },
            Achievement   = { 0.093750, 0.906250, 0.031250, 0.968750 },
            Bags          = { 0.062500, 0.937500, 0.031250, 0.968750 },
            Character     = { 0.156250, 0.843750, 0.031250, 1.000000 },
            Collections   = { 0.062500, 0.937500, 0.093750, 0.906250 },
            EJ            = { 0.062500, 0.937500, 0.062500, 0.937500 },
            Guild         = { 0.031250, 0.968750, 0.031250, 0.968750 },
            Hearthstone   = { 0.093750, 0.906250, 0.031250, 0.968750 },
            Housing       = { 0.031250, 0.968750, 0.031250, 0.968750 },
            LFD           = { 0.031250, 0.968750, 0.031250, 0.968750 },
            MainMenu      = { 0.031250, 0.968750, 0.031250, 0.968750 },
            PlayerSpells  = { 0.031250, 0.968750, 0.031250, 0.968750 },
            Profession    = { 0.125000, 0.968750, 0.031250, 0.968750 },
            QuestLog      = { 0.062500, 0.968750, 0.031250, 0.968750 },
            Social        = { 0.031250, 0.968750, 0.062500, 0.937500 },
            Store         = { 0.093750, 0.906250, 0.031250, 0.968750 },
        },
        lucide = {
            Macro         = { 0.125000, 0.875000, 0.039062, 0.960938 },
            Achievement   = { 0.031250, 0.968750, 0.031250, 0.968750 },
            Bags          = { 0.125000, 0.875000, 0.031250, 0.968750 },
            Character     = { 0.156250, 0.843750, 0.062500, 0.937500 },
            Collections   = { 0.031250, 0.968750, 0.031250, 0.968750 },
            EJ            = { 0.062500, 0.937500, 0.093750, 0.906250 },
            Guild         = { 0.125000, 0.875000, 0.031250, 0.968750 },
            Hearthstone   = { 0.062500, 0.968750, 0.062500, 0.968750 },
            Housing       = { 0.062500, 0.937500, 0.031250, 0.937500 },
            LFD           = { 0.031250, 0.968750, 0.062500, 0.937500 },
            MainMenu      = { 0.062500, 0.937500, 0.031250, 0.968750 },
            PlayerSpells  = { 0.031250, 0.968750, 0.062500, 0.937500 },
            Profession    = { 0.031250, 0.968750, 0.062500, 0.968750 },
            QuestLog      = { 0.031250, 0.968750, 0.062500, 0.937500 },
            Social        = { 0.031250, 0.968750, 0.062500, 0.937500 },
            Store         = { 0.062500, 0.937500, 0.031250, 0.968750 },
        },
        tabler = {
            Macro         = { 0.164062, 0.835938, 0.078125, 0.921875 },
            Achievement   = { 0.062500, 0.937500, 0.125000, 0.937500 },
            Bags          = { 0.156250, 0.843750, 0.062500, 0.937500 },
            Character     = { 0.187500, 0.812500, 0.062500, 0.937500 },
            Collections   = { 0.062500, 0.937500, 0.062500, 0.937500 },
            EJ            = { 0.062500, 0.937500, 0.125000, 0.875000 },
            Guild         = { 0.156250, 0.843750, 0.093750, 0.937500 },
            Hearthstone   = { 0.062500, 0.968750, 0.062500, 0.968750 },
            Housing       = { 0.062500, 0.937500, 0.062500, 0.937500 },
            LFD           = { 0.062500, 0.937500, 0.062500, 0.937500 },
            MainMenu      = { 0.062500, 0.937500, 0.062500, 0.937500 },
            PlayerSpells  = { 0.062500, 0.937500, 0.156250, 0.843750 },
            Profession    = { 0.093750, 0.937500, 0.093750, 0.937500 },
            QuestLog      = { 0.156250, 0.843750, 0.062500, 0.937500 },
            Social        = { 0.062500, 0.937500, 0.062500, 0.937500 },
            Store         = { 0.125000, 0.875000, 0.062500, 0.937500 },
        },
    }

    local function GetIconStyleKey()
        local key = QFXSystemBarDB and QFXSystemBarDB.customMicroMenuIconStyle or "gameicons"
        if not ICON_STYLE_OPTIONS[key] then key = "original" end
        return key
    end

    local function GetIconTexture(def)
        local style = ICON_STYLE_OPTIONS[GetIconStyleKey()] or ICON_STYLE_OPTIONS.original
        local key = def and (def.textureKey or def.id)
        local file = key and style.files and style.files[key]
        if file then return style.folder .. file end
        return def and def.texture
    end

    local function ApplyIconTexCoords(texture, def)
        local styleKey = GetIconStyleKey()
        local key = def and (def.textureKey or def.id)
        local styleCoords = ICON_TEX_COORDS[styleKey] or ICON_TEX_COORDS.original
        local c = key and (SHARED_ICON_TEX_COORDS[key] or (styleCoords and styleCoords[key]))
        if c then
            texture:SetTexCoord(c[1], c[2], c[3], c[4])
        else
            texture:SetTexCoord(0, 1, 0, 1)
        end
    end

    -- Read-only visual data for the draggable config preview.  Keeping this in
    -- the runtime module means the preview always follows the selected icon set
    -- without duplicating the texture tables in QFXSystemBar_Config.
    function ns.GetMicroMenuPreviewIconData(id)
        local def = buttonDefByID[NormalizeButtonID(id)]
        if not def then return nil end
        local styleKey = GetIconStyleKey()
        local styleCoords = ICON_TEX_COORDS[styleKey] or ICON_TEX_COORDS.original
        local key = def.textureKey or def.id
        local coords = SHARED_ICON_TEX_COORDS[key] or (styleCoords and styleCoords[key])
        if coords then
            return GetIconTexture(def), coords[1], coords[2], coords[3], coords[4], def.isText == true, def.textureFilter
        end
        return GetIconTexture(def), 0, 1, 0, 1, def.isText == true, def.textureFilter
    end

    local function ReleaseButtonIconTexture(btn)
        if not (btn and btn.mmIcon) then return end
        btn.mmIcon:SetTexture(nil)
        btn.mmIcon:SetTexCoord(0, 1, 0, 1)
        btn.mmIcon:Hide()
        btn.qfxLoadedIconTexture = nil
    end

    local function ReleaseAllMicroMenuIconTextures()
        for _, btn in pairs(qfxButtonPool or {}) do
            ReleaseButtonIconTexture(btn)
        end
    end

    local function ApplyButtonIconTexture(btn, def)
        if not (btn and btn.mmIcon) then return end
        local texturePath = GetIconTexture(def)
        if btn.qfxLoadedIconTexture ~= texturePath then
            -- Keep only the selected icon set referenced by live Texture objects.
            -- Hidden/old theme textures are cleared before the new path is applied.
            btn.mmIcon:SetTexture(nil)
            if texturePath then
                -- Large outline icons need their mip chain when reduced to menu size.
                btn.mmIcon:SetTexture(texturePath, nil, nil, def.textureFilter)
            end
            btn.qfxLoadedIconTexture = texturePath
        end
        ApplyIconTexCoords(btn.mmIcon, def)
    end

    -- -------------------------------------------------------------------
    -- QFX clock utility
    -- -------------------------------------------------------------------
    local function PadClockNumber(value)
        return ("%02d"):format(tonumber(value) or 0)
    end

    local function ReadClockSource()
        local db = QFXSystemBarDB or {}
        if db.customMicroMenuTimeMode == "server" then
            local serverHour, serverMinute = GetGameTime()
            return serverHour or 0, serverMinute or 0
        end
        local localTime = date("*t") or {}
        return localTime.hour or 0, localTime.min or 0
    end

    local function BuildClockTextParts()
        local hour, minute = ReadClockSource()
        local useTwelveHour = QFXSystemBarDB and QFXSystemBarDB.customMicroMenuTimeFormat == "12h"
        if useTwelveHour then
            hour = hour % 12
            if hour < 1 then
                hour = 12
            end
            return tostring(hour), PadClockNumber(minute)
        end
        return PadClockNumber(hour), PadClockNumber(minute)
    end

    local function BuildClockSignature()
        local hourText, minuteText = BuildClockTextParts()
        return ("%s:%s"):format(hourText, minuteText)
    end

    -- -------------------------------------------------------------------
    -- QFX clock update system
    -- -------------------------------------------------------------------
    local qfxClockButtons = {}
    local previousClockSignature = false
    local qfxClockTicker

    IsMicroMenuEnabledNow = function()
        return QFXSystemBarDB and QFXSystemBarDB.isCustomMicroMenu == true
    end

    local function GetSelectedTimeFont()
        local db = QFXSystemBarDB
        if ns.ResolveMicroMenuTimeFont then
            return ns.ResolveMicroMenuTimeFont(db and db.customMicroMenuTimeFont or "default")
        end
        return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    end

    local function GetClockNumberVerticalOffset()
        local db = QFXSystemBarDB or {}
        return tonumber(db.customMicroMenuTimeTextYOffset) or 0
    end

    local function ApplyTimeFont(fs, textSize, outlineStyle)
        if not fs then return end
        local fontPath = GetSelectedTimeFont()
        local ok
        if outlineStyle and outlineStyle ~= "" then
            ok = fs:SetFont(fontPath, textSize, outlineStyle)
        else
            ok = fs:SetFont(fontPath, textSize)
        end
        -- Some localized font files may not exist on every client.  If the
        -- selected font fails, fall back to the client's normal text font.
        if not ok then
            if outlineStyle and outlineStyle ~= "" then
                fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", textSize, outlineStyle)
            else
                fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", textSize)
            end
        end
        fs:SetJustifyH("CENTER")
        if fs.SetJustifyV then fs:SetJustifyV("MIDDLE") end
    end

    -- Cache the 60-sample width scan per font/size/flags. ApplyButtonVisuals
    -- calls this on every rebuild; without a cache each option change costs
    -- 60 SetText + GetStringWidth. Cache hits avoid touching the FontString.
    local fixedTimePartWidthCache = {}
    local function GetFixedTimePartWidth(fs)
        if not fs then return 1 end
        local cacheKey
        if fs.GetFont then
            local ok, fontPath, fontSize, fontFlags = pcall(fs.GetFont, fs)
            if ok then cacheKey = tostring(fontPath or "") .. "|" .. tostring(fontSize or "") .. "|" .. tostring(fontFlags or "") end
        end
        if cacheKey then
            local cached = fixedTimePartWidthCache[cacheKey]
            if cached then return cached end
        end
        local oldText = fs:GetText()
        local maxWidth = 1
        for i = 0, 59 do
            fs:SetText(string.format("%02d", i))
            local width = fs:GetStringWidth() or 0
            if width > maxWidth then
                maxWidth = width
            end
        end
        fs:SetText(oldText or "")
        local result = math.ceil(maxWidth)
        if cacheKey then
            -- Fonts are a small fixed set; bound the table defensively.
            local count = 0
            for _ in pairs(fixedTimePartWidthCache) do count = count + 1 end
            if count >= 16 then wipe(fixedTimePartWidthCache) end
            fixedTimePartWidthCache[cacheKey] = result
        end
        return result
    end

    local function GetClockTextHeight(fs, fallbackSize)
        if not fs then return math.max(1, tonumber(fallbackSize) or 1) end
        local oldText = fs:GetText()
        fs:SetText("00")
        local height = fs.GetStringHeight and fs:GetStringHeight() or nil
        fs:SetText(oldText or "")
        return math.max(1, math.ceil(tonumber(height) or tonumber(fallbackSize) or 1))
    end

    local qfxColonBlinkTicker
    local qfxColonBlinkVisible = true
    local COLON_BLINK_INTERVAL = 1.0

    -- The blink owns the anchor alpha and nothing else. Every colon region keeps
    -- the shown/hidden state ApplyButtonVisuals gave it, so the coloured dots and
    -- their black outline backings always fade as one unit and the region list is
    -- never reshuffled once per second.
    local function SetClockColonVisible(btn, visible)
        if not btn or not btn.timeColonAnchor then return end
        btn.timeColonAnchor:SetAlpha(visible and 1 or 0)
    end

    -- The menu is faded with SetAlpha (never hidden), so IsVisible() stays
    -- true in hidden modes. The tickers must check the alpha to avoid running
    -- forever while the bar is invisible.
    local function IsQFXMenuVisible()
        local frame = _G.QFXSystemBarFrame
        return frame ~= nil and frame:IsVisible() and (not frame.GetAlpha or frame:GetAlpha() > 0)
    end

    local function StopClockColonBlinkTicker(resetVisible)
        if qfxColonBlinkTicker then
            qfxColonBlinkTicker:Cancel()
            qfxColonBlinkTicker = nil
        end
        if resetVisible then
            qfxColonBlinkVisible = true
            for _, btn in ipairs(qfxClockButtons) do
                SetClockColonVisible(btn, true)
            end
        end
    end

    local function TickClockColonBlink()
        if not IsMicroMenuEnabledNow() or #qfxClockButtons == 0 or not IsQFXMenuVisible() then
            StopClockColonBlinkTicker(true)
            return
        end

        qfxColonBlinkVisible = not qfxColonBlinkVisible
        local anyVisible = false
        for _, btn in ipairs(qfxClockButtons) do
            if btn:IsVisible() then
                anyVisible = true
                SetClockColonVisible(btn, qfxColonBlinkVisible)
            end
        end

        if not anyVisible then
            StopClockColonBlinkTicker(true)
        end
    end

    local function StartClockColonBlinkTicker()
        if not C_Timer or not C_Timer.NewTicker then return end
        if qfxColonBlinkTicker then return end
        qfxColonBlinkVisible = true
        for _, btn in ipairs(qfxClockButtons) do
            if btn:IsVisible() then
                SetClockColonVisible(btn, true)
            end
        end
        qfxColonBlinkTicker = C_Timer.NewTicker(COLON_BLINK_INTERVAL, TickClockColonBlink)
    end

    local function StartTimeColonPulse(btn)
        if not btn or not btn.timeColonAnchor then return end
        SetClockColonVisible(btn, qfxColonBlinkVisible)
        StartClockColonBlinkTicker()
    end

    local function StopTimeColonPulse(btn)
        SetClockColonVisible(btn, true)
    end

    local function StopAllClockColonPulses()
        StopClockColonBlinkTicker(true)
    end

    local function UpdateTimeButton(btn)
        if not btn or not btn.timeHour or not btn.timeMinute or not btn.timeColonAnchor then return end
        local h, m = BuildClockTextParts()
        btn.timeHour:SetText(h)
        btn.timeMinute:SetText(m)
        btn.qfxTimeString = ("%s:%s"):format(h, m)
    end

    local CLOCK_REFRESH_INTERVAL = 30

    RefreshQFXClockWidgets = function()
        -- Hidden modes fade the frame to alpha 0 instead of hiding it; stop
        -- the 30s ticker instead of rebuilding clock text nobody can see.
        if not IsQFXMenuVisible() then
            if StopQFXClockTicker then StopQFXClockTicker() end
            return
        end
        local t = BuildClockSignature()
        local changed = previousClockSignature ~= t
        previousClockSignature = t
        for _, btn in ipairs(qfxClockButtons) do
            if btn:IsVisible() then
                if changed or btn.qfxTimeString ~= t then
                    UpdateTimeButton(btn)
                end
                StartTimeColonPulse(btn)
            end
        end
    end

    StartQFXClockTicker = function()
        if not C_Timer or not C_Timer.NewTicker then return end
        if qfxClockTicker then return end
        qfxClockTicker = C_Timer.NewTicker(CLOCK_REFRESH_INTERVAL, RefreshQFXClockWidgets)
    end

    StopQFXClockTicker = function()
        if qfxClockTicker then
            qfxClockTicker:Cancel()
            qfxClockTicker = nil
        end
        StopAllClockColonPulses()
    end

    RefreshPulseTickerState = function()
        if not IsMicroMenuEnabledNow() then
            if StopQFXClockTicker then StopQFXClockTicker() end
            return
        end
        if #qfxClockButtons > 0 and IsQFXMenuVisible() then
            if RefreshQFXClockWidgets then RefreshQFXClockWidgets() end
            if StartQFXClockTicker then StartQFXClockTicker() end
        elseif StopQFXClockTicker then
            StopQFXClockTicker()
        end
    end

    -- -------------------------------------------------------------------
    -- MainMenu button two-line FPS/latency readout (badge-style, like the
    -- guild-count / durability numbers: FPS on top, latency below).
    -- Lifecycle is independent from the clock tickers: one 5s ticker (same
    -- cadence as the info-bar fps item) that only runs while the micro menu
    -- is enabled and the MainMenu button is actually visible. Hidden or
    -- disabled states stop it, so nothing refreshes when closed.
    -- -------------------------------------------------------------------
    local qfxMenuFPSTicker
    local MENU_FPS_REFRESH_INTERVAL = 5

    local function HideMenuFPSButtonText(btn)
        if not btn then return end
        if btn.qfxFpsTop then btn.qfxFpsTop:Hide() end
        if btn.qfxFpsMs then btn.qfxFpsMs:Hide() end
    end

    local function EnsureMenuFPSTexts(btn, iconSize)
        if not btn then return end
        -- Same size as the other extra-text counters (durability, friends,
        -- guild, bags): the two stacked lines overlay the icon like badges do.
        local fontSize = ns.GetMicroMenuBadgeFontSize(iconSize)
        local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        if not btn.qfxFpsTop then
            btn.qfxFpsTop = btn:CreateFontString(nil, "OVERLAY")
            btn.qfxFpsTop:SetJustifyH("RIGHT")
            btn.qfxFpsTop:SetJustifyV("BOTTOM")
            btn.qfxFpsTop:SetShadowColor(0, 0, 0, 1)
            btn.qfxFpsTop:SetShadowOffset(1, -1)
            if btn.qfxFpsTop.SetDrawLayer then btn.qfxFpsTop:SetDrawLayer("OVERLAY", 7) end
        end
        if not btn.qfxFpsMs then
            btn.qfxFpsMs = btn:CreateFontString(nil, "OVERLAY")
            btn.qfxFpsMs:SetJustifyH("RIGHT")
            btn.qfxFpsMs:SetJustifyV("BOTTOM")
            btn.qfxFpsMs:SetShadowColor(0, 0, 0, 1)
            btn.qfxFpsMs:SetShadowOffset(1, -1)
            if btn.qfxFpsMs.SetDrawLayer then btn.qfxFpsMs:SetDrawLayer("OVERLAY", 7) end
        end
        btn.qfxFpsTop:SetFont(fontPath, fontSize, "OUTLINE")
        btn.qfxFpsMs:SetFont(fontPath, fontSize, "OUTLINE")
        btn.qfxFpsTop:ClearAllPoints()
        btn.qfxFpsMs:ClearAllPoints()
        btn.qfxFpsMs:SetPoint("BOTTOMRIGHT", btn.mmIcon or btn, "BOTTOMRIGHT", 2, -2)
        btn.qfxFpsTop:SetPoint("BOTTOMRIGHT", btn.qfxFpsMs, "TOPRIGHT", 0, 1)
    end

    local function UpdateMenuFPSButtonText(btn)
        if not btn or not btn.qfxFpsTop or not btn.qfxFpsMs then return end
        -- Toggle lives in Extra Text settings; colors stay automatic
        -- green/yellow/red thresholds and are never user-settable.
        if not IsBadgeEnabled("fps") then
            HideMenuFPSButtonText(btn)
            return
        end
        local fps = math.floor((GetFramerate and GetFramerate() or 0) + 0.5)
        local home, world = 0, 0
        if GetNetStats then
            local _, _, h, w = GetNetStats()
            home, world = h or 0, w or 0
        end
        local ms = math.max(home, world)
        local key = fps .. "|" .. ms
        if btn.qfxFpsTextKey ~= key then
            btn.qfxFpsTextKey = key
            btn.qfxFpsTop:SetText(ColorQFXMenuFPS(fps))
            btn.qfxFpsMs:SetText(ColorQFXMenuLatency(ms))
        end
        if not btn.qfxFpsTop:IsShown() then btn.qfxFpsTop:Show() end
        if not btn.qfxFpsMs:IsShown() then btn.qfxFpsMs:Show() end
    end

    local function GetMenuFPSButton()
        local btn = qfxButtonPool and qfxButtonPool.MainMenu
        if btn and btn.qfxDefinition and btn.qfxDefinition.id == "MainMenu" then return btn end
        return nil
    end

    local function StopMenuFPSTicker(hideTexts)
        if qfxMenuFPSTicker then
            qfxMenuFPSTicker:Cancel()
            qfxMenuFPSTicker = nil
        end
        if hideTexts then HideMenuFPSButtonText(GetMenuFPSButton()) end
    end

    local function StartMenuFPSTicker()
        if qfxMenuFPSTicker then return end
        if not C_Timer or not C_Timer.NewTicker then return end
        qfxMenuFPSTicker = C_Timer.NewTicker(MENU_FPS_REFRESH_INTERVAL, function()
            local btn = GetMenuFPSButton()
            if not IsBadgeEnabled("fps") or not IsMicroMenuEnabledNow() or not btn or not btn:IsVisible() or not IsQFXMenuVisible() then
                StopMenuFPSTicker(true)
                return
            end
            UpdateMenuFPSButtonText(btn)
        end)
    end

    local function RefreshMenuFPSState()
        if not IsBadgeEnabled("fps") or not IsMicroMenuEnabledNow() then
            StopMenuFPSTicker(true)
            return
        end
        local btn = GetMenuFPSButton()
        if btn and btn:IsVisible() and IsQFXMenuVisible() then
            UpdateMenuFPSButtonText(btn)
            StartMenuFPSTicker()
        else
            StopMenuFPSTicker(true)
        end
    end

    -- Called by the Config module when extra-text visibility or styling changes.
    ns.RefreshMenuFPSBadge = function()
        local btn = GetMenuFPSButton()
        if btn then EnsureMenuFPSTexts(btn, btn.qfxIconSize) end
        RefreshMenuFPSState()
    end

    ns.RefreshPulseTickerState = function()
        if RefreshPulseTickerState then RefreshPulseTickerState() end
    end

    -- -------------------------------------------------------------------
    -- Frame and buttons
    -- -------------------------------------------------------------------
    local qfxMicroMenuFrame = nil

    local HOVER_SCALE = 1.2
    local dragOverlay = nil

    local pendingMicroMenuRefresh = false
    local combatDeferredMicroMenu = false

    local function IsCombatLocked()
        return InCombatLockdown and InCombatLockdown()
    end

    -- Hover scaling only changes QFX's own Texture display size. It does not
    -- alter the secure button's click rect, action attributes or shown state,
    -- so it is not an action-bar protected operation. Keep it identical for
    -- every icon in and out of combat; the combat-end reset below remains a
    -- safety net for an icon left enlarged.
    ns.ResetMicroMenuHoverScales = function()
        for _, btn in pairs(qfxButtonPool) do
            if btn.mmIcon and btn.qfxIconSize then
                btn.mmIcon:SetSize(btn.qfxIconSize, btn.qfxIconSize)
            end
        end
    end

    local function RoundPixel(value, fallback)
        value = tonumber(value) or fallback or 0
        if value >= 0 then
            return math.floor(value + 0.5)
        end
        return math.ceil(value - 0.5)
    end

    local function SaveCurrentPosition()
        if not qfxMicroMenuFrame or not QFXSystemBarDB then return end
        local left, right, top = qfxMicroMenuFrame:GetLeft(), qfxMicroMenuFrame:GetRight(), qfxMicroMenuFrame:GetTop()
        local uiW, uiH = UIParent:GetWidth(), UIParent:GetHeight()
        if left and right and top and uiW and uiH then
            QFXSystemBarDB.customMicroMenuPositionX = RoundPixel(((left + right) / 2) - (uiW / 2), 0)
            QFXSystemBarDB.customMicroMenuPositionY = RoundPixel(top - uiH, 0)
        end
    end

    local function EnsureDragOverlay()
        if dragOverlay then return dragOverlay end
        dragOverlay = CreateFrame("Frame", "QFXSystemBarDragOverlay", UIParent)
        dragOverlay:SetFrameStrata("DIALOG")
        -- Keep the drag layer invisible and exactly aligned with the menu. This
        -- feels like dragging the menu itself without modifying secure buttons.
        -- The menu frame remains clamped, so it cannot be dragged away.
        dragOverlay:SetClampedToScreen(false)
        dragOverlay:EnableMouse(true)
        dragOverlay:RegisterForDrag("LeftButton")

        dragOverlay:SetScript("OnDragStart", function()
            if InCombatLockdown() then
                print("|cFF33FF99QFX|r - |cFFEE8800" .. T("Cannot move position in combat.") .. "|r")
                return
            end
            if qfxMicroMenuFrame then
                qfxMicroMenuFrame:SetMovable(true)
                qfxMicroMenuFrame:StartMoving()
            end
        end)
        dragOverlay:SetScript("OnDragStop", function()
            if qfxMicroMenuFrame then
                qfxMicroMenuFrame:StopMovingOrSizing()
                SaveCurrentPosition()
                if ns.OnMicroMenuPositionChanged then ns.OnMicroMenuPositionChanged() end
            end
        end)
        dragOverlay:Hide()
        return dragOverlay
    end

    local function UpdateUnlockOverlay()
        if not qfxMicroMenuFrame then return end
        local db = QFXSystemBarDB
        if not db or not db.customMicroMenuUnlocked or not db.isCustomMicroMenu then
            if dragOverlay then dragOverlay:Hide() end
            return
        end
        local overlay = EnsureDragOverlay()
        overlay:ClearAllPoints()
        overlay:SetPoint("CENTER", qfxMicroMenuFrame, "CENTER", 0, 0)
        overlay:SetSize(math.max(1, qfxMicroMenuFrame:GetWidth()), math.max(1, qfxMicroMenuFrame:GetHeight()))
        overlay:Show()
    end

    local function ApplyButtonVisuals(btn, def, iconSize, textSize, outlineStyle)
        btn:ClearAllPoints()

        if def.isText then
            ReleaseButtonIconTexture(btn)
            if not btn.clockGroup then
                btn.clockGroup = CreateFrame("Frame", nil, btn)
            end
            if not btn.timeHour then
                btn.timeHour = btn:CreateFontString(nil, "OVERLAY")
                btn.timeMinute = btn:CreateFontString(nil, "OVERLAY")
                btn.timeColonAnchor = CreateFrame("Frame", nil, btn)
                -- Pin the outline backings below the coloured dots with explicit
                -- sublevels. Same-layer regions have no guaranteed relative order,
                -- and a backing drawn on top reads as a solid black dot.
                btn.timeColonTopShadow = btn.timeColonAnchor:CreateTexture(nil, "OVERLAY", nil, 1)
                btn.timeColonBottomShadow = btn.timeColonAnchor:CreateTexture(nil, "OVERLAY", nil, 1)
                btn.timeColonTop = btn.timeColonAnchor:CreateTexture(nil, "OVERLAY", nil, 2)
                btn.timeColonBottom = btn.timeColonAnchor:CreateTexture(nil, "OVERLAY", nil, 2)
            end

            ApplyTimeFont(btn.timeHour, textSize, outlineStyle)
            ApplyTimeFont(btn.timeMinute, textSize, outlineStyle)

            local fixedTimePartWidth = GetFixedTimePartWidth(btn.timeHour)
            btn.timeHour:SetWidth(fixedTimePartWidth)
            btn.timeMinute:SetWidth(fixedTimePartWidth)
            btn.timeHour:SetJustifyH("RIGHT")
            btn.timeMinute:SetJustifyH("LEFT")
            if btn.timeHour.SetWordWrap then btn.timeHour:SetWordWrap(false) end
            if btn.timeMinute.SetWordWrap then btn.timeMinute:SetWordWrap(false) end

            btn.timeHour:SetTextColor(clockTintRGB.r, clockTintRGB.g, clockTintRGB.b)
            btn.timeMinute:SetTextColor(clockTintRGB.r, clockTintRGB.g, clockTintRGB.b)

            local dotSize = math.max(3, math.floor(textSize * 0.13 + 0.5))
            local dotOffset = math.max(4, math.floor(textSize * 0.18 + 0.5))
            local clockTextHeight = GetClockTextHeight(btn.timeHour, textSize)
            local clockHeight = math.max(iconSize or 0, clockTextHeight)
            local numberYOffset = GetClockNumberVerticalOffset()
            -- Mirror the hour/minute outline flags onto the colon: a black
            -- backing square behind each dot reads like outlined text.
            local colonOutlineWidth = 0
            if outlineStyle == "THICKOUTLINE" then
                colonOutlineWidth = 2
            elseif outlineStyle and outlineStyle ~= "" then
                colonOutlineWidth = 1
            end
            local colonShadowSize = dotSize + colonOutlineWidth * 2
            btn.timeColonAnchor:SetSize(dotSize + 2, clockHeight)
            btn.timeColonTop:SetSize(dotSize, dotSize)
            btn.timeColonBottom:SetSize(dotSize, dotSize)
            btn.timeColonTop:SetColorTexture(clockTintRGB.r, clockTintRGB.g, clockTintRGB.b, 1)
            btn.timeColonBottom:SetColorTexture(clockTintRGB.r, clockTintRGB.g, clockTintRGB.b, 1)
            if btn.timeColonTopShadow and btn.timeColonBottomShadow then
                btn.timeColonTopShadow:SetColorTexture(0, 0, 0, 1)
                btn.timeColonBottomShadow:SetColorTexture(0, 0, 0, 1)
                btn.timeColonTopShadow:SetSize(colonShadowSize, colonShadowSize)
                btn.timeColonBottomShadow:SetSize(colonShadowSize, colonShadowSize)
                if colonOutlineWidth > 0 then
                    btn.timeColonTopShadow:Show()
                    btn.timeColonBottomShadow:Show()
                else
                    btn.timeColonTopShadow:Hide()
                    btn.timeColonBottomShadow:Hide()
                end
            end

            btn.timeHour:ClearAllPoints()
            btn.timeMinute:ClearAllPoints()
            btn.clockGroup:ClearAllPoints()
            btn.timeColonAnchor:ClearAllPoints()
            btn.timeColonTop:ClearAllPoints()
            btn.timeColonBottom:ClearAllPoints()
            if btn.timeColonTopShadow then btn.timeColonTopShadow:ClearAllPoints() end
            if btn.timeColonBottomShadow then btn.timeColonBottomShadow:ClearAllPoints() end
            btn.clockGroup:SetSize(1, clockHeight)
            btn.clockGroup:SetPoint("CENTER", btn, "CENTER", 0, 0)
            btn.timeColonAnchor:SetPoint("CENTER", btn.clockGroup, "CENTER", 0, 0)
            btn.timeColonTop:SetPoint("CENTER", btn.timeColonAnchor, "CENTER", 0, dotOffset)
            btn.timeColonBottom:SetPoint("CENTER", btn.timeColonAnchor, "CENTER", 0, -dotOffset)
            if btn.timeColonTopShadow then btn.timeColonTopShadow:SetPoint("CENTER", btn.timeColonAnchor, "CENTER", 0, dotOffset) end
            if btn.timeColonBottomShadow then btn.timeColonBottomShadow:SetPoint("CENTER", btn.timeColonAnchor, "CENTER", 0, -dotOffset) end
            -- Treat the clock as one fixed-width layout item, just like an icon
            -- button. The outer button width is calculated only during a full
            -- rebuild/style refresh; regular time ticks only update the text.
            local colonGap = 4
            local clockWidth = (fixedTimePartWidth * 2) + btn.timeColonAnchor:GetWidth() + (colonGap * 2)
            btn.timeHour:SetHeight(clockTextHeight)
            btn.timeMinute:SetHeight(clockTextHeight)
            btn.timeHour:SetPoint("RIGHT", btn.timeColonAnchor, "LEFT", -colonGap, numberYOffset)
            btn.timeMinute:SetPoint("LEFT", btn.timeColonAnchor, "RIGHT", colonGap, numberYOffset)

            btn.qfxClockWidth = math.max(1, math.ceil(clockWidth))
            btn:SetSize(btn.qfxClockWidth, math.max(clockHeight, clockHeight + math.abs(numberYOffset) * 2))

            btn.clockGroup:Show()
            btn.timeHour:Show()
            btn.timeColonAnchor:Show()
            btn.timeColonTop:Show()
            btn.timeColonBottom:Show()
            btn.timeMinute:Show()
            if btn.mmIcon then btn.mmIcon:Hide() end

            -- Apply the blink phase last so no later Show() can override it.
            UpdateTimeButton(btn)
            StartTimeColonPulse(btn)
        else
            if not btn.mmIcon then
                btn.mmIcon = btn:CreateTexture(nil, "OVERLAY")
            end
            btn.mmIcon:ClearAllPoints()
            ApplyButtonIconTexture(btn, def)
            btn.qfxIconSize = iconSize
            btn.mmIcon:SetSize(iconSize, iconSize)
            local numberYOffset = math.abs(GetClockNumberVerticalOffset())
            local rowHeight = math.max(iconSize, (tonumber(textSize) or iconSize) + numberYOffset * 2)
            btn:SetSize(iconSize, rowHeight)
            btn.mmIcon:SetPoint("CENTER", btn, "CENTER", 0, 0)
            local r, g, b = ResolveIconTint()
            local iconTexture = btn.mmIcon
            if r and not def.forceWhiteIcon then
                iconTexture:SetVertexColor(r, g, b)
            else
                iconTexture:SetVertexColor(1, 1, 1)
            end
            btn.mmIcon:Show()
            if def and def.id == "MainMenu" then
                EnsureMenuFPSTexts(btn, iconSize)
                UpdateMenuFPSButtonText(btn)
            else
                HideMenuFPSButtonText(btn)
            end
            StopTimeColonPulse(btn)
            if btn.clockGroup then btn.clockGroup:Hide() end
            if btn.timeHour then btn.timeHour:Hide() end
            if btn.timeColonAnchor then btn.timeColonAnchor:Hide() end
            if btn.timeMinute then btn.timeMinute:Hide() end
        end

        if def and def.badgeKey == "volume" then
            btn.qfxVolumeBadgeHover = nil
        end
        UpdateButtonBadge(btn, def)
    end

    -- Settings-only light path for icon and clock colour pickers. Recolour the
    -- existing regions from the updated DB instead of rebuilding every button,
    -- re-measuring clock widths or re-running secure placement each drag tick.
    ns.RefreshMicroMenuColorTints = function()
        RefreshClockTintCache()
        for id, btn in pairs(qfxButtonPool or {}) do
            local def = buttonDefByID[id]
            if def and btn:IsShown() then
                if def.isText then
                    local r, g, b = clockTintRGB.r, clockTintRGB.g, clockTintRGB.b
                    if btn.timeHour then btn.timeHour:SetTextColor(r, g, b) end
                    if btn.timeMinute then btn.timeMinute:SetTextColor(r, g, b) end
                    if btn.timeColonTop then btn.timeColonTop:SetColorTexture(r, g, b, 1) end
                    if btn.timeColonBottom then btn.timeColonBottom:SetColorTexture(r, g, b, 1) end
                elseif btn.mmIcon and not def.forceWhiteIcon then
                    local r, g, b = ResolveIconTint()
                    if r then
                        btn.mmIcon:SetVertexColor(r, g, b)
                    else
                        btn.mmIcon:SetVertexColor(1, 1, 1)
                    end
                elseif btn.mmIcon then
                    btn.mmIcon:SetVertexColor(1, 1, 1)
                end
            end
        end
    end

    local function CollectMenuButtonsForDisplay(db)
        local list = {}
        for _, def in ipairs(GetOrderedButtonDefs()) do
            if db and db[def.var] and (not ns.IsMicroMenuButtonAvailable or ns.IsMicroMenuButtonAvailable(def.id)) then
                list[#list + 1] = def
            end
        end
        return list
    end

    local function HideButtonForReuse(btn)
        if not btn then return end
        btn.qfxVolumeBadgeHover = nil
        if btn.qfxBadgeText then btn.qfxBadgeText:Hide() end
        HideMenuFPSButtonText(btn)
        StopBadgeHeartbeat(btn)
        StopTimeColonPulse(btn)
        ReleaseButtonIconTexture(btn)
        btn:Hide()
        btn:ClearAllPoints()
    end

    local function HideAllConstructedButtons()
        for _, btn in pairs(qfxButtonPool) do
            HideButtonForReuse(btn)
        end
    end

    local function MicroButtonOnEnter(self)
        local def = self.qfxDefinition
        if def and def.isText then
            ShowOldStyleClockTooltip(self)
        else
            ShowOldStyleButtonTooltip(self, def)
        end
        if def and def.id == "MainMenu" then
            -- Paint immediately and make sure the 5s visible-only ticker is
            -- running (covers any path where it stopped while hidden).
            UpdateMenuFPSButtonText(self)
            RefreshMenuFPSState()
        end
        if def and def.id == "Volume" then
            ShowVolumeButtonText(self)
        end
        if def and def.id == "MeetingStone" and type(ns.SetLycheeHostHover) == "function" then
            -- Lychee hosts its own logo texture over the QFX MeetingStone icon.
            -- Animate that region too, otherwise the hosted icon never grows.
            ns.SetLycheeHostHover(self, true, HOVER_SCALE)
        end
        if self.mmIcon and not (def and def.isText) then
            local size = self.qfxIconSize or (QFXSystemBarDB and QFXSystemBarDB.customMicroMenuIconSize) or 30
            self.mmIcon:SetSize(size * HOVER_SCALE, size * HOVER_SCALE)
        end
    end

    local function MicroButtonOnLeave(self)
        local def = self.qfxDefinition
        HideQFXTooltip()
        if def and def.id == "MeetingStone" then
            if ns.HidePremadeAddonTooltip then ns.HidePremadeAddonTooltip(self) end
            if type(ns.SetLycheeHostHover) == "function" then ns.SetLycheeHostHover(self, false) end
        end
        if def and def.id == "Volume" then
            HideVolumeButtonText(self)
        end
        if self.mmIcon then
            local size = self.qfxIconSize or (QFXSystemBarDB and QFXSystemBarDB.customMicroMenuIconSize) or 30
            self.mmIcon:SetSize(size, size)
        end
    end

    local function CreateOrGetMenuButton(def)
        local name = "QFXSystemBarButton_" .. def.id
        local btn = qfxButtonPool[def.id] or _G[name]
        if btn then return btn end

        local template = def.isSecure and "SecureActionButtonTemplate,SecureHandlerStateTemplate" or nil
        btn = CreateFrame("Button", name, qfxMicroMenuFrame, template)
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
        btn:SetScript("OnEnter", MicroButtonOnEnter)
        btn:SetScript("OnLeave", MicroButtonOnLeave)
        btn:SetScript("OnHide", function(self)
            if qfxGameMenuTooltipOwner == self then StopGameMenuTooltipTicker() end
            if qfxHoverTooltip and qfxHoverTooltip.owner == self then
                qfxHoverTooltip:Hide()
                qfxHoverTooltip.owner = nil
            end
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        return btn
    end

    local function SetSecureClickAttribute(button, attributeName, attributeValue)
        if button then
            button:SetAttribute(attributeName, attributeValue)
        end
    end

    local function AssignButtonAction(btn, def)
        btn.qfxDefinition = def

        -- Important: secure buttons must keep the click handler installed by
        -- SecureActionButtonTemplate. Native micro-menu buttons are opened by
        -- pre-bound secure click forwarding, so they can still be clicked in
        -- combat without running a Lua fallback. Non-secure buttons keep normal
        -- Lua OnClick handlers.
        if not def.isSecure then
            btn:SetScript("OnClick", def.onClick)
            return
        end

        SetSecureClickAttribute(btn, "useOnKeyDown", false)

        if def.secureAction == "bags" then
            ns.Compat.ConfigureBagButton(btn)
            return
        end

        if def.secureAction == "macroWindow" then
            ConfigureMacroButton(btn)
            return
        end

        if def.secureAction == "hearthstone" then
            btn:SetScript("PreClick", HearthstoneButtonPreClick)
            ConfigureHearthstoneButton(btn)
            return
        end

        if def.secureAction == "nativeClick" then
            local targetButton = ResolveNativeMicroButton(def)
            SetSecureClickAttribute(btn, "type1", targetButton and "click" or nil)
            SetSecureClickAttribute(btn, "clickbutton1", targetButton)
            btn:EnableMouse(targetButton and true or false)
        end
    end

    local function BuildVisibleButtons(definitions, iconSize, textSize, outlineStyle)
        local placed = {}
        StopAllClockColonPulses()
        wipe(qfxClockButtons)
        previousClockSignature = false

        for _, def in ipairs(definitions) do
            local btn = CreateOrGetMenuButton(def)
            AssignButtonAction(btn, def)
            ApplyButtonVisuals(btn, def, iconSize, textSize, outlineStyle)
            qfxButtonPool[def.id] = btn
            placed[#placed + 1] = btn
            if def.isText then qfxClockButtons[#qfxClockButtons + 1] = btn end
        end

        return placed
    end

    local function MeasureButtonRow(buttons, spacing)
        local width, height = 0, 0
        for index, btn in ipairs(buttons) do
            width = width + (btn:GetWidth() or 0)
            if index < #buttons then width = width + spacing end
            height = math.max(height, btn:GetHeight() or 0)
        end
        return width, height
    end

    local function BuildClockCenteredOrder(buttons)
        -- Keep the clock as the center item of the custom micro menu.
        -- Icon buttons are split automatically around it:
        -- 6 icons = 3 / clock / 3, 7 icons = 3 / clock / 4, 8 icons = 4 / clock / 4.
        -- If the clock is disabled, the original button order is preserved.
        local clockButton
        local icons = {}
        for _, btn in ipairs(buttons or {}) do
            local def = btn and btn.qfxDefinition
            if def and def.isText and not clockButton then
                clockButton = btn
            elseif btn then
                icons[#icons + 1] = btn
            end
        end

        if not clockButton then
            return buttons
        end

        local arranged = {}
        local leftCount = math.floor(#icons / 2)
        for index = 1, leftCount do
            arranged[#arranged + 1] = icons[index]
        end
        arranged[#arranged + 1] = clockButton
        for index = leftCount + 1, #icons do
            arranged[#arranged + 1] = icons[index]
        end
        return arranged
    end

    local function LayoutButtonRow(buttons, spacing)
        local offset = 0
        for buttonIndex = 1, #buttons do
            local btn = buttons[buttonIndex]
            btn:ClearAllPoints()
            btn:SetPoint("LEFT", qfxMicroMenuFrame, "LEFT", offset, 0)
            btn:Show()
            offset = offset + (btn:GetWidth() or 0) + spacing
        end
    end

    local function RebuildQFXMicroMenu()
        if not qfxMicroMenuFrame then return end

        local db = QFXSystemBarDB
        local menuEnabled = db and db.isCustomMicroMenu
        if not menuEnabled then
            StopQFXClockTicker()
            StopMenuFPSTicker(true)
            ReleaseAllMicroMenuIconTextures()
            qfxMicroMenuFrame:Hide()
            if dragOverlay then dragOverlay:Hide() end
            return
        end

        local visibleDefs = CollectMenuButtonsForDisplay(db)
        if #visibleDefs == 0 then
            StopQFXClockTicker()
            StopMenuFPSTicker(true)
            ReleaseAllMicroMenuIconTextures()
            qfxMicroMenuFrame:Hide()
            if dragOverlay then dragOverlay:Hide() end
            return
        end

        local iconSize = math.max(1, tonumber(db.customMicroMenuIconSize) or 30)
        local textSize = math.max(1, tonumber(db.customMicroMenuFontSize) or 22)
        local spacing = math.max(0, tonumber(db.customMicroMenuButtonSpacing) or 0)
        local outlineStyle = db.isCustomMicroMenuTimeAdj and tostring(db.customMicroMenuTimeOutline or "") or ""

        RefreshClockTintCache()
        HideAllConstructedButtons()

        local rowButtons = BuildClockCenteredOrder(BuildVisibleButtons(visibleDefs, iconSize, textSize, outlineStyle))
        local rowWidth, rowHeight = MeasureButtonRow(rowButtons, spacing)

        LayoutButtonRow(rowButtons, spacing)
        qfxMicroMenuFrame:SetSize(rowWidth, rowHeight)
        qfxMicroMenuFrame:Show()

        UpdateUnlockOverlay()
        UpdateAllBadges(true)
        if RefreshPulseTickerState then RefreshPulseTickerState() end
        RefreshMenuFPSState()
        if ns.SyncLycheeFloating then ns.SyncLycheeFloating() end
    end

    local function PlaceQFXMicroMenu()
        if not qfxMicroMenuFrame then return end
        local db = QFXSystemBarDB
        local x = RoundPixel(db and db.customMicroMenuPositionX, 0)
        local y = RoundPixel(db and db.customMicroMenuPositionY, 0)
        if db then
            db.customMicroMenuPositionX = x
            db.customMicroMenuPositionY = y
        end
        if InCombatLockdown() then
            -- The DB position changed but a secure frame cannot be re-anchored in
            -- combat: flag the deferred refresh so PLAYER_REGEN_ENABLED re-places
            -- it instead of leaving the bar visually stale.
            pendingMicroMenuRefresh = true
            combatDeferredMicroMenu = true
            return
        end
        qfxMicroMenuFrame:ClearAllPoints()
        qfxMicroMenuFrame:SetPoint("TOP", UIParent, "TOP", x, y)
        UpdateUnlockOverlay()
    end

    local function CreateQFXMicroMenuHost()
        local db = QFXSystemBarDB
        if not (db and db.isCustomMicroMenu) then
            return
        end
        if IsCombatLocked() then
            pendingMicroMenuRefresh = true
            combatDeferredMicroMenu = true
            return
        end

        if not qfxMicroMenuFrame then
            qfxMicroMenuFrame = CreateFrame("Frame", "QFXSystemBarFrame", UIParent, "SecureFrameTemplate")
            qfxMicroMenuFrame:SetFrameStrata("MEDIUM")
            qfxMicroMenuFrame:SetSize(1, 1)
            qfxMicroMenuFrame:SetMovable(true)
            qfxMicroMenuFrame:SetClampedToScreen(true)
            local function RefreshVisibleTickers()
                if RefreshPulseTickerState then RefreshPulseTickerState() end
                RefreshMenuFPSState()
            end
            qfxMicroMenuFrame:SetScript("OnShow", RefreshVisibleTickers)
            qfxMicroMenuFrame:SetScript("OnHide", RefreshVisibleTickers)
            if qfxMicroMenuFrame.SetClampRectInsets then
                qfxMicroMenuFrame:SetClampRectInsets(0, 0, 0, 0)
            end
        end

        PlaceQFXMicroMenu()
        RebuildQFXMicroMenu()
        if ns.TopCenterWidget and ns.TopCenterWidget.OnMenuFrameReady then
            ns.TopCenterWidget:OnMenuFrameReady()
        end
    end

    local function ApplyMicroMenuRefresh()
        if IsCombatLocked() then
            pendingMicroMenuRefresh = true
            combatDeferredMicroMenu = true
            return
        end

        pendingMicroMenuRefresh = false
        combatDeferredMicroMenu = false

        local db = QFXSystemBarDB
        if not (db and db.isCustomMicroMenu) then
            StopQFXClockTicker()
            StopMenuFPSTicker(true)
            ReleaseAllMicroMenuIconTextures()
            if qfxMicroMenuFrame then qfxMicroMenuFrame:Hide() end
            if dragOverlay then dragOverlay:Hide() end
            return
        end

        if not qfxMicroMenuFrame then
            CreateQFXMicroMenuHost()
        else
            PlaceQFXMicroMenu()
            RebuildQFXMicroMenu()
        end

        if type(ns.RequestApplyAllStates) == "function" then
            ns.RequestApplyAllStates()
        end
    end

    local function RequestMicroMenuRefresh()
        if pendingMicroMenuRefresh then return end
        pendingMicroMenuRefresh = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0, ApplyMicroMenuRefresh)
        else
            ApplyMicroMenuRefresh()
        end
    end

    local function FlushMicroMenuRefresh()
        if pendingMicroMenuRefresh or combatDeferredMicroMenu then
            ApplyMicroMenuRefresh()
        end
    end

    -- Expose the queued refresh helpers to the fade/state block below.
    -- They are local to this micro-menu block, so later startup handlers must
    -- call them through ns instead of passing an out-of-scope local to C_Timer.After.
    ns.RequestMicroMenuRefresh = RequestMicroMenuRefresh
    ns.FlushMicroMenuRefresh = FlushMicroMenuRefresh

    -- -------------------------------------------------------------------
    -- Public API
    -- -------------------------------------------------------------------
    function ns.RefreshMicroMenuLocalization()
        HideQFXTooltip()
    end

    ns["OnMicroMenuToggle"] = function(value)
        RequestMicroMenuRefresh()
        if ns.UpdateMicroMenuEventRegistration then ns.UpdateMicroMenuEventRegistration() end
    end

    ns["OnMicroMenuChanged"] = function()
        RequestMicroMenuRefresh()
        if ns.UpdateMicroMenuEventRegistration then ns.UpdateMicroMenuEventRegistration() end
        if ShouldLoadMeetingStoneBridge() and ns.SyncMeetingStoneFloatingPanel then ns.SyncMeetingStoneFloatingPanel() end
    end

    function ns.OnHearthstoneSettingsChanged()
        RequestMicroMenuRefresh()
    end

    function ns.RefreshHearthstoneButtonMacros()
        if IsCombatLocked() then
            pendingMicroMenuRefresh = true
            combatDeferredMicroMenu = true
            return
        end
        local btn = qfxButtonPool and qfxButtonPool.Hearthstone
        if btn then ConfigureHearthstoneButton(btn) end
    end

    ns["OnMicroMenuPositionChanged"] = function()
        if IsCombatLocked() then
            pendingMicroMenuRefresh = true
            combatDeferredMicroMenu = true
            return
        end
        PlaceQFXMicroMenu()
    end

    function ns.SetMicroMenuUnlocked(value)
        QFXSystemBarDB = QFXSystemBarDB or {}
        QFXSystemBarDB.customMicroMenuUnlocked = value and true or false
        if not qfxMicroMenuFrame and QFXSystemBarDB.isCustomMicroMenu then CreateQFXMicroMenuHost() end
        UpdateUnlockOverlay()
    end

    function ns.NudgeMicroMenu(dx, dy)
        QFXSystemBarDB = QFXSystemBarDB or {}
        if InCombatLockdown() then
            print("|cFF33FF99QFX|r - |cFFEE8800" .. T("Cannot move position in combat.") .. "|r")
            return
        end
        QFXSystemBarDB.customMicroMenuPositionX = RoundPixel((QFXSystemBarDB.customMicroMenuPositionX or 0) + (dx or 0), 0)
        QFXSystemBarDB.customMicroMenuPositionY = RoundPixel((QFXSystemBarDB.customMicroMenuPositionY or 0) + (dy or 0), 0)
        if not qfxMicroMenuFrame and QFXSystemBarDB.isCustomMicroMenu then CreateQFXMicroMenuHost() end
        PlaceQFXMicroMenu()
    end

    function ns.ResetMicroMenuPosition()
        QFXSystemBarDB = QFXSystemBarDB or {}
        QFXSystemBarDB.customMicroMenuPositionX = 0
        QFXSystemBarDB.customMicroMenuPositionY = 0
        QFXSystemBarDB.customMicroMenuUnlocked = false
        if not qfxMicroMenuFrame and QFXSystemBarDB.isCustomMicroMenu then CreateQFXMicroMenuHost() end
        PlaceQFXMicroMenu()
        UpdateUnlockOverlay()
    end

    -- -------------------------------------------------------------------
    -- Event initialization
    -- -------------------------------------------------------------------
    local qfxLoginWatcher = CreateFrame("Frame")
    local microMenuRegisteredEvents = {}

    local function InvalidateHearthstoneCollection()
        if not ns.RefreshRandomHearthstoneCache then return end
        -- Bag loot and toy updates arrive in bursts. Mark the owned-item cache
        -- stale instead of scanning every hearthstone candidate on each event;
        -- the next random click refreshes it before building its secure macro.
        ns._randomHearthstoneCacheDirty = true
    end

    local function SetMicroMenuEvent(event, active)
        active = active and true or false
        if active and not microMenuRegisteredEvents[event] then
            qfxLoginWatcher:RegisterEvent(event)
            microMenuRegisteredEvents[event] = true
        elseif (not active) and microMenuRegisteredEvents[event] then
            qfxLoginWatcher:UnregisterEvent(event)
            microMenuRegisteredEvents[event] = nil
        end
    end

    local function IsMenuButtonEnabled(var)
        return QFXSystemBarDB and QFXSystemBarDB[var] == true
    end

    local function UpdateMicroMenuEventRegistration()
        local active = IsMicroMenuEnabledNow()
        local wantsRandomHearthstone = false
        if active and IsMenuButtonEnabled("isCustomMicroMenuHearthstone") then
            for _, side in ipairs(HEARTHSTONE_SIDE_SETTINGS) do
                local value = QFXSystemBarDB[side.dbKey]
                if value == nil then value = side.defaultValue end
                if value == (ns.HEARTHSTONE_RANDOM_VALUE or "random") then
                    wantsRandomHearthstone = true
                    break
                end
            end
        end
        local wantsBags = active and IsBadgeEnabled("bags") and IsMenuButtonEnabled("isCustomMicroMenuBags")
        local wantsDurability = active and IsBadgeEnabled("durability") and IsMenuButtonEnabled("isCustomMicroMenuCharacter")
        local wantsFriends = active and IsBadgeEnabled("friends") and IsMenuButtonEnabled("isCustomMicroMenuSocial")
        local wantsGuild = active and IsBadgeEnabled("guild") and IsMenuButtonEnabled("isCustomMicroMenuGuild")
        SetMicroMenuEvent("BAG_UPDATE_DELAYED", wantsBags or wantsRandomHearthstone)
        SetMicroMenuEvent("TOYS_UPDATED", wantsRandomHearthstone)
        SetMicroMenuEvent("UPDATE_INVENTORY_DURABILITY", wantsDurability)
        SetMicroMenuEvent("PLAYER_EQUIPMENT_CHANGED", wantsDurability)
        SetMicroMenuEvent("MERCHANT_CLOSED", wantsDurability)
        SetMicroMenuEvent("FRIENDLIST_UPDATE", wantsFriends)
        SetMicroMenuEvent("BN_FRIEND_ACCOUNT_ONLINE", wantsFriends)
        SetMicroMenuEvent("BN_FRIEND_ACCOUNT_OFFLINE", wantsFriends)
        SetMicroMenuEvent("BN_FRIEND_INFO_CHANGED", wantsFriends)
        SetMicroMenuEvent("GUILD_ROSTER_UPDATE", wantsGuild)
        SetMicroMenuEvent("PLAYER_GUILD_UPDATE", wantsGuild)
        SetMicroMenuEvent("CVAR_UPDATE", active and IsBadgeEnabled("volume") and IsMenuButtonEnabled("isCustomMicroMenuVolume"))
    end
    ns.UpdateMicroMenuEventRegistration = UpdateMicroMenuEventRegistration

    qfxLoginWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    qfxLoginWatcher:RegisterEvent("ADDON_LOADED")
    qfxLoginWatcher:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUI)
        if event == "ADDON_LOADED" then
            -- A load-on-demand addon changes the hover list's loaded flags.
            -- Invalidate the 30s snapshot so the next tooltip refresh shows it.
            qfxMenuLastMemoryScan = nil
            local loadedAddon = isInitialLogin
            if (loadedAddon == "MeetingStone" or loadedAddon == "MeetingStoneEX" or loadedAddon == "GroupFinder" or loadedAddon == "PremadeGroupBoard" or loadedAddon == "LycheeGroup" or loadedAddon == "LycheeGroup_UI") and ShouldLoadMeetingStoneBridge() and ns.QueueMeetingStoneFloatingSync then
                ns.QueueMeetingStoneFloatingSync()
            end
            return
        end

        if event == "PLAYER_ENTERING_WORLD" then
            UpdateMicroMenuEventRegistration()

            -- Keep InfoBar gold totals across /reload, but start a fresh
            -- session after a real character login.
            if isInitialLogin or isReloadingUI then
                QFXSystemBarDB = QFXSystemBarDB or {}
                local currentMoney = (type(GetMoney) == "function" and tonumber(GetMoney())) or 0
                local session = QFXSystemBarDB.infoBarMoneySession
                if type(session) ~= "table" then
                    session = {}
                    QFXSystemBarDB.infoBarMoneySession = session
                end
                if isInitialLogin then
                    session.earned = 0
                    session.spent = 0
                    session.startMoney = currentMoney
                else
                    session.earned = tonumber(session.earned) or 0
                    session.spent = tonumber(session.spent) or 0
                    session.startMoney = tonumber(session.startMoney) or currentMoney
                end
                session.initialized = true
                session.lastMoney = currentMoney
                if ns.InfoBarMoneySession ~= session then ns.InfoBarMoneySession = session end
            end

            if ShouldLoadMeetingStoneBridge() then QueueMeetingStoneBridgeStartupLoad() end
        end

        if not IsMicroMenuEnabledNow() then
            return
        end

        if event == "BAG_UPDATE_DELAYED" then
            if IsBadgeEnabled("bags") and IsMenuButtonEnabled("isCustomMicroMenuBags") then
                RequestBadgeUpdate("bags", 0.1)
            end
            if microMenuRegisteredEvents.TOYS_UPDATED then InvalidateHearthstoneCollection() end
            -- Bag updates do not change any live settings widgets. Refreshing
            -- the open configuration page here rebuilt every cached page on
            -- each loot/sort event; explicit option changes already refresh it.
            return
        elseif event == "TOYS_UPDATED" then
            InvalidateHearthstoneCollection()
            return
        elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "MERCHANT_CLOSED" then
            -- Text-only refresh. Do not rebuild the micro menu or refresh icon textures.
            RequestBadgeUpdate("durability", 0.2)
            return
        elseif event == "FRIENDLIST_UPDATE" or event == "BN_FRIEND_ACCOUNT_ONLINE" or event == "BN_FRIEND_ACCOUNT_OFFLINE" or event == "BN_FRIEND_INFO_CHANGED" then
            RequestBadgeUpdate("friends", 0.5)
            return
        elseif event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
            RequestBadgeUpdate("guild", 0.5)
            return
        elseif event == "CVAR_UPDATE" then
            local cvarName = isInitialLogin
            if cvarName == "Sound_MasterVolume" or cvarName == "Sound_EnableAllSound" then
                RequestBadgeUpdate("volume", 0)
            end
            return
        end

        if isInitialLogin or isReloadingUI then
            if C_FriendList and C_FriendList.ShowFriends then pcall(C_FriendList.ShowFriends) end
            if IsInGuild and IsInGuild() and C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
            UpdateMicroMenuEventRegistration()
            C_Timer.After(1, function()
                if microMenuRegisteredEvents.TOYS_UPDATED and ns.RefreshRandomHearthstoneCache then ns.RefreshRandomHearthstoneCache() end
                RequestMicroMenuRefresh()
            end)
            C_Timer.After(1.2, function() RequestBadgeUpdate("all", 0) end)
            C_Timer.After(1.4, function() if ShouldLoadMeetingStoneBridge() and ns.QueueMeetingStoneFloatingSync then ns.QueueMeetingStoneFloatingSync() end end)
        end
    end)

    UpdateMicroMenuEventRegistration()

    ns.QFXMicroMenuDefinitions = qfxMenuDefinitions
    ns["MicroMenuButtonDefs"] = qfxMenuDefinitions
end

-- ========================================================================
-- Frame fade system
-- ========================================================================
do
    local MODE_SHOW = 0
    local MODE_HIDE = 1
    local QFX_VIS_MOUSEOVER = 2
    local QFX_VIS_MOUSEOVER_KEEP_COMBAT = 3
    local QFX_VIS_MOUSEOVER_ICONS_ONLY = 4

    -- DB keys for the three visibility controllers. Declared up here because
    -- the fade hooks below need to recognize the QFX menu key.
    local NATIVE_MICRO_KEY = "nativeMicroMenu"
    local BAG_BAR_KEY = "bagBar"
    local QFX_MENU_KEY = "customMicroMenu"

    local RefreshPulseTickerState = ns.RefreshPulseTickerState
    local RefreshMenuFPSState = ns.RefreshMenuFPSBadge

    -- -------------------------------------------------------------------
    -- Core: lightweight alpha tween driver
    -- -------------------------------------------------------------------
    local fadeJobs = {}
    local fadeDriver = CreateFrame("Frame")
    local fadeDriverActive = false

    local function HasFadeJobs()
        return next(fadeJobs) ~= nil
    end

    local function StopAnim(key)
        fadeJobs[key] = nil
        if not HasFadeJobs() then
            fadeDriver:SetScript("OnUpdate", nil)
            fadeDriverActive = false
        end
    end

    local function DriveFadeJobs()
        local now = (GetTime and GetTime()) or 0
        for key, job in pairs(fadeJobs) do
            local progress = math.min((now - job.startedAt) / job.duration, 1)
            job.owner:SetAlpha(job.fromAlpha + ((job.toAlpha - job.fromAlpha) * progress))
            if progress >= 1 then
                fadeJobs[key] = nil
                if job.onComplete then job.onComplete() end
            end
        end
        if not HasFadeJobs() then
            fadeDriver:SetScript("OnUpdate", nil)
            fadeDriverActive = false
        end
    end

    local function StartFadeDriver()
        if fadeDriverActive then return end
        fadeDriverActive = true
        fadeDriver:SetScript("OnUpdate", DriveFadeJobs)
    end

    local function RunAlphaTransition(key, frame, targetAlpha, duration, onComplete)
        if frame == nil then return end
        local startAlpha = frame:GetAlpha()
        -- Another addon may have written a secret alpha onto a Blizzard frame
        -- (MicroMenu in 12.x). Arithmetic on that value raises, so snap to the
        -- requested target instead of reading it.
        if type(issecretvalue) == "function" and issecretvalue(startAlpha) then
            startAlpha = targetAlpha
        end
        if math.abs(startAlpha - targetAlpha) < 0.001 then
            StopAnim(key)
            frame:SetAlpha(targetAlpha)
            if onComplete then onComplete() end
            return
        end

        duration = tonumber(duration) or 0
        if duration <= 0 then
            StopAnim(key)
            frame:SetAlpha(targetAlpha)
            if onComplete then onComplete() end
            return
        end

        fadeJobs[key] = {
            owner = frame,
            fromAlpha = startAlpha,
            toAlpha = targetAlpha,
            startedAt = (GetTime and GetTime()) or 0,
            duration = duration,
            onComplete = onComplete,
        }
        StartFadeDriver()
    end

    local function GetFadeIn() return QFXSystemBarDB.uiFadeInDuration or 0.2 end
    local function GetFadeOut() return QFXSystemBarDB.uiFadeOutDuration or 0.2 end
    local function InCombat() return UnitAffectingCombat("player") end

    local mouseoverVisibilityEnabled = true
    local isHideLocked = {}
    local fadeHookRecords = {}

    local function IsOrdinaryFadeMode(mode)
        return mode == QFX_VIS_MOUSEOVER or mode == QFX_VIS_MOUSEOVER_KEEP_COMBAT
    end

    -- Matches the condition UpdateUnlockOverlay uses to show the drag layer.
    local function IsMenuDragUnlocked()
        local db = QFXSystemBarDB
        return db ~= nil and db.customMicroMenuUnlocked == true and db.isCustomMicroMenu == true
    end

    local function AnyPartHovered(frame, buttons)
        if frame and frame:IsMouseOver() then return true end
        for _, button in ipairs(buttons or {}) do
            if button and button:IsMouseOver() then return true end
        end
        return false
    end

    local function GetFadeRecord(key, frame)
        fadeHookRecords[key] = fadeHookRecords[key] or setmetatable({}, { __mode = "k" })
        local record = fadeHookRecords[key][frame]
        if record then return record end
        record = { buttons = {}, buttonHooks = setmetatable({}, { __mode = "k" }) }
        fadeHookRecords[key][frame] = record
        return record
    end

    local function AttachMouseoverReveal(key, frame, buttons, forceShowCheck)
        if frame == nil then return end
        local record = GetFadeRecord(key, frame)
        record.buttons = buttons or {}
        record.forceShowCheck = forceShowCheck

        if not record.frameHooked then
            record.frameHooked = true

            record.fadeIn = function()
                if not QFXSystemBarDB then return end
                if not IsOrdinaryFadeMode(QFXSystemBarDB[key]) or not mouseoverVisibilityEnabled then return end
                -- the menu becomes visible again: restart the clock/blink tickers
                -- and the MainMenu FPS readout ticker. This has to run after the
                -- fade-in lands on alpha 1: checking while the tween is still at
                -- alpha 0 would stop both tickers again.
                RunAlphaTransition(key, frame, 1, GetFadeIn(), function()
                    if key ~= QFX_MENU_KEY then return end
                    if RefreshPulseTickerState then RefreshPulseTickerState() end
                    if RefreshMenuFPSState then RefreshMenuFPSState() end
                end)
            end

            record.fadeOut = function()
                if not QFXSystemBarDB then return end
                if not IsOrdinaryFadeMode(QFXSystemBarDB[key]) or not mouseoverVisibilityEnabled then return end
                C_Timer.After(.05, function()
                    if AnyPartHovered(frame, record.buttons) then return end
                    if QFXSystemBarDB[key] == QFX_VIS_MOUSEOVER_KEEP_COMBAT and InCombat() then return end
                    if record.forceShowCheck and record.forceShowCheck() then return end
                    RunAlphaTransition(key, frame, 0, GetFadeOut(), function()
                        if key ~= QFX_MENU_KEY then return end
                        if RefreshPulseTickerState then RefreshPulseTickerState() end
                        if RefreshMenuFPSState then RefreshMenuFPSState() end
                    end)
                end)
            end

            frame:HookScript("OnEnter", record.fadeIn)
            frame:HookScript("OnLeave", record.fadeOut)
        end

        for _, button in ipairs(record.buttons) do
            if button and not record.buttonHooks[button] then
                record.buttonHooks[button] = true
                button:HookScript("OnEnter", record.fadeIn)
                button:HookScript("OnLeave", record.fadeOut)
            end
        end
    end

    local function ApplyMouseoverPolicy(key, frame, buttons, mode, forceShowCheck)
        local targets = buttons or {}
        AttachMouseoverReveal(key, frame, targets, forceShowCheck)

        if mode == QFX_VIS_MOUSEOVER_KEEP_COMBAT and InCombat() then
            StopAnim(key)
            frame:SetAlpha(1.0)
            return
        end

        if not mouseoverVisibilityEnabled then
            RunAlphaTransition(key, frame, 1, GetFadeIn())
            return
        end

        local targetAlpha = AnyPartHovered(frame, targets) and 1 or 0
        RunAlphaTransition(key, frame, targetAlpha, targetAlpha == 1 and GetFadeIn() or GetFadeOut())
    end

    local exceptTimeRecords = {}

    local function FadeExceptTimeButtons(data, targetAlpha)
        local duration = (targetAlpha == 1) and GetFadeIn() or GetFadeOut()
        for _, button in ipairs(data.fadeButtons or {}) do
            if button then
                local name = button.GetName and button:GetName() or tostring(button)
                RunAlphaTransition(data.key .. "_btn_" .. name, button, targetAlpha, duration)
            end
        end
    end

    local function ApplyIconMouseoverWithPinnedClock(key, frame, nonTimeBtns, timePins)
        if frame == nil then return end

        local record = exceptTimeRecords[key]
        if not record then
            record = {
                key = key,
                fadeButtons = {},
                hoverTargets = {},
                buttonHooks = setmetatable({}, { __mode = "k" }),
                leaveSerial = 0,
            }
            exceptTimeRecords[key] = record
        end
        record.frame = frame
        record.fadeButtons = nonTimeBtns or {}
        record.hoverTargets = {}

        local seen = {}
        local function AddHoverTarget(button)
            if button and not seen[button] then
                seen[button] = true
                record.hoverTargets[#record.hoverTargets + 1] = button
            end
        end

        for _, button in ipairs(record.fadeButtons) do
            AddHoverTarget(button)
        end

        for _, pin in ipairs(timePins or {}) do
            if pin:GetParent() ~= frame then
                pin:SetParent(frame)
            end
            pin:SetAlpha(1)
            AddHoverTarget(pin)
        end

        if not record.frameHooked then
            record.frameHooked = true

            record.fadeIn = function()
                record.leaveSerial = (record.leaveSerial or 0) + 1

                if not QFXSystemBarDB then return end
                if QFXSystemBarDB[key] ~= QFX_VIS_MOUSEOVER_ICONS_ONLY then return end
                if not mouseoverVisibilityEnabled then return end

                FadeExceptTimeButtons(record, 1)
            end

            record.fadeOut = function()
                if not QFXSystemBarDB then return end
                if QFXSystemBarDB[key] ~= QFX_VIS_MOUSEOVER_ICONS_ONLY then return end
                if not mouseoverVisibilityEnabled then return end

                record.leaveSerial = (record.leaveSerial or 0) + 1
                local leaveSerial = record.leaveSerial

                C_Timer.After(.05, function()
                    if leaveSerial ~= record.leaveSerial then return end
                    if not QFXSystemBarDB then return end
                    if QFXSystemBarDB[key] ~= QFX_VIS_MOUSEOVER_ICONS_ONLY then return end
                    if not mouseoverVisibilityEnabled then return end
                    if AnyPartHovered(frame, record.hoverTargets) then return end

                    FadeExceptTimeButtons(record, 0)
                end)
            end

            frame:HookScript("OnEnter", record.fadeIn)
            frame:HookScript("OnLeave", record.fadeOut)
        end

        for _, button in ipairs(record.hoverTargets) do
            if button and not record.buttonHooks[button] then
                record.buttonHooks[button] = true
                button:HookScript("OnEnter", record.fadeIn)
                button:HookScript("OnLeave", record.fadeOut)
            end
        end

        if not mouseoverVisibilityEnabled then
            FadeExceptTimeButtons(record, 1)
        else
            FadeExceptTimeButtons(record, AnyPartHovered(frame, record.hoverTargets) and 1 or 0)
        end
    end

    -- -------------------------------------------------------------------
    -- Visibility controllers: native micro menu, bag bar, and QFX menu
    -- -------------------------------------------------------------------
    local NATIVE_MICRO_BUTTON_NAMES = {
        "CharacterMicroButton",
        "ProfessionMicroButton",
        "PlayerSpellsMicroButton",
        "AchievementMicroButton",
        "QuestLogMicroButton",
        "HousingMicroButton",
        "GuildMicroButton",
        "LFDMicroButton",
        "CollectionsMicroButton",
        "EJMicroButton",
        "StoreMicroButton",
        "MainMenuMicroButton",
    }
    if ns.Compat and ns.Compat.IsForever then
        NATIVE_MICRO_BUTTON_NAMES[#NATIVE_MICRO_BUTTON_NAMES + 1] = "SpellbookMicroButton"
        NATIVE_MICRO_BUTTON_NAMES[#NATIVE_MICRO_BUTTON_NAMES + 1] = "TalentMicroButton"
        NATIVE_MICRO_BUTTON_NAMES[#NATIVE_MICRO_BUTTON_NAMES + 1] = "LegacyMicroButton"
    end

    local BAG_BUTTON_NAMES = {
        "MainMenuBarBackpackButton",
        "BagBarExpandToggle",
        "CharacterReagentBag0Slot",
        "CharacterBag0Slot",
        "CharacterBag1Slot",
        "CharacterBag2Slot",
        "CharacterBag3Slot",
    }

    local function CollectNamedFrames(names)
        local frames = {}
        for index = 1, #names do
            local frame = _G[names[index]]
            if frame then frames[#frames + 1] = frame end
        end
        return frames
    end

    local function CollectNativeMicroButtons()
        return CollectNamedFrames(NATIVE_MICRO_BUTTON_NAMES)
    end

    local function CollectBagSlotButtons()
        return CollectNamedFrames(BAG_BUTTON_NAMES)
    end

    -- Keep Blizzard's scripts intact, including their layout/event setup.
    -- Side state must not add tainted fields to the native frames. Only the
    -- ordinary Edit Mode containers are hidden; never hide or re-hook the
    -- secure buttons or the protected MicroMenu itself, or the taint leaks
    -- into Blizzard's shared ActionBarController and a later UpdateShownButtons
    -- -> SetShown() call is reported as ADDON_ACTION_BLOCKED for an arbitrary
    -- bar button (for example MultiBar5Button1 in 12.x).
    local nativeHideRecords = setmetatable({}, { __mode = "k" })

    local function QueueNativeFrameHide(frame, record)
        if not record.hidden or record.queued then return end
        record.queued = true
        C_Timer.After(0, function()
            record.queued = nil
            if not record.hidden then return end
            if InCombatLockdown and InCombatLockdown() then
                -- The combat watcher reapplies the hide policy after combat.
                return
            end
            -- Do not synchronously change visibility inside Blizzard's OnShow,
            -- and never issue a redundant Hide(): repeating a protected Hide
            -- on an already hidden frame is its own taint source.
            if frame:IsShown() then frame:Hide() end
        end)
    end

    local function SetFramesShown(frames, shown)
        for _, frame in ipairs(frames or {}) do
            if frame then
                local record = nativeHideRecords[frame]
                if shown then
                    if record and record.hidden then
                        local restoreShown = record.restoreShown
                        record.hidden = nil
                        record.restoreShown = nil
                        -- Never issue a redundant protected Show().
                        if restoreShown and not frame:IsShown() then frame:Show() end
                    end
                else
                    if not record then
                        record = {}
                        nativeHideRecords[frame] = record
                        frame:HookScript("OnShow", function()
                            if not record.hidden then return end
                            -- Keep the pre-hide state recorded by the first
                            -- suppression; a Blizzard re-Show while suppressed
                            -- must not turn an originally hidden container into
                            -- a force-Show when the player restores the menu.
                            QueueNativeFrameHide(frame, record)
                        end)
                    end
                    if not record.hidden then record.restoreShown = frame:IsShown() end
                    record.hidden = true
                    -- A redundant Hide() on an already hidden protected frame
                    -- still trips ADDON_ACTION_BLOCKED on later Blizzard
                    -- updates, so only issue it on a real shown -> hidden edge.
                    if frame:IsShown() then frame:Hide() end
                end
            end
        end
    end

    local microAlertHooksInstalled = false

    local function ShouldHideNativeMicroAlerts()
        return QFXSystemBarDB and QFXSystemBarDB[NATIVE_MICRO_KEY] == MODE_HIDE
    end

    local function HideNativeMicroAlert(button)
        if not button or not ShouldHideNativeMicroAlerts() then return end

        if MainMenuMicroButton_HideAlert then pcall(MainMenuMicroButton_HideAlert, button) end
        if MicroButtonPulseStop then pcall(MicroButtonPulseStop, button) end

        -- Leave the button's Alert region alone. MainMenuMicroButton_HideAlert
        -- already owns it, and direct writes to a secure button's child region
        -- are the kind of addon-side mutation this addon avoids. The container
        -- is hidden anyway, so the alert cannot be seen.
        if HelpTip and HelpTip.HideAll then pcall(HelpTip.HideAll, HelpTip, button) end
    end

    local function HideAllNativeMicroAlerts()
        if not ShouldHideNativeMicroAlerts() then return end
        for _, button in ipairs(CollectNativeMicroButtons()) do
            HideNativeMicroAlert(button)
        end
    end

    local function InstallNativeMicroAlertHooks()
        if microAlertHooksInstalled then return end
        microAlertHooksInstalled = true

        if MainMenuMicroButton_ShowAlert then
            hooksecurefunc("MainMenuMicroButton_ShowAlert", function(button)
                HideNativeMicroAlert(button)
            end)
        end
        if MicroButtonPulse then
            hooksecurefunc("MicroButtonPulse", function(button)
                HideNativeMicroAlert(button)
            end)
        end
    end

    local function QueueNativeAlertCleanup()
        if not ShouldHideNativeMicroAlerts() then return end
        InstallNativeMicroAlertHooks()
        HideAllNativeMicroAlerts()
        C_Timer.After(0.1, HideAllNativeMicroAlerts)
        C_Timer.After(1.0, HideAllNativeMicroAlerts)
    end

    local nativeFadeHooksReady = false

    local function NativeMicroIsHovered()
        if MicroMenu and MicroMenu:IsMouseOver() then return true end
        if MicroMenuContainer and MicroMenuContainer:IsMouseOver() then return true end
        for _, button in ipairs(CollectNativeMicroButtons()) do
            if button:IsMouseOver() then return true end
        end
        return false
    end

    local function NativeMicroCanFade()
        return QFXSystemBarDB and QFXSystemBarDB[NATIVE_MICRO_KEY] == QFX_VIS_MOUSEOVER and mouseoverVisibilityEnabled
    end

    local function FadeNativeMicroTo(alpha)
        -- Fade the ordinary Edit Mode container. MicroMenu itself is the
        -- protected action-bar frame and is never given an addon-written alpha.
        local root = MicroMenuContainer or MicroMenu
        if not root then return end
        RunAlphaTransition(NATIVE_MICRO_KEY, root, alpha, alpha == 1 and GetFadeIn() or GetFadeOut())
    end

    local function ArmNativeMicroFadeHooks()
        if nativeFadeHooksReady then return end
        nativeFadeHooksReady = true

        local function FadeIn()
            if NativeMicroCanFade() then FadeNativeMicroTo(1) end
        end

        local function FadeOutSoon()
            if not NativeMicroCanFade() then return end
            C_Timer.After(.05, function()
                if NativeMicroCanFade() and not NativeMicroIsHovered() then
                    FadeNativeMicroTo(0)
                end
            end)
        end

        local hookTargets = CollectNativeMicroButtons()
        hookTargets[#hookTargets + 1] = MicroMenu
        hookTargets[#hookTargets + 1] = MicroMenuContainer
        for _, target in ipairs(hookTargets) do
            if target and target.HookScript then
                target:HookScript("OnEnter", FadeIn)
                target:HookScript("OnLeave", FadeOutSoon)
            end
        end
    end

    -- WoW Forever frames the micro menu with BackgroundArt/BorderArt (the
    -- retail look has neither). Those regions are anchored outside the
    -- Edit Mode container, so hiding the container leaves the ornate strip
    -- behind the QFX clock. Fade them explicitly; alpha only, never Hide().
    local nativeMicroArtShown = true
    local function SetNativeMicroArtShown(shown)
        if nativeMicroArtShown == shown then return end
        nativeMicroArtShown = shown
        local menu = MicroMenu
        if not menu then return end
        local alpha = shown and 1 or 0
        if menu.BackgroundArt and menu.BackgroundArt.SetAlpha then menu.BackgroundArt:SetAlpha(alpha) end
        if menu.BorderArt and menu.BorderArt.SetAlpha then menu.BorderArt:SetAlpha(alpha) end
    end

    local function RestoreNativeMicroMenu(root)
        if not isHideLocked[NATIVE_MICRO_KEY] then return end
        isHideLocked[NATIVE_MICRO_KEY] = nil
        -- The container owns visibility; its secure children are left untouched.
        if root then SetFramesShown({ root }, true) end
        SetNativeMicroArtShown(true)
    end

    local function HideNativeMicroMenu(root)
        isHideLocked[NATIVE_MICRO_KEY] = true
        StopAnim(NATIVE_MICRO_KEY)
        -- Hide the ordinary Edit Mode container only. MicroMenu itself is part
        -- of Blizzard's protected action-bar system: hiding it (or its secure
        -- buttons) taints the shared ActionBarController, and the next
        -- UpdateShownButtons pass then blocks SetShown on ordinary bar buttons.
        -- Do not write MicroMenu's own alpha here; only the separate
        -- BackgroundArt/BorderArt regions are faded.
        if root then SetFramesShown({ root }, false) end
        SetNativeMicroArtShown(false)
        QueueNativeAlertCleanup()
    end

    local function ApplyNativeMicroMenu(mode)
        -- Suppress the Micro Menu through MicroMenuContainer.
        -- Fall back to MicroMenu only on clients without the container.
        local root = MicroMenuContainer or MicroMenu
        if not root then return end

        if mode ~= MODE_HIDE then RestoreNativeMicroMenu(root) end

        if mode == MODE_SHOW then
            StopAnim(NATIVE_MICRO_KEY)
            root:SetAlpha(1)
        elseif mode == MODE_HIDE then
            HideNativeMicroMenu(root)
        else
            ArmNativeMicroFadeHooks()
            if mouseoverVisibilityEnabled then
                FadeNativeMicroTo(NativeMicroIsHovered() and 1 or 0)
            else
                FadeNativeMicroTo(1)
            end
        end
    end

    local function RestoreBagBar(root)
        if not isHideLocked[BAG_BAR_KEY] then return end
        isHideLocked[BAG_BAR_KEY] = nil
        -- Leave the native bag buttons alone; the ordinary BagsBar container
        -- controls their visibility without tainting secure item buttons.
        if root then SetFramesShown({ root }, true) end
    end

    local function HideBagBar(root)
        isHideLocked[BAG_BAR_KEY] = true
        StopAnim(BAG_BAR_KEY)
        -- Hiding MainMenuBarBackpackButton or a CharacterBagNSlot directly is
        -- a known taint source for the action bars (same failure mode as
        -- Bagnon). The container is enough to remove them from view.
        if root then SetFramesShown({ root }, false) end
    end

    local function ApplyBagContainerPolicy(mode)
        local root = BagsBar
        if not root then return end

        if mode ~= MODE_HIDE then RestoreBagBar(root) end

        if mode == MODE_SHOW then
            StopAnim(BAG_BAR_KEY)
            root:SetAlpha(1)
        elseif mode == MODE_HIDE then
            HideBagBar(root)
        else
            ApplyMouseoverPolicy(BAG_BAR_KEY, root, CollectBagSlotButtons(), mode)
        end
    end

    local function CollectQFXMenuButtons(includeClock)
        local result = {}
        local db = QFXSystemBarDB
        if not db then return result end

        for _, def in ipairs(ns.QFXMicroMenuDefinitions or ns["MicroMenuButtonDefs"] or {}) do
            if db[def.var] and (not ns.IsMicroMenuButtonAvailable or ns.IsMicroMenuButtonAvailable(def.id)) and ((includeClock and def.isText) or ((not includeClock) and not def.isText)) then
                local btn = _G[("QFXSystemBarButton_%s"):format(def.id)]
                if btn then result[#result + 1] = btn end
            end
        end
        return result
    end

    local function StopQFXIconFadeJobs(iconButtons)
        for _, button in ipairs(iconButtons or {}) do
            if button then
                local name = button.GetName and button:GetName() or tostring(button)
                StopAnim(QFX_MENU_KEY .. "_btn_" .. name)
            end
        end
    end

    local function SetQFXMenuShown(frame, iconButtons, alpha)
        StopAnim(QFX_MENU_KEY)
        StopQFXIconFadeJobs(iconButtons)
        frame:SetAlpha(alpha)
        for _, button in ipairs(iconButtons or {}) do
            if button then
                button:SetAlpha(alpha)
            end
        end
        -- hidden (alpha 0) stops the clock tickers, shown restarts them
        if RefreshPulseTickerState then RefreshPulseTickerState() end
    end

    local function EnsureClockPinsAttached(frame, clockButtons)
        for _, pin in ipairs(clockButtons or {}) do
            if pin:GetParent() ~= frame then
                pin:SetParent(frame)
            end
            pin:SetAlpha(1)
        end
    end

    local function ApplyQFXCustomMenu(mode)
        local frame = _G.QFXSystemBarFrame
        if frame == nil then return end

        local iconButtons = CollectQFXMenuButtons(false)
        local clockButtons = CollectQFXMenuButtons(true)

        -- The drag overlay sits on UIParent at DIALOG strata with mouse input
        -- enabled, so it covers the MEDIUM menu and never inherits its alpha.
        -- A faded-out menu could therefore never be hovered back into view.
        -- Keep it fully shown for as long as the overlay is up.
        if IsMenuDragUnlocked() then
            EnsureClockPinsAttached(frame, clockButtons)
            SetQFXMenuShown(frame, iconButtons, 1)
            return
        end

        if mode == MODE_SHOW then
            EnsureClockPinsAttached(frame, clockButtons)
            SetQFXMenuShown(frame, iconButtons, 1)
        elseif mode == MODE_HIDE then
            EnsureClockPinsAttached(frame, clockButtons)
            SetQFXMenuShown(frame, iconButtons, 0)
        elseif mode == QFX_VIS_MOUSEOVER_ICONS_ONLY then
            StopAnim(QFX_MENU_KEY)
            frame:SetAlpha(1.0)
            EnsureClockPinsAttached(frame, clockButtons)
            ApplyIconMouseoverWithPinnedClock(QFX_MENU_KEY, frame, iconButtons, clockButtons)
            -- the pinned clock stays visible in this mode
            if RefreshPulseTickerState then RefreshPulseTickerState() end
        else
        StopQFXIconFadeJobs(iconButtons)
        EnsureClockPinsAttached(frame, clockButtons)
        for _, button in ipairs(iconButtons) do if button then button:SetAlpha(1) end end
        ApplyMouseoverPolicy(QFX_MENU_KEY, frame, iconButtons, mode)
        end
    end

    local STATE_APPLIERS = {
        nativeMicroMenu = ApplyNativeMicroMenu,
        bagBar = ApplyBagContainerPolicy,
        customMicroMenu = ApplyQFXCustomMenu,
    }
    local STATE_ORDER = { NATIVE_MICRO_KEY, BAG_BAR_KEY, QFX_MENU_KEY }

    local function ApplyStateKey(key)
        if not QFXSystemBarDB then return end
        local apply = STATE_APPLIERS[key]
        if apply then apply(QFXSystemBarDB[key] or MODE_SHOW) end
    end

    -- -------------------------------------------------------------------
    -- Event handling and initialization
    -- -------------------------------------------------------------------
    local applyAllQueued = false

    local function ApplyAllStates()
        -- Combat may have started since RequestApplyAllStates queued its timer.
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        for _, key in ipairs(STATE_ORDER) do
            ApplyStateKey(key)
        end
    end

    local function RequestApplyAllStates()
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        if applyAllQueued then return end
        applyAllQueued = true
        C_Timer.After(0, function()
            applyAllQueued = false
            ApplyAllStates()
        end)
    end

    ns.RequestApplyAllStates = RequestApplyAllStates

    -- -------------------------------------------------------------------
    -- Native MicroMenu dock recovery (vehicle / pet battle)
    -- -------------------------------------------------------------------
    -- Blizzard docks MicroMenu into PetBattleFrame / OverrideActionBar and
    -- does not always hand it back when the vehicle or battle ends. Reclaim
    -- it explicitly without touching the protected frame's shown state or
    -- alpha.
    local nativeMicroHome

    local function IsNativeMicroMenuDocked()
        local menu = MicroMenu
        if not menu or not menu.GetParent then return false end
        local parent = menu:GetParent()
        local guard = 0
        while parent and guard < 8 do
            if parent == PetBattleFrame or parent == OverrideActionBar then
                return true
            end
            parent = parent.GetParent and parent:GetParent()
            guard = guard + 1
        end
        return false
    end

    local function CacheNativeMicroHome()
        if nativeMicroHome then return end
        local menu = MicroMenu
        if not (menu and menu.GetPoint) then return end
        if IsNativeMicroMenuDocked() then return end
        local point, relativeTo, relativePoint, x, y = menu:GetPoint(1)
        if point then
            nativeMicroHome = { point, relativeTo, relativePoint, x or 0, y or 0 }
        end
    end

    local function TryReclaimNativeMicroMenu()
        if not (MicroMenu and MicroMenuContainer) then return end
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        CacheNativeMicroHome()
        if not IsNativeMicroMenuDocked() then return end

        MicroMenu:SetParent(MicroMenuContainer)
        if MicroMenuContainer.Layout then pcall(MicroMenuContainer.Layout, MicroMenuContainer) end
        local home = nativeMicroHome
        if home and MicroMenu.ClearAllPoints and MicroMenu.SetPoint then
            MicroMenu:ClearAllPoints()
            MicroMenu:SetPoint(home[1], home[2] or MicroMenuContainer, home[3], home[4], home[5])
        end
        if type(ns.RequestApplyAllStates) == "function" then ns.RequestApplyAllStates() end
    end

    -- Exposed for the regression suite and for diagnostics.
    ns.ReclaimNativeMicroMenu = TryReclaimNativeMicroMenu

    local nativeReclaimQueued = false
    local function QueueNativeMicroReclaim()
        if nativeReclaimQueued then return end
        nativeReclaimQueued = true
        C_Timer.After(0, function()
            nativeReclaimQueued = false
            TryReclaimNativeMicroMenu()
        end)
    end

    local function ApplyCombatEnterStates()
        if not QFXSystemBarDB then return end
        if QFXSystemBarDB[QFX_MENU_KEY] == QFX_VIS_MOUSEOVER_KEEP_COMBAT then
            local frame = _G.QFXSystemBarFrame
            if frame then
                StopAnim(QFX_MENU_KEY)
                frame:SetAlpha(1.0)
                if RefreshPulseTickerState then RefreshPulseTickerState() end
            end
        end
    end

    local qfxCombatWatcher = CreateFrame("Frame")
    qfxCombatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    qfxCombatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    qfxCombatWatcher:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            ApplyCombatEnterStates()
            return
        end
        -- One combat-end entry point flushes protected menu work, reclaims a
        -- MicroMenu left docked by a vehicle/pet battle, then shares the same
        -- queued visibility apply with any refresh it just triggered.
        if type(ns.FlushMicroMenuRefresh) == "function" then ns.FlushMicroMenuRefresh() end
        if type(ns.ResetMicroMenuHoverScales) == "function" then ns.ResetMicroMenuHoverScales() end
        TryReclaimNativeMicroMenu()
        RequestApplyAllStates()
    end)

    local qfxReclaimWatcher = CreateFrame("Frame")
    qfxReclaimWatcher:RegisterEvent("PET_BATTLE_CLOSE")
    qfxReclaimWatcher:RegisterEvent("UNIT_ENTERED_VEHICLE")
    qfxReclaimWatcher:RegisterEvent("UNIT_EXITED_VEHICLE")
    qfxReclaimWatcher:RegisterEvent("UPDATE_VEHICLE_ACTIONBAR")
    qfxReclaimWatcher:RegisterEvent("UPDATE_OVERRIDE_ACTIONBAR")
    qfxReclaimWatcher:SetScript("OnEvent", function(_, event, unit)
        if (event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE")
            and unit and unit ~= "player" then
            return
        end
        QueueNativeMicroReclaim()
    end)

    ns["OnUIFrameModeChanged"] = function(key, value)
        if not QFXSystemBarDB then return end
        RequestApplyAllStates()
    end

    local function Initialize()
        local savedMouseoverState = QFXSystemBarDB and QFXSystemBarDB["globalFadeEnabled"]
        if savedMouseoverState ~= nil then
            mouseoverVisibilityEnabled = savedMouseoverState and true or false
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(1.0, function()
                CacheNativeMicroHome()
                RequestApplyAllStates()
            end)
            C_Timer.After(2.0, RequestApplyAllStates)
            C_Timer.After(4.0, RequestApplyAllStates)
        else
            RequestApplyAllStates()
        end
    end

    EventUtil.ContinueOnAddOnLoaded(addonName, Initialize)

    local qfxWorldWatcher = CreateFrame("Frame")
    qfxWorldWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    qfxWorldWatcher:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUI)
        if isInitialLogin or isReloadingUI then
            C_Timer.After(1.0, function()
                QueueNativeMicroReclaim()
                if QFXSystemBarDB and QFXSystemBarDB.isCustomMicroMenu == true and type(ns.RequestMicroMenuRefresh) == "function" then
                    ns.RequestMicroMenuRefresh()
                end
            end)
        else
            C_Timer.After(0.5, function()
                QueueNativeMicroReclaim()
                if QFXSystemBarDB and QFXSystemBarDB.isCustomMicroMenu == true and type(ns.RequestMicroMenuRefresh) == "function" then
                    ns.RequestMicroMenuRefresh()
                end
                RequestApplyAllStates()
            end)
        end
    end)
end
