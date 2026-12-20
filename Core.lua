--[[
    VoidBox - Raid frames pour healers avec click-casting
    Compatible WoW 12.0+ (Midnight)
]]

local addonName, VB = ...
_G.VoidBox = VB

-- Namespaces
VB.frames = {}
VB.unitButtons = {}
VB.tankButtons = {}
VB.petButtons = {}
VB.targetButtons = {}
VB.config = {}
VB.clickCastings = {}

-- Variables
VB.playerClass = nil
VB.playerSpecID = nil
VB.groupType = "solo" -- solo, party, raid

-- FRIZQT__.TTF (the client's default font) has no glyphs for non-Latin scripts,
-- so names render as boxes for these locales. Blizzard ships locale-specific
-- fonts that do have the right glyphs; use those as the addon's default instead.
VB.DEFAULT_LATIN_FONT = "Fonts\\FRIZQT__.TTF"
VB.LOCALE_FONTS = {
    ruRU = "Fonts\\FRIZQT___CYR.TTF",
    koKR = "Fonts\\2002.TTF",
    zhCN = "Fonts\\ARKai_T.ttf",
    zhTW = "Fonts\\bLEI00D.TTF",
}

-- Defaults
VB.defaults = {
    frameWidth = 130,
    frameHeight = 65,
    scaleWidth = 100,
    scaleHeight = 100,
    frameSpacing = 2,
    maxColumns = 5,
    orientation = "HORIZONTAL", -- HORIZONTAL or VERTICAL
    roleOrder = "TDH", -- TDH, THD, HDT, HTD, DTH, DHT
    growthDirection = "DOWN", -- DOWN, UP, RIGHT, LEFT
    showPowerBar = true,
    powerBarHeight = 4,
    texture = "Interface\\TargetingFrame\\UI-StatusBar",
    font = VB.LOCALE_FONTS[GetLocale()] or VB.DEFAULT_LATIN_FONT,
    fontSize = 11,
    showName = true,
    showHealth = true,
    healthFormat = "deficit", -- current, percent, deficit, none
    classColors = true,
    locked = false,
    showTankFrame = false,
    tankFramePosition = nil,
    showPetFrame = false,
    petFramePosition = nil,
    showTargetFrame = false,
    targetFrameOrientation = "HORIZONTAL",
    targetFrameShowTarget = true,
    targetFrameShowTargetTarget = false,
    targetFrameShowFocus = false,
    targetFramePosition = nil,
    showDebuffs = true,
    showBuffs = true,
    debuffIconSize = 18,
    buffIconSize = 12,
    hideExhaustionDebuffs = true,
    hideBoostedRest = true,         -- Forever's rested-XP debuff
    showDispelHighlight = true,
    showEatDrink = true,
    showTooltipBindings = true,
    keepGroupsTogether = false,
    hideWhenSolo = false,
    hideBlizzardFrames = false,
    autoTargetOnCast = false,
    fallbackWheelBindings = false,  -- opt-in, see ApplyFallbackKeyBindings
    position = { point = "CENTER", x = 0, y = 0 },
    clickCastings = {},
}

-------------------------------------------------
-- Utility Functions
-------------------------------------------------
function VB:Print(msg)
    print("|cFF9966FF[VoidBox]|r " .. tostring(msg))
end

function VB:Debug(msg)
    if VB.config.debug then
        print("|cFFFFFF00[VB Debug]|r " .. tostring(msg))
    end
end

-- Boolean from a unit query that may come back secret (hostile units in
-- dungeons): `if secretBool then` raises, so evaluate inside pcall and fall
-- back to `default` when it cannot be read.
function VB:BoolOr(fn, unit, default)
    local ok, v = pcall(function() return fn(unit) and true or false end)
    if ok then return v end
    return default
end

-- Deep copy table
function VB:CopyTable(src)
    if type(src) ~= "table" then return src end
    local dest = {}
    for k, v in pairs(src) do
        dest[k] = VB:CopyTable(v)
    end
    return dest
end

-- Get class color
function VB:GetClassColor(class)
    -- A hostile unit's class is secret in dungeons and cannot be a table key
    if class and not (issecretvalue and issecretvalue(class)) and RAID_CLASS_COLORS[class] then
        local c = RAID_CLASS_COLORS[class]
        return c.r, c.g, c.b
    end
    return 0.5, 0.5, 0.5
end

-- Safe number check (secret values: tostring then tonumber gives real numbers)
function VB:SafeNumber(value, default)
    default = default or 0
    if value == nil then return default end
    local n = tonumber(tostring(value))
    if n then return n end
    return default
end

-- Format health text
function VB:FormatHealth(current, max, format)
    if format == "none" then return "" end
    current = VB:SafeNumber(current, 0)
    max = VB:SafeNumber(max, 1)
    if max == 0 then max = 1 end
    
    if format == "current" then
        return VB:AbbreviateNumber(current)
    elseif format == "percent" then
        return math.floor(current / max * 100) .. "%"
    elseif format == "deficit" then
        local deficit = max - current
        if deficit > 0 then
            return "-" .. VB:AbbreviateNumber(deficit)
        end
        return ""
    end
    return ""
end

-------------------------------------------------
-- Event Frame
-------------------------------------------------
local eventFrame = CreateFrame("Frame")
-- SafeRegisterEvent skips events this client does not know: on Forever a plain
-- RegisterEvent on an unknown event raises and aborts the rest of this file.
for _, event in ipairs({
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "GROUP_ROSTER_UPDATE",
    "UNIT_PET",
    "PLAYER_SPECIALIZATION_CHANGED",
    "PLAYER_TALENT_UPDATE",
    "LEARNED_SPELL_IN_TAB",
    -- LEARNED_SPELL_IN_TAB is the pre-11.0 name; modern clients (Forever
    -- included) fire LEARNED_SPELL_IN_SKILL_LINE instead, and SPELLS_CHANGED
    -- covers trainer ranks. Without them a rank learned mid-session (Regrowth
    -- rank 2) stayed out of the HoT row until a /reload.
    "LEARNED_SPELL_IN_SKILL_LINE",
    "SPELLS_CHANGED",
    "PLAYER_REGEN_ENABLED",
}) do
    VB:SafeRegisterEvent(eventFrame, event)
end

eventFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local name = ...
        if name == addonName then
            VB:OnAddonLoaded()
        end
    elseif event == "PLAYER_LOGIN" then
        VB:OnPlayerLogin()
    elseif event == "PLAYER_ENTERING_WORLD" then
        VB:OnPlayerEnteringWorld()
    elseif event == "GROUP_ROSTER_UPDATE" then
        VB:OnGroupRosterUpdate()
    elseif event == "UNIT_PET" then
        -- In combat this only refreshes the boxes; the layout waits
        if VB.config.showPetFrame then VB:UpdatePetFrame() end
    elseif event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "PLAYER_TALENT_UPDATE"
        or event == "LEARNED_SPELL_IN_TAB" then
        -- This event fires with no args or "player" depending on context
        local unit = ...
        if not unit or unit == "player" then
            VB:OnSpecChanged()
            -- Refresh role icons (spec change = role change)
            for _, button in pairs(VB.unitButtons) do
                VB:UpdateRole(button)
            end
        end
    elseif event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "SPELLS_CHANGED" then
        VB:OnSpellsChanged()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if VB.pendingUpdate then
            VB.pendingUpdate = false
            VB:UpdateAllFrames()
        end
        if VB.pendingClickCastings then
            VB.pendingClickCastings = false
            VB:ApplyClickCastingsToAllFrames()
        end
        if VB.pendingHideBlizzard then
            VB.pendingHideBlizzard = false
            VB:ApplyHideBlizzardFrames()
        end
    end
end)

-- Profile keys (appearance/layout settings that belong in a profile)
VB.profileKeys = {
    "frameWidth", "frameHeight", "frameSpacing", "maxColumns",
    "scaleWidth", "scaleHeight",
    "orientation", "roleOrder", "growthDirection",
    "showPowerBar", "powerBarHeight",
    "texture", "font", "fontSize",
    "showName", "showHealth", "healthFormat",
    "classColors", "locked", "position",
    "showTankFrame", "tankFramePosition",
    "showPetFrame", "petFramePosition",
    "showTargetFrame", "targetFramePosition",
    "targetFrameOrientation",
    "targetFrameShowTarget", "targetFrameShowTargetTarget", "targetFrameShowFocus",
    "showDebuffs", "showBuffs",
    "debuffIconSize", "buffIconSize",
    "showDispelHighlight",
    "showEatDrink",
    "showTooltipBindings",
    "keepGroupsTogether",
    "hideWhenSolo",
    "hideBlizzardFrames",
    "autoTargetOnCast",
    "fallbackWheelBindings",
}

-------------------------------------------------
-- Initialization
-------------------------------------------------
function VB:OnAddonLoaded()
    if not VoidBoxDB then
        VoidBoxDB = {}
    end
    
    VB.playerClass = select(2, UnitClass("player"))
    
    -- === Profile system migration ===
    -- If no profiles table exists, migrate existing flat config into "Default" profile
    if not VoidBoxDB.profiles then
        VoidBoxDB.profiles = {}
        local defaultProfile = {}
        for _, key in ipairs(VB.profileKeys) do
            if VoidBoxDB[key] ~= nil then
                defaultProfile[key] = VoidBoxDB[key]
                VoidBoxDB[key] = nil  -- clean up root level
            end
        end
        -- Merge defaults for any missing keys
        for _, key in ipairs(VB.profileKeys) do
            if defaultProfile[key] == nil and VB.defaults[key] ~= nil then
                defaultProfile[key] = VB:CopyTable(VB.defaults[key])
            end
        end
        VoidBoxDB.profiles["Default"] = defaultProfile
        VoidBoxDB.activeProfile = "Default"
    end
    
    if not VoidBoxDB.activeProfile or not VoidBoxDB.profiles[VoidBoxDB.activeProfile] then
        VoidBoxDB.activeProfile = "Default"
    end
    if not VoidBoxDB.profiles["Default"] then
        local defaultProfile = {}
        for _, key in ipairs(VB.profileKeys) do
            defaultProfile[key] = VB:CopyTable(VB.defaults[key])
        end
        VoidBoxDB.profiles["Default"] = defaultProfile
    end

    -- Fix pre-existing profiles stuck on the Latin-only default font when the
    -- client locale needs a different font to render its glyphs (e.g. ruRU)
    local localeFont = VB.LOCALE_FONTS[GetLocale()]
    if localeFont then
        for _, profile in pairs(VoidBoxDB.profiles) do
            if profile.font == VB.DEFAULT_LATIN_FONT then
                profile.font = localeFont
            end
        end
    end

    -- v1.18.2: aura icons were silently capped at a third of the frame height
    -- (18px at 100%). The cap is gone and frames grow to fit instead, so bring
    -- every stored size down to what was actually displayed: nothing changes on
    -- screen at update, and the sliders work from there.
    if not VoidBoxDB.auraSizeCapMigrated then
        for _, profile in pairs(VoidBoxDB.profiles) do
            local sh = (profile.scaleHeight or 100) / 100
            local oldCap = math.floor(math.floor(55 * sh) / 3)
            profile.debuffIconSize = math.min(oldCap, math.max(6, profile.debuffIconSize or 21))
            profile.buffIconSize = math.min(oldCap, math.max(6, profile.buffIconSize or 12))
        end
        VoidBoxDB.auraSizeCapMigrated = true
    end

    -- Merge defaults into active profile for any missing keys
    -- Each character remembers its own profile. One that has none yet (a new
    -- character, or everyone right after the update) takes the last profile
    -- used on the account, which is what it used to share before.
    VoidBoxDB.charProfiles = VoidBoxDB.charProfiles or {}
    -- A character that never chose a profile gets its own copy of the last
    -- one used, named after it: same settings, but its changes no longer
    -- spill into the profile other characters share.
    local charKey = VB:GetCharacterKey()
    if not VoidBoxDB.charProfiles[charKey] then
        local source = VoidBoxDB.profiles[VB:GetActiveProfileName()] or VoidBoxDB.profiles["Default"]
        local own = VB:SuggestProfileName()
        VoidBoxDB.profiles[own] = VB:CopyTable(source)
        VoidBoxDB.profiles[own]._class = VB.playerClass
        VoidBoxDB.charProfiles[charKey] = own
    end
    local activeName = VB:GetActiveProfileName()
    VoidBoxDB.charProfiles[VB:GetCharacterKey()] = activeName
    local activeProfile = VoidBoxDB.profiles[activeName]
    -- Profiles from before v2.4 have no class: the first one to use it claims it
    if activeName ~= "Default" and not activeProfile._class then
        activeProfile._class = VB.playerClass
    end
    for _, key in ipairs(VB.profileKeys) do
        if activeProfile[key] == nil and VB.defaults[key] ~= nil then
            activeProfile[key] = VB:CopyTable(VB.defaults[key])
        end
    end
    
    -- VB.config points to the active profile
    VB.config = activeProfile
    
    -- === Click-castings per class (global, not per profile) ===
    if not VoidBoxDB.classBindings then
        VoidBoxDB.classBindings = {}
    end
    
    -- Migrer les anciens bindings globaux vers la classe actuelle
    if VoidBoxDB.clickCastings and #VoidBoxDB.clickCastings > 0 then
        if not VoidBoxDB.classBindings[VB.playerClass] then
            VoidBoxDB.classBindings[VB.playerClass] = VoidBoxDB.clickCastings
        end
        VoidBoxDB.clickCastings = nil
    end
    
    -- Migrer depuis VoidBoxCharDB si ça existe (ancien système per-char)
    if VoidBoxCharDB and VoidBoxCharDB.clickCastings and #VoidBoxCharDB.clickCastings > 0 then
        if not VoidBoxDB.classBindings[VB.playerClass] then
            VoidBoxDB.classBindings[VB.playerClass] = VoidBoxCharDB.clickCastings
        end
    end
    
    -- Charger les bindings de la classe, ou créer les défauts
    if not VoidBoxDB.classBindings[VB.playerClass] then
        VoidBoxDB.classBindings[VB.playerClass] = VB:CopyTable(VB.defaults.clickCastings)
    end
    
    -- Runtime reference to class-specific bindings
    VB.clickCastings = VoidBoxDB.classBindings[VB.playerClass]

    -- === Tracked (custom) buffs per class ===
    -- Spells are class-specific, so this follows click-castings rather than
    -- profiles. Stored as the spell IDs the player dropped in; every rank of
    -- each spell is resolved from the spellbook at runtime.
    if not VoidBoxDB.classCustomBuffs then
        VoidBoxDB.classCustomBuffs = {}
    end
    if not VoidBoxDB.classCustomBuffs[VB.playerClass] then
        VoidBoxDB.classCustomBuffs[VB.playerClass] = {}
    end
    VB.customBuffs = VoidBoxDB.classCustomBuffs[VB.playerClass]

    -- === Screen auras (Auras tab) per class, same reasoning ===
    if not VoidBoxDB.classAuras then
        VoidBoxDB.classAuras = {}
    end
    if not VoidBoxDB.classAuras[VB.playerClass] then
        VoidBoxDB.classAuras[VB.playerClass] = {}
    end
    VB.screenAuras = VoidBoxDB.classAuras[VB.playerClass]
    -- Their screen groups (Auras.lua), per class with them
    VoidBoxDB.classAuraGroups = VoidBoxDB.classAuraGroups or {}
    VoidBoxDB.classAuraGroups[VB.playerClass] = VoidBoxDB.classAuraGroups[VB.playerClass] or {}
    VB.screenAuraGroups = VoidBoxDB.classAuraGroups[VB.playerClass]
    -- Ranks come from the spellbook, which is filled a little after login
    C_Timer.After(2, function() VB:RebuildScreenAuras() end)
    
    VB:InitMinimapButton()
    
    VB:Print(VB.L["LOADED"] .. " (" .. VB.playerClass .. ") - /vb " .. VB.L["OPTIONS"])
end

function VB:MergeDefaults(saved, defaults)
    for k, v in pairs(defaults) do
        if saved[k] == nil then
            saved[k] = VB:CopyTable(v)
        elseif type(v) == "table" and type(saved[k]) == "table" then
            if k ~= "clickCastings" and k ~= "position" then
                VB:MergeDefaults(saved[k], v)
            end
        end
    end
end

-------------------------------------------------
-- Profile Management
-------------------------------------------------
function VB:GetProfileList()
    local list = {}
    if VoidBoxDB and VoidBoxDB.profiles then
        for name in pairs(VoidBoxDB.profiles) do
            table.insert(list, name)
        end
    end
    table.sort(list)
    return list
end

-- "Name-Realm": the key of this character's profile choice
function VB:GetCharacterKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

function VB:GetActiveProfileName()
    if not VoidBoxDB then return "Default" end
    local mine = VoidBoxDB.charProfiles and VoidBoxDB.charProfiles[VB:GetCharacterKey()]
    if mine and VoidBoxDB.profiles and VoidBoxDB.profiles[mine] then return mine end
    local last = VoidBoxDB.activeProfile
    if last and VoidBoxDB.profiles and VoidBoxDB.profiles[last] then return last end
    return "Default"
end

function VB:SwitchProfile(name)
    if not VoidBoxDB.profiles[name] then return false end
    if InCombatLockdown() then
        VB:Print(VB.L["CANNOT_CONFIG_COMBAT"])
        return false
    end
    
    -- This character's choice, and the account's last used (for new characters)
    VoidBoxDB.activeProfile = name
    VoidBoxDB.charProfiles = VoidBoxDB.charProfiles or {}
    VoidBoxDB.charProfiles[VB:GetCharacterKey()] = name
    VB.config = VoidBoxDB.profiles[name]
    
    -- Merge defaults for any missing keys
    for _, key in ipairs(VB.profileKeys) do
        if VB.config[key] == nil and VB.defaults[key] ~= nil then
            VB.config[key] = VB:CopyTable(VB.defaults[key])
        end
    end
    
    -- Refresh UI
    if VB.frames.main then
        local pos = VB.config.position
        if pos and pos.point then
            VB.frames.main:ClearAllPoints()
            VB.frames.main:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
        end
        VB.frames.main:EnableMouse(not VB.config.locked)
        if VB.frames.handle then
            VB.frames.handle:SetShown(not VB.config.locked)
        end
    end
    if VB.frames.tankFrame then
        local tpos = VB.config.tankFramePosition
        if tpos and tpos.point then
            VB.frames.tankFrame:ClearAllPoints()
            VB.frames.tankFrame:SetPoint(tpos.point, UIParent, tpos.relPoint or tpos.point, tpos.x or 0, tpos.y or 0)
        end
    end
    -- The pet frame only read its position when created, so it stayed where
    -- the previous profile had it until a /reload. (The target frame is
    -- placed by UpdateTargetFrame, below.)
    if VB.frames.petFrame then
        local ppos = VB.config.petFramePosition
        VB.frames.petFrame:ClearAllPoints()
        if ppos and ppos.point then
            VB.frames.petFrame:SetPoint(ppos.point, UIParent, ppos.relPoint or ppos.point, ppos.x or 0, ppos.y or 0)
        elseif VB.frames.main then
            VB.frames.petFrame:SetPoint("BOTTOMRIGHT", VB.frames.main, "TOPRIGHT", 0, 20)
        else
            VB.frames.petFrame:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
        end
    end
    -- The new profile may hide exhaustion debuffs differently
    if VB.RefreshAuraContainerFilters then VB:RefreshAuraContainerFilters() end
    VB:UpdateAllFrames()
    VB:ApplyClickCastingsToAllFrames()

    VB:Print(VB.L["PROFILE_SWITCHED"] .. " " .. name)
    return true
end

function VB:CreateProfile(name)
    if not name or name == "" then return false end
    if VoidBoxDB.profiles[name] then return false end
    
    -- New profile from defaults
    local profile = {}
    for _, key in ipairs(VB.profileKeys) do
        profile[key] = VB:CopyTable(VB.defaults[key])
    end
    profile._class = VB.playerClass
    VoidBoxDB.profiles[name] = profile
    return true
end

function VB:CopyProfile(srcName, destName)
    if not destName or destName == "" then return false end
    if not VoidBoxDB.profiles[srcName] then return false end
    if VoidBoxDB.profiles[destName] then return false end

    VoidBoxDB.profiles[destName] = VB:CopyTable(VoidBoxDB.profiles[srcName])
    VoidBoxDB.profiles[destName]._class = VB.playerClass
    return true
end

-- Back to VoidBox's defaults. Same table, so every character on it follows;
-- the class colour stays.
function VB:ResetProfile(name)
    local profile = VoidBoxDB.profiles[name]
    if not profile then return false end
    if InCombatLockdown() then
        VB:Print(VB.L["CANNOT_CONFIG_COMBAT"])
        return false
    end
    local class = profile._class
    wipe(profile)
    for _, key in ipairs(VB.profileKeys) do
        profile[key] = VB:CopyTable(VB.defaults[key])
    end
    profile._class = class
    if name == VB:GetActiveProfileName() then
        VB:SwitchProfile(name)   -- re-applies positions, sizes, bindings
    end
    return true
end

-- Every character on the old name follows the profile to its new name
function VB:RenameProfile(oldName, newName)
    if not newName or newName == "" or oldName == "Default" then return false end
    if not VoidBoxDB.profiles[oldName] or VoidBoxDB.profiles[newName] then return false end
    VoidBoxDB.profiles[newName] = VoidBoxDB.profiles[oldName]
    VoidBoxDB.profiles[oldName] = nil
    for char, profile in pairs(VoidBoxDB.charProfiles or {}) do
        if profile == oldName then VoidBoxDB.charProfiles[char] = newName end
    end
    if VoidBoxDB.activeProfile == oldName then VoidBoxDB.activeProfile = newName end
    return true
end

-- Profile name in the colour of the class that made it (_class), plain for
-- Default and for profiles from before v2.4
function VB:ColoredProfileName(name)
    local profile = VoidBoxDB and VoidBoxDB.profiles and VoidBoxDB.profiles[name]
    local class = profile and profile._class
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then
        return ("|cFF%02x%02x%02x%s|r"):format(math.floor(c.r * 255), math.floor(c.g * 255),
                                               math.floor(c.b * 255), name)
    end
    return name
end

-- Default name for a new profile: the character's name, made unique
function VB:SuggestProfileName(base)
    base = (base or UnitName("player") or "Profile"):sub(1, 26)
    local name, n = base, 2
    while VoidBoxDB.profiles[name] do
        name = base .. " " .. n
        n = n + 1
    end
    return name
end

function VB:DeleteProfile(name)
    if name == "Default" then return false end  -- Can't delete Default
    if not VoidBoxDB.profiles[name] then return false end
    
    local wasActive = VB:GetActiveProfileName() == name
    VoidBoxDB.profiles[name] = nil
    if VoidBoxDB.activeProfile == name then VoidBoxDB.activeProfile = "Default" end
    -- Other characters on it fall back by themselves (GetActiveProfileName)

    -- If we deleted the active profile, switch to Default
    if wasActive then
        VB:SwitchProfile("Default")
    end
    return true
end

function VB:OnPlayerLogin()
    VB.playerSpecID = VB:GetPlayerSpecID()
    VB:BuildForeverHealBuffNames()
    VB:BuildHealBuffIDSet()
    VB:ForeverStartupNotice()
    VB:BuildDispelColorCurve()
    VB:CreateMainFrame()
    VB:InitClickCastings()
end

function VB:OnPlayerEnteringWorld()
    -- Au /reload, PLAYER_ENTERING_WORLD peut fire avant PLAYER_LOGIN
    -- On s'assure que le main frame existe
    if not VB.frames.main then
        VB:CreateMainFrame()
        VB:InitClickCastings()
    end
    VB:ApplyHideBlizzardFrames()
    if not VB._rangeSpellID then
        VB:FindRangeCheckSpell()
    end
    -- Spell names can still be uncached at PLAYER_LOGIN; rebuild once the world
    -- is up so the HoT name table is not left half-empty for the session.
    VB:BuildForeverHealBuffNames()
    VB:BuildHealBuffIDSet()
    VB:RefreshAuraContainerFilters()
    VB:UpdateGroupType()
    VB:UpdateAllFrames()
end

function VB:OnGroupRosterUpdate()
    VB:UpdateGroupType()
    VB:UpdateAllFrames()
    -- Retail builds its compact party frames on demand: catch new ones
    VB:ApplyHideBlizzardFrames()
end

-------------------------------------------------
-- Hide Blizzard party / raid frames (opt-in, GitHub issue #1)
--
-- Same approach as the usual macro: the frames are re-parented to a hidden
-- frame, so whatever Blizzard shows on them stays invisible. They are
-- protected, so this only runs out of combat. Undoing it needs a /reload:
-- putting Blizzard's frames back by hand is not worth the taint risk.
-------------------------------------------------
local blizzardHider
local BLIZZARD_GROUP_FRAMES = {
    "PartyFrame",                   -- Retail party frames
    "CompactPartyFrame",            -- Retail "raid-style" party frames
    "CompactRaidFrameContainer",
    "CompactRaidFrameManager",
    "PartyMemberFrame1", "PartyMemberFrame2",   -- Classic party frames
    "PartyMemberFrame3", "PartyMemberFrame4",
    "PartyMemberBackground",
}

function VB:ApplyHideBlizzardFrames()
    if not VB.config.hideBlizzardFrames then return end
    if InCombatLockdown() then
        VB.pendingHideBlizzard = true
        return
    end
    if not blizzardHider then
        blizzardHider = CreateFrame("Frame")
        blizzardHider:Hide()
    end
    for _, name in ipairs(BLIZZARD_GROUP_FRAMES) do
        local f = _G[name]
        if f and f.SetParent and f:GetParent() ~= blizzardHider then
            pcall(f.SetParent, f, blizzardHider)
        end
    end
end

-- The spellbook changed (new spell or rank). SPELLS_CHANGED is noisy - a druid
-- fires it on every shapeshift - so coalesce bursts into one rebuild, and only
-- push the HoT filter to the frames when the accepted set actually changed.
local function SameIDSet(a, b)
    if a == b then return true end
    if not a or not b then return false end
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end

function VB:OnSpellsChanged()
    if VB._spellsChangedPending then return end
    VB._spellsChangedPending = true
    C_Timer.After(1, function()
        VB._spellsChangedPending = false
        local before = VB.healBuffIDs
        VB:BuildForeverHealBuffNames()
        VB:BuildHealBuffIDSet()
        VB:RefreshScreenAuraIDs()
        if not SameIDSet(before, VB.healBuffIDs) then
            VB:RefreshAuraContainerFilters()
            for _, group in ipairs({ VB.unitButtons, VB.tankButtons, VB.petButtons, VB.targetButtons }) do
                for _, button in pairs(group or {}) do VB:UpdateAuras(button) end
            end
        end
    end)
end

function VB:OnSpecChanged()
    VB.playerSpecID = VB:GetPlayerSpecID()
    VB:BuildForeverHealBuffNames()
    VB:BuildHealBuffIDSet()
    VB:RefreshAuraContainerFilters()
    VB:BuildDispelColorCurve()
    VB:ApplyClickCastingsToAllFrames()
    -- Re-detect range check spell (talents may have changed)
    VB:FindRangeCheckSpell()
end

-------------------------------------------------
-- Group Type Detection
-------------------------------------------------
function VB:UpdateGroupType()
    local oldType = VB.groupType
    
    if IsInRaid() then
        VB.groupType = "raid"
    elseif IsInGroup() then
        VB.groupType = "party"
    else
        VB.groupType = "solo"
    end
    
    if oldType ~= VB.groupType then
        VB:Debug("Group type changed: " .. oldType .. " -> " .. VB.groupType)
    end
end

-------------------------------------------------
-- Main Frame
-------------------------------------------------
function VB:CreateMainFrame()
    if VB.frames.main then return end
    
    local main = CreateFrame("Frame", "VoidBoxMain", UIParent)
    main:SetSize(400, 300)
    
    local pos = VB.config.position
    if pos and pos.point then
        main:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    else
        main:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    main:SetClampedToScreen(true)
    
    main:SetMovable(true)
    main:EnableMouse(not VB.config.locked)
    main:RegisterForDrag("LeftButton")
    main:SetScript("OnDragStart", function(self)
        if not VB.config.locked then
            self:StartMoving()
        end
    end)
    main:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        VB.config.position = { point = point, relPoint = relPoint, x = x, y = y }
        if VB.config.showPetFrame then VB:UpdatePetFrame() end
    end)
    
    VB.frames.main = main
    
    local container = CreateFrame("Frame", "VoidBoxContainer", VB.frames.main)
    container:SetAllPoints()
    VB.frames.container = container
    
    -- Drag handle (petit carré violet pour déplacer)
    local handle = CreateFrame("Button", nil, main, "BackdropTemplate")
    handle:SetSize(14, 14)
    handle:SetPoint("TOPRIGHT", main, "TOPLEFT", -2, 0)
    handle:SetFrameStrata("HIGH")
    handle:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    handle:SetBackdropColor(0.6, 0.4, 1, 0.8)
    handle:SetBackdropBorderColor(0.3, 0.2, 0.5, 1)
    handle:SetMovable(false)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:RegisterForClicks("RightButtonUp")
    
    handle:SetScript("OnDragStart", function()
        if not VB.config.locked then
            main:StartMoving()
        end
    end)
    handle:SetScript("OnDragStop", function()
        main:StopMovingOrSizing()
        local point, _, relPoint, x, y = main:GetPoint()
        VB.config.position = { point = point, relPoint = relPoint, x = x, y = y }
        if VB.config.showPetFrame then VB:UpdatePetFrame() end
    end)
    handle:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then
            VB:ShowConfig()
        end
    end)
    handle:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.8, 0.5, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("|cFF9966FFVoidBox|r")
        GameTooltip:AddLine(VB.L["DRAG_TO_MOVE"], 1, 1, 1)
        GameTooltip:AddLine(VB.L["RIGHT_CLICK_CONFIG"], 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.6, 0.4, 1, 0.8)
        GameTooltip:Hide()
    end)
    
    handle:SetShown(not VB.config.locked)
    VB.frames.handle = handle
end

-------------------------------------------------
-- Boxes during combat
--
-- Unit boxes are secure buttons: in combat the client refuses any Show, Hide,
-- SetPoint or SetAttribute("unit") an addon makes on them, and on the frames
-- that hold them. So nothing is laid out in combat. Instead:
--   * each box keeps one unit token for good ("party3", "raidpet7");
--   * out of combat, boxes are also placed for units that are not there yet;
--   * a state driver lets the client itself show a box when its unit appears
--     and hide it when the unit goes, in combat too (as in TargetFrame.lua);
--   * what a box displays is not protected, so it is refreshed at any time.
-- Boxes never move in combat: a departure leaves a gap, and everything is
-- sorted again when combat ends (VB.pendingUpdate).
-------------------------------------------------

-- Let the client show or hide a frame from a macro condition; nil gives the
-- frame back to plain Show/Hide. Out of combat only.
function VB:SetVisibility(frame, condition)
    if frame._vbVisibility == condition then return end
    frame._vbVisibility = condition
    if condition then
        RegisterStateDriver(frame, "visibility", condition)
    else
        UnregisterStateDriver(frame, "visibility")
    end
end

local function ParkButton(button)
    VB:SetVisibility(button, nil)
    button:Hide()
end

local PARTY_UNITS = { "player", "party1", "party2", "party3", "party4" }

-- outsideRaid: party tokens also exist inside a raid (the player's own
-- subgroup), where the raid boxes already show those players.
local function UnitCondition(unit, outsideRaid)
    local prefix = outsideRaid and "[group:raid] hide; " or ""
    if unit == "player" then return prefix .. "show" end
    return prefix .. "[@" .. unit .. ",exists] show; hide"
end

local function UnitIsThere(unit)
    return unit == "player" or VB:SafeBool(UnitExists(unit))
end

-- Tokens to keep a box ready for, besides the units already there: the whole
-- party, or in a raid the rest of the last group of five plus one more group.
local function SpareUnits(present)
    local seen, spare = {}, {}
    for _, unit in ipairs(present) do seen[unit] = true end
    if VB.groupType == "raid" then
        for i = 1, math.min(40, math.ceil(#present / 5) * 5 + 5) do
            if not seen["raid" .. i] then spare[#spare + 1] = "raid" .. i end
        end
    else
        for _, unit in ipairs(PARTY_UNITS) do
            if not seen[unit] then spare[#spare + 1] = unit end
        end
    end
    return spare
end

-- Raid indexes shift when someone leaves, and a pet can be replaced by
-- another: the same box may now stand for somebody else. Roster events come in
-- bursts, hence one pass on the next frame.
function VB:RefreshShownUnits()
    if VB._refreshShownPending then return end
    VB._refreshShownPending = true
    C_Timer.After(0, function()
        VB._refreshShownPending = false
        for _, group in ipairs({ VB.unitButtons, VB.tankButtons, VB.petButtons }) do
            for _, button in pairs(group) do
                if button:IsShown() then VB:RefreshButtonUnit(button) end
            end
        end
    end)
end

-------------------------------------------------
-- Update All Frames
-------------------------------------------------
function VB:UpdateAllFrames()
    if not VB.frames.container then return end
    
    if InCombatLockdown() then
        VB:Debug("UpdateAllFrames delayed - in combat")
        VB.pendingUpdate = true
        VB:RefreshShownUnits()
        return
    end
    
    -- The target frame is useful while levelling, even with the group hidden.
    VB:UpdateTargetFrame()

    -- Hide when solo: left to the client, so that joining a group during
    -- combat brings the frames up. The boxes are laid out all the same.
    local main = VB.frames.main
    if VB.config.hideWhenSolo then
        VB:SetVisibility(main, "[group] show; hide")
        main:SetShown(VB.groupType ~= "solo")
    else
        VB:SetVisibility(main, nil)
        main:Show()
    end
    if VB.frames.handle and not VB.config.locked then VB.frames.handle:Show() end
    
    local units, isGrouped = VB:GetUnitsToDisplay()
    local groupSize = VB.config.maxColumns or 5
    local width, height = VB:GetFrameSize()
    local spacing = VB.config.frameSpacing or 2
    local vertical = VB.config.orientation == "VERTICAL"
    local used = {}

    -- line = row (horizontal) or column (vertical), pos = place in it, from 0
    local function place(unit, line, pos, outsideRaid)
        local button = VB:GetOrCreateUnitButton(unit)
        VB:ResizeUnitButton(button)
        local col, row = pos, line
        if vertical then col, row = line, pos end
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", VB.frames.container, "TOPLEFT",
            col * (width + spacing), -row * (height + spacing))
        VB:SetVisibility(button, UnitCondition(unit, outsideRaid))
        local shown = not outsideRaid and UnitIsThere(unit)
        button:SetShown(shown)
        VB:PrimeAuraContainers(button)
        if shown then VB:RefreshButtonUnit(button) end
        used[unit] = true
    end
    
    -- Lines and longest line of the units present: the size of the main frame.
    -- Spare boxes go past it.
    local lines, longest = 0, 0
    
    if isGrouped then
        -- Layout by raid subgroups
        -- Vertical: each group = a column (left to right), members top to bottom
        -- Horizontal: each group = a row (top to bottom), members left to right
        local sortedGroups = {}
        for sg in pairs(units) do table.insert(sortedGroups, sg) end
        table.sort(sortedGroups)
        
        local present = {}
        for _, sg in ipairs(sortedGroups) do
            for i, unit in ipairs(units[sg]) do
                place(unit, lines, i - 1)
                present[#present + 1] = unit
            end
            longest = math.max(longest, #units[sg])
            lines = lines + 1
        end
        -- The subgroup of someone who is not there yet is unknown: groups of
        -- five after the last one
        for i, unit in ipairs(SpareUnits(present)) do
            place(unit, lines + math.floor((i - 1) / 5), (i - 1) % 5)
        end
    else
        -- Flat layout: groupSize boxes per line
        for i, unit in ipairs(units) do
            place(unit, math.floor((i - 1) / groupSize), (i - 1) % groupSize)
        end
        for i, unit in ipairs(SpareUnits(units)) do
            local n = #units + i - 1
            place(unit, math.floor(n / groupSize), n % groupSize)
        end
        lines = math.ceil(#units / groupSize)
        longest = math.min(#units, groupSize)
    end

    -- A raid that turns into a party, or is left, during combat: the party
    -- boxes take over at the top of the frame
    if VB.groupType == "raid" then
        for i, unit in ipairs(PARTY_UNITS) do
            place(unit, math.floor((i - 1) / groupSize), (i - 1) % groupSize, true)
        end
    end

    -- Left over from another group size or type
    for unit, button in pairs(VB.unitButtons) do
        if not used[unit] then ParkButton(button) end
    end
    
    lines, longest = math.max(1, lines), math.max(1, longest)
    local cols, rows = longest, lines
    if vertical then cols, rows = lines, longest end
    main:SetSize(cols * (width + spacing) - spacing, rows * (height + spacing) - spacing)
    
    -- Update tank frame if enabled
    VB:UpdateTankFrame()
    -- Update pet frame if enabled
    VB:UpdatePetFrame()
end

local roleOrders = {
    ["TDH"] = { TANK = 1, DAMAGER = 2, HEALER = 3 },
    ["THD"] = { TANK = 1, HEALER = 2, DAMAGER = 3 },
    ["HDT"] = { HEALER = 1, DAMAGER = 2, TANK = 3 },
    ["HTD"] = { HEALER = 1, TANK = 2, DAMAGER = 3 },
    ["DTH"] = { DAMAGER = 1, TANK = 2, HEALER = 3 },
    ["DHT"] = { DAMAGER = 1, HEALER = 2, TANK = 3 },
}

function VB:GetUnitsToDisplay()
    local units = {}
    
    if VB.groupType == "raid" then
        for i = 1, GetNumGroupMembers() do
            table.insert(units, "raid" .. i)
        end
    elseif VB.groupType == "party" then
        table.insert(units, "player")
        for i = 1, GetNumGroupMembers() - 1 do
            table.insert(units, "party" .. i)
        end
    else
        table.insert(units, "player")
    end
    
    local rolePriority = roleOrders[VB.config.roleOrder or "TDH"] or roleOrders["TDH"]
    
    -- Keep groups together: return grouped units { [subgroup] = { units } }
    if VB.config.keepGroupsTogether and VB.groupType == "raid" then
        local groups = {}
        for _, unit in ipairs(units) do
            local subgroup = 1
            -- "raid7" is entry 7 of the roster. (This used to ask UnitInRaid and
            -- add 1, which read the subgroup of the next player.)
            local raidIndex = tonumber(unit:match("^raid(%d+)$"))
            if raidIndex then
                local _, _, sg = GetRaidRosterInfo(raidIndex)
                if sg then subgroup = sg end
            end
            if not groups[subgroup] then groups[subgroup] = {} end
            table.insert(groups[subgroup], unit)
        end
        -- Sort within each group by role
        for sg, grpUnits in pairs(groups) do
            table.sort(grpUnits, function(a, b)
                local roleA = UnitGroupRolesAssigned(a) or "NONE"
                local roleB = UnitGroupRolesAssigned(b) or "NONE"
                local prioA = rolePriority[roleA] or 2
                local prioB = rolePriority[roleB] or 2
                if prioA ~= prioB then return prioA < prioB end
                return a < b
            end)
        end
        return groups, true  -- second return = isGrouped
    end
    
    table.sort(units, function(a, b)
        local roleA = UnitGroupRolesAssigned(a) or "NONE"
        local roleB = UnitGroupRolesAssigned(b) or "NONE"
        local prioA = rolePriority[roleA] or 2
        local prioB = rolePriority[roleB] or 2
        if prioA ~= prioB then return prioA < prioB end
        return a < b
    end)
    
    return units, false
end

function VB:GetUnitsFlat()
    local units, isGrouped = VB:GetUnitsToDisplay()
    if not isGrouped then return units end
    local flat = {}
    local sortedGroups = {}
    for sg in pairs(units) do table.insert(sortedGroups, sg) end
    table.sort(sortedGroups)
    for _, sg in ipairs(sortedGroups) do
        for _, u in ipairs(units[sg]) do table.insert(flat, u) end
    end
    return flat
end

-------------------------------------------------
-- Tank Frame (separate panel for tanks only)
-------------------------------------------------
VB.tankButtonCount = 0

function VB:CreateTankFrame()
    if VB.frames.tankFrame then return end
    
    local tf = CreateFrame("Frame", "VoidBoxTankFrame", UIParent, "BackdropTemplate")
    tf:SetSize(80, 55)
    tf:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    tf:SetBackdropColor(0.05, 0.05, 0.05, 0.6)
    tf:SetBackdropBorderColor(0.4, 0.2, 0.6, 0.8)
    tf:SetClampedToScreen(true)
    tf:SetMovable(true)
    tf:EnableMouse(true)
    tf:RegisterForDrag("LeftButton")
    
    local pos = VB.config.tankFramePosition
    if pos and pos.point then
        tf:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    elseif VB.frames.main then
        tf:SetPoint("BOTTOMLEFT", VB.frames.main, "TOPLEFT", 0, 20)
    else
        tf:SetPoint("CENTER", UIParent, "CENTER", -200, 0)
    end
    
    tf:SetScript("OnDragStart", function(self)
        if not VB.config.locked then self:StartMoving() end
    end)
    tf:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        VB.config.tankFramePosition = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    
    -- Label
    local label = tf:CreateFontString(nil, "OVERLAY")
    label:SetFont(VB.config.font, 8, "OUTLINE")
    label:SetPoint("BOTTOM", tf, "TOP", 0, 1)
    label:SetText("|cFF9966FFTANK|r")
    tf.label = label
    
    -- Drag handle (visible when unlocked)
    local handle = CreateFrame("Frame", nil, tf, "BackdropTemplate")
    handle:SetHeight(14)
    handle:SetPoint("TOPLEFT", tf, "TOPLEFT", 0, 14)
    handle:SetPoint("TOPRIGHT", tf, "TOPRIGHT", 0, 14)
    handle:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    handle:SetBackdropColor(0.6, 0.4, 1.0, 0.7)
    handle:SetBackdropBorderColor(0.6, 0.4, 1.0, 0.9)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if not VB.config.locked then tf:StartMoving() end
    end)
    handle:SetScript("OnDragStop", function()
        tf:StopMovingOrSizing()
        local point, _, relPoint, x, y = tf:GetPoint()
        VB.config.tankFramePosition = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    handle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cFF9966FFVoidBox|r Tank")
        GameTooltip:AddLine(VB.L["DRAG_TO_MOVE"], 1, 1, 1)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function() GameTooltip:Hide() end)
    
    local handleText = handle:CreateFontString(nil, "OVERLAY")
    handleText:SetFont(VB.config.font, 8, "OUTLINE")
    handleText:SetPoint("CENTER")
    handleText:SetText("|cFF9966FFTANK|r")
    
    handle:SetShown(not VB.config.locked)
    tf.handle = handle
    
    -- Container for tank buttons
    local container = CreateFrame("Frame", nil, tf)
    container:SetAllPoints()
    tf.container = container
    
    tf:Hide()
    VB.frames.tankFrame = tf
end

function VB:GetOrCreateTankButton(unit, index)
    local key = "tank" .. index
    if VB.tankButtons[key] then
        VB.tankButtons[key].unit = unit
        VB.tankButtons[key]:SetAttribute("unit", unit)
        return VB.tankButtons[key]
    end
    VB.tankButtonCount = VB.tankButtonCount + 1
    local button = VB:CreateUnitButton(unit, 1000 + VB.tankButtonCount)
    VB:RefreshButtonOnShow(button)
    -- Re-parent to tank container
    button:SetParent(VB.frames.tankFrame.container)
    VB.tankButtons[key] = button
    return button
end

function VB:UpdateTankFrame()
    if InCombatLockdown() then
        VB.pendingUpdate = true
        return
    end
    if not VB.frames.tankFrame then
        VB:CreateTankFrame()
    end
    
    local tf = VB.frames.tankFrame
    
    -- Hide all tank buttons first
    for _, btn in pairs(VB.tankButtons) do
        ParkButton(btn)
    end
    
    -- If disabled or solo, hide the frame
    if not VB.config.showTankFrame or VB.groupType == "solo" then
        ParkButton(tf)
        return
    end
    
    -- Find tank units
    local tanks = {}
    local allUnits = VB:GetUnitsFlat()
    for _, unit in ipairs(allUnits) do
        if UnitExists(unit) then
            local role = UnitGroupRolesAssigned(unit) or "NONE"
            if role == "TANK" then
                table.insert(tanks, unit)
            end
        end
    end
    
    if #tanks == 0 then
        ParkButton(tf)
        return
    end
    
    -- Compute sizes
    local width, height = VB:GetFrameSize()
    local spacing = VB.config.frameSpacing or 2
    
    -- Layout tanks vertically
    for i, unit in ipairs(tanks) do
        local button = VB:GetOrCreateTankButton(unit, i)
        VB:ResizeUnitButton(button)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", tf.container, "TOPLEFT", 0, -(i - 1) * (height + spacing))
        VB:SetVisibility(button, UnitCondition(unit))
        button:Show()
        VB:RefreshButtonUnit(button)
    end
    
    -- Resize tank frame to fit
    local totalH = #tanks * (height + spacing) - spacing
    tf:SetSize(width, totalH)
    
    -- Lock state
    tf:EnableMouse(not VB.config.locked)
    if tf.handle then tf.handle:SetShown(not VB.config.locked) end

    VB:SetVisibility(tf, "[group] show; hide")
    tf:Show()
end

-------------------------------------------------
-- Pet Frame (separate panel for group/raid pets)
-------------------------------------------------
VB.petButtonCount = 0

-- Map a base unit token to its pet's unit token
local function GetPetUnitToken(unit)
    if unit == "player" then return "pet" end
    local group, index = unit:match("^(party)(%d+)$")
    if group then return "partypet" .. index end
    group, index = unit:match("^(raid)(%d+)$")
    if group then return "raidpet" .. index end
    return nil
end

function VB:CreatePetFrame()
    if VB.frames.petFrame then return end

    local pf = CreateFrame("Frame", "VoidBoxPetFrame", UIParent)
    pf:SetSize(80, 55)
    pf:SetClampedToScreen(true)
    pf:SetMovable(true)
    pf:EnableMouse(true)
    pf:RegisterForDrag("LeftButton")

    local pos = VB.config.petFramePosition
    if pos and pos.point then
        pf:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    elseif VB.frames.main then
        pf:SetPoint("BOTTOMRIGHT", VB.frames.main, "TOPRIGHT", 0, 20)
    else
        pf:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
    end

    pf:SetScript("OnDragStart", function(self)
        if not VB.config.locked then self:StartMoving() end
    end)
    pf:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        VB.config.petFramePosition = { point = point, relPoint = relPoint, x = x, y = y }
        VB:UpdatePetFrame()
    end)

    -- Background, label and handle live on their own frame. It holds no secure
    -- button, so unlike pf it can still be shown and resized in combat, when
    -- pets come and go (FitPetBackground).
    local bg = CreateFrame("Frame", nil, pf, "BackdropTemplate")
    bg:SetFrameLevel(pf:GetFrameLevel())
    bg:SetPoint("TOPLEFT")
    bg:SetSize(80, 55)
    bg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    bg:SetBackdropColor(0.05, 0.05, 0.05, 0.6)
    bg:SetBackdropBorderColor(0.4, 0.2, 0.6, 0.8)
    bg:Hide()
    pf.bg = bg

    -- Label
    local label = bg:CreateFontString(nil, "OVERLAY")
    label:SetFont(VB.config.font, 8, "OUTLINE")
    label:SetPoint("BOTTOM", bg, "TOP", 0, 1)
    label:SetText("|cFF9966FFPETS|r")
    pf.label = label

    -- Drag handle (visible when unlocked)
    local handle = CreateFrame("Frame", nil, bg, "BackdropTemplate")
    handle:SetHeight(14)
    handle:SetPoint("TOPLEFT", bg, "TOPLEFT", 0, 14)
    handle:SetPoint("TOPRIGHT", bg, "TOPRIGHT", 0, 14)
    handle:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    handle:SetBackdropColor(0.6, 0.4, 1.0, 0.7)
    handle:SetBackdropBorderColor(0.6, 0.4, 1.0, 0.9)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if not VB.config.locked then pf:StartMoving() end
    end)
    handle:SetScript("OnDragStop", function()
        pf:StopMovingOrSizing()
        local point, _, relPoint, x, y = pf:GetPoint()
        VB.config.petFramePosition = { point = point, relPoint = relPoint, x = x, y = y }
        VB:UpdatePetFrame()
    end)
    handle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cFF9966FFVoidBox|r Pets")
        GameTooltip:AddLine(VB.L["DRAG_TO_MOVE"], 1, 1, 1)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local handleText = handle:CreateFontString(nil, "OVERLAY")
    handleText:SetFont(VB.config.font, 8, "OUTLINE")
    handleText:SetPoint("CENTER")
    handleText:SetText("|cFF9966FFPETS|r")

    handle:SetShown(not VB.config.locked)
    pf.handle = handle

    -- Container for pet buttons
    local container = CreateFrame("Frame", nil, pf)
    container:SetAllPoints()
    pf.container = container

    pf:Hide()
    VB.frames.petFrame = pf
end

-- Background around the pet boxes on screen; hidden with the last one
local function FitPetBackground()
    local pf = VB.frames.petFrame
    if not pf or not pf._boxHeight then return end
    local top, bottom
    for _, button in pairs(VB.petButtons) do
        if button:IsShown() and button._vbOffset then
            top = math.max(top or button._vbOffset, button._vbOffset)
            bottom = math.min(bottom or button._vbOffset, button._vbOffset)
        end
    end
    pf.bg:SetShown(top ~= nil)
    if top then
        pf.bg:ClearAllPoints()
        pf.bg:SetPoint("TOPLEFT", pf, "TOPLEFT", 0, top)
        pf.bg:SetSize(pf._boxWidth, top - bottom + pf._boxHeight)
    end
end

-- One box per pet token, for good (see "Boxes during combat")
function VB:GetOrCreatePetButton(unit)
    local button = VB.petButtons[unit]
    if button then return button end
    VB.petButtonCount = VB.petButtonCount + 1
    button = VB:CreateUnitButton(unit, 2000 + VB.petButtonCount)
    -- Re-parent to pet container
    button:SetParent(VB.frames.petFrame.container)
    VB:RefreshButtonOnShow(button)
    button:HookScript("OnShow", FitPetBackground)
    button:HookScript("OnHide", FitPetBackground)
    VB.petButtons[unit] = button
    return button
end

-- Raid members worth a spare pet box. In a party everyone gets one.
local PET_CLASSES = { HUNTER = true, WARLOCK = true, DEATHKNIGHT = true, MAGE = true }

local function KeepsPet(unit)
    local ok, class = pcall(function() return select(2, UnitClass(unit)) end)
    if not ok or (issecretvalue and issecretvalue(class)) then return false end
    return class ~= nil and PET_CLASSES[class] == true
end

function VB:UpdatePetFrame()
    if InCombatLockdown() then
        VB.pendingUpdate = true
        VB:RefreshShownUnits()
        return
    end
    if not VB.frames.petFrame then
        VB:CreatePetFrame()
    end

    local pf = VB.frames.petFrame

    if not VB.config.showPetFrame then
        for _, button in pairs(VB.petButtons) do ParkButton(button) end
        ParkButton(pf)
        return
    end

    -- Pets there now, in their owners' order, then boxes for pets that may be
    -- summoned during combat
    local inRaid = VB.groupType == "raid"
    local pets, spare, seen = {}, {}, {}
    local function consider(unit, keepSpare)
        local petUnit = GetPetUnitToken(unit)
        if not petUnit or seen[petUnit] then return end
        if UnitIsThere(petUnit) then
            pets[#pets + 1] = petUnit
            seen[petUnit] = true
        elseif keepSpare then
            spare[#spare + 1] = petUnit
            seen[petUnit] = true
        end
    end
    for _, unit in ipairs(VB:GetUnitsFlat()) do
        consider(unit, not inRaid or KeepsPet(unit))
    end
    if not inRaid then
        for _, unit in ipairs(PARTY_UNITS) do consider(unit, true) end
    end

    local width, height = VB:GetFrameSize()
    local step = height + (VB.config.frameSpacing or 2)
    local rows = math.max(1, #pets)
    pf._boxWidth, pf._boxHeight = width, height
    pf:SetSize(width, rows * step - (VB.config.frameSpacing or 2))

    -- Spare boxes go below the pets, or above when the pet frame sits on top
    -- of the main frame: they must never appear over the group's boxes.
    local main = VB.frames.main
    local petBottom, mainTop = pf:GetBottom(), main and main:GetTop()
    local growUp = petBottom ~= nil and mainTop ~= nil and petBottom >= mainTop

    local function place(unit, offset, outsideRaid)
        local button = VB:GetOrCreatePetButton(unit)
        VB:ResizeUnitButton(button)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", pf.container, "TOPLEFT", 0, offset)
        button._vbOffset = offset
        VB:SetVisibility(button, UnitCondition(unit, outsideRaid))
        local shown = not outsideRaid and UnitIsThere(unit)
        button:SetShown(shown)
        VB:PrimeAuraContainers(button)
        if shown then VB:RefreshButtonUnit(button) end
        seen[unit] = true
    end

    for i, unit in ipairs(pets) do
        place(unit, -(i - 1) * step)
    end
    for i, unit in ipairs(spare) do
        -- With no pet out, the first spare box takes the empty frame itself
        local past = (#pets == 0) and i - 1 or i
        if past == 0 then
            place(unit, 0)
        else
            place(unit, growUp and past * step or -(rows - 1 + past) * step)
        end
    end
    -- Back from raid to party during combat, like the group's boxes
    if inRaid then
        for i, unit in ipairs(PARTY_UNITS) do
            place(GetPetUnitToken(unit), (growUp and 1 or -1) * (i - 1) * step, true)
        end
    end
    for unit, button in pairs(VB.petButtons) do
        if not seen[unit] then ParkButton(button) end
    end

    -- Lock state. Without a pet the frame is empty: let clicks through.
    pf:EnableMouse(not VB.config.locked and #pets > 0)
    if pf.handle then pf.handle:SetShown(not VB.config.locked) end

    -- Shown solo too: a hunter or warlock heals their pet while levelling.
    -- "Hide when solo" still hides it, with the rest.
    if VB.config.hideWhenSolo then
        VB:SetVisibility(pf, "[group] show; hide")
        pf:SetShown(VB.groupType ~= "solo")
    else
        VB:SetVisibility(pf, nil)
        pf:Show()
    end
    FitPetBackground()
end

-------------------------------------------------
-- Slash Commands
-------------------------------------------------
SLASH_VOIDBOX1 = "/vb"
SLASH_VOIDBOX2 = "/voidbox"
SlashCmdList["VOIDBOX"] = function(msg)
    local rawMsg = msg:trim()
    msg = msg:lower():trim()
    
    if msg == "lock" then
        VB.config.locked = true
        VB.frames.main:EnableMouse(false)
        if VB.frames.handle then VB.frames.handle:Hide() end
        if VB.frames.tankFrame then VB.frames.tankFrame:EnableMouse(false) end
        if VB.frames.tankFrame and VB.frames.tankFrame.handle then VB.frames.tankFrame.handle:Hide() end
        if VB.frames.petFrame then VB.frames.petFrame:EnableMouse(false) end
        if VB.frames.petFrame and VB.frames.petFrame.handle then VB.frames.petFrame.handle:Hide() end
        VB:Print(VB.L["FRAMES_LOCKED"])
        VB:UpdateTargetFrame()
    elseif msg == "unlock" then
        VB.config.locked = false
        VB.frames.main:EnableMouse(true)
        if VB.frames.handle then VB.frames.handle:Show() end
        if VB.frames.tankFrame then VB.frames.tankFrame:EnableMouse(true) end
        if VB.frames.tankFrame and VB.frames.tankFrame.handle then VB.frames.tankFrame.handle:Show() end
        if VB.frames.petFrame then VB.frames.petFrame:EnableMouse(true) end
        if VB.frames.petFrame and VB.frames.petFrame.handle then VB.frames.petFrame.handle:Show() end
        VB:Print(VB.L["FRAMES_UNLOCKED"])
        VB:UpdateTargetFrame()
    elseif msg == "reset" then
        VB.config.position = { point = "CENTER", x = 0, y = 0 }
        VB.frames.main:ClearAllPoints()
        VB.frames.main:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        VB:Print(VB.L["POS_RESET"])
    elseif msg == "config" or msg == "options" then
        VB:ShowConfig()
    elseif msg:find("^profile%s+") then
        local profileName = msg:match("^profile%s+(.+)")
        if profileName then
            profileName = profileName:trim()
            if VoidBoxDB.profiles[profileName] then
                VB:SwitchProfile(profileName)
            else
                VB:Print(VB.L["PROFILES"] .. ": " .. table.concat(VB:GetProfileList(), ", "))
            end
        end
    elseif msg == "profile" or msg == "profiles" then
        VB:Print(VB.L["ACTIVE_PROFILE"] .. ": |cFF9966FF" .. VB:GetActiveProfileName() .. "|r")
        VB:Print(VB.L["PROFILES"] .. ": " .. table.concat(VB:GetProfileList(), ", "))
    elseif msg == "debugtarget" then
        if VB.DebugTargetFrame then
            VB:DebugTargetFrame()
        else
            VB:Print("TargetFrame.lua is not loaded. Restart the game client to refresh the addon file list.")
        end
    elseif msg == "debugauras" or msg:find("^debugauras%s+") then
        -- Probe which aura enumeration actually yields data on this client.
        -- Defaults to a friendly unit VoidBox displays, since in combat the
        -- current target is almost always a hostile mob.
        local unit = msg:match("^debugauras%s+(%S+)")
        if not unit then
            for _, u in ipairs(VB:GetUnitsFlat()) do
                if UnitExists(u) and not UnitIsUnit(u, "player") then unit = u break end
            end
            unit = unit or "player"
        end

        VB:Print("=== Debug Auras (" .. unit .. ": " .. (UnitName(unit) or "?") .. ") ===")
        VB:Print("  player in combat: " .. tostring(InCombatLockdown())
            .. " - unit in combat: " .. tostring(UnitAffectingCombat(unit))
            .. " - ShouldAurasBeSecret: " .. tostring(VB:AurasAreSecret()))

        -- 1) GetUnitAuras per filter
        for _, f in ipairs({ "HELPFUL", "HELPFUL PLAYER", "HELPFUL RAID",
                             "HELPFUL RAID_IN_COMBAT", "HELPFUL RAID_IN_COMBAT PLAYER" }) do
            local rows = VB:GetAuras(unit, f)
            local first = rows[1]
            VB:Print(("  GetUnitAuras[%s] rows=%d readable=%s name=%s"):format(
                f, #rows, tostring(first and VB:AuraFieldsReadable(first)),
                tostring(first and select(2, pcall(function() return first.name end)))))
        end

        -- 2) Raw GetAuraDataByIndex: does the server-side filter make the call
        --    legal under secrecy while a bare HELPFUL raises?
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            for _, f in ipairs({ "HELPFUL", "HELPFUL RAID_IN_COMBAT PLAYER" }) do
                local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, 1, f)
                VB:Print(("  ByIndex[%s] ok=%s %s"):format(f, tostring(ok),
                    ok and ("got=" .. tostring(aura ~= nil)) or "(raised)"))
            end
        end

        -- 3) Slot-based enumeration, the other server-side path
        if C_UnitAuras and C_UnitAuras.GetAuraSlots then
            local ok, a, b = pcall(C_UnitAuras.GetAuraSlots, unit, "HELPFUL")
            VB:Print(("  GetAuraSlots ok=%s cont=%s firstSlot=%s"):format(
                tostring(ok), tostring(a), tostring(b)))
        end

        VB:Print("  known HoT names: " .. tostring(next(VB.healBuffNames) ~= nil))

        -- 4) Per-spell access. Aura secrecy is per spell, not global, so a
        --    targeted query may answer where enumeration is refused outright.
        local probeID = 774  -- Rejuvenation rank 1
        local probeName = VB:GetSpellName(probeID)
        if C_Secrets then
            local ok1, secret1 = pcall(C_Secrets.ShouldSpellAuraBeSecret, probeID)
            local ok2, level = pcall(C_Secrets.GetSpellAuraSecrecy, probeID)
            VB:Print(("  ShouldSpellAuraBeSecret(%d)=%s/%s  GetSpellAuraSecrecy=%s/%s"):format(
                probeID, tostring(ok1), tostring(secret1), tostring(ok2), tostring(level)))
        end
        if C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID then
            local ok, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, unit, probeID)
            VB:Print(("  GetUnitAuraBySpellID(%d) ok=%s %s"):format(probeID, tostring(ok),
                ok and ("got=" .. tostring(aura ~= nil)) or "(raised)"))
        end
        if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName and probeName then
            local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, probeName, "HELPFUL")
            VB:Print(("  GetAuraDataBySpellName(%s) ok=%s %s"):format(probeName, tostring(ok),
                ok and ("got=" .. tostring(aura ~= nil)) or "(raised)"))
        end
    elseif msg == "debugmouseover" then
        -- Reported bug: pressing a keyboard binding while hovering a party
        -- member heals the player (or the current target) instead. The
        -- fallback keyboard path (v1.10.1+, needed because secure snippets are
        -- dead on this build - see debugsnippets) casts via a macro:
        --   /cast [@mouseover,exists,nodead][] <spell>
        -- The trailing "[]" is an unconditional fallback: if the client's
        -- "mouseover" unit token never resolves to the hovered VoidBox frame,
        -- the cast silently falls through to the current target (or self,
        -- since HoTs are self-castable). A first pass (2026-09-21) showed
        -- UPDATE_MOUSEOVER_UNIT firing correctly, but only for the player's own
        -- frame (the only one hooked at the time) - inconclusive for other
        -- party members. This version watches three signals together:
        --   1. OnEnter/OnLeave on VoidBox's own frames (hooked once at frame
        --      creation in UnitFrames.lua now, not scanned here, so frames
        --      created after the toggle are covered too)
        --   2. UPDATE_MOUSEOVER_UNIT, the client's own "mouseover" token
        --   3. Ground truth: CombatLogGetCurrentEventInfo does not exist on
        --      this client, so instead of reading the combat log, a short
        --      delay after every player cast re-reads HELPFUL|PLAYER auras on
        --      every displayed unit and reports which one(s) now carry the
        --      spell just cast - i.e. who was actually healed
        VB._debugMouseover = not VB._debugMouseover
        VB:Print("Mouseover debug: " .. (VB._debugMouseover and "ON" or "OFF")
            .. " - hover a party/raid frame, then press a keyboard binding.")

        if VB._debugMouseover then
            if not VB._mouseoverProbeFrame then
                VB._mouseoverProbeFrame = CreateFrame("Frame")
                VB._mouseoverProbeFrame:SetScript("OnEvent", function(_, event, ...)
                    if event == "UPDATE_MOUSEOVER_UNIT" then
                        local exists = UnitExists("mouseover")
                        local name = exists and UnitName("mouseover") or nil
                        VB:Print(("  [event] UPDATE_MOUSEOVER_UNIT -> exists=%s name=%s"):format(
                            tostring(exists), tostring(name)))
                    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
                        local unit, _, spellID = ...
                        if unit ~= "player" or not VB._debugMouseover then return end
                        VB:Print("  [cast] player cast spellID=" .. tostring(spellID)
                            .. " - checking who has it in 0.3s...")
                        C_Timer.After(0.3, function()
                            local hits = {}
                            for _, u in ipairs(VB:GetUnitsFlat()) do
                                if UnitExists(u) then
                                    for _, aura in ipairs(VB:GetAuras(u, "HELPFUL PLAYER")) do
                                        local id = aura.spellId and VB:SafeSpellId(aura.spellId)
                                        if id == spellID then
                                            hits[#hits + 1] = (UnitName(u) or u) .. " (" .. u .. ")"
                                        end
                                    end
                                end
                            end
                            VB:Print("  [ground truth] spell is now on: "
                                .. (next(hits) and table.concat(hits, ", ") or "(nobody found - out of range of the scan, or already faded)"))
                        end)
                    end
                end)
            end
            VB:SafeRegisterEvent(VB._mouseoverProbeFrame, "UPDATE_MOUSEOVER_UNIT")
            VB:SafeRegisterEvent(VB._mouseoverProbeFrame, "UNIT_SPELLCAST_SUCCEEDED")
        else
            if VB._mouseoverProbeFrame then VB._mouseoverProbeFrame:UnregisterAllEvents() end
        end
    elseif msg == "debugwheel" then
        -- Scroll on a group member IN COMBAT with this on: the chat shows which
        -- @mouseover conditionals the secure macro engine sees as true, and
        -- whether the gate's action ran. Rebuilds the wheel gates, so out of
        -- combat only.
        if InCombatLockdown() then
            VB:Print(VB.L["CANNOT_BIND_COMBAT"])
            return
        end
        VB._debugWheel = not VB._debugWheel
        VB:Print("Wheel debug: " .. (VB._debugWheel and "ON" or "OFF")
            .. " - needs the wheel option enabled and a spell bound to the wheel.")
        VB:ApplyClickCastingsToAllFrames()
    elseif msg == "debugsnippets" then
        -- Repeat the startup execution probe and report the selected mode.
        -- A missing loadstring_untainted global does not imply broken snippets.
        VB:Print("=== Debug secure snippets ===")
        VB:Print("  loadstring_untainted global: " .. type(loadstring_untainted)
            .. " - in combat: " .. tostring(InCombatLockdown())
            .. " - VB.hasSecureSnippets: " .. tostring(VB.hasSecureSnippets))
        if InCombatLockdown() then
            VB:Print("  Run this out of combat.")
            return
        end

        -- 1) _onattributechanged: the snippet fires when an attribute is set
        local okF, f = pcall(CreateFrame, "Frame", nil, UIParent, "SecureHandlerAttributeTemplate")
        if okF and f then
            local okSet, errSet = pcall(f.SetAttribute, f, "_onattributechanged",
                [[ if name == "vbping" then self:SetAttribute("vbpong", value) end ]])
            local okPing, errPing = pcall(f.SetAttribute, f, "vbping", 42)
            VB:Print(("  _onattributechanged: set=%s ping=%s pong=%s %s"):format(
                tostring(okSet), tostring(okPing), tostring(f:GetAttribute("vbpong")),
                (not okSet and tostring(errSet)) or (not okPing and tostring(errPing)) or ""))
        else
            VB:Print("  SecureHandlerAttributeTemplate: " .. tostring(f))
        end

        -- 2) SecureHandlerExecute: run a snippet directly
        local okG, g = pcall(CreateFrame, "Frame", nil, UIParent, "SecureHandlerBaseTemplate")
        if okG and g and SecureHandlerExecute then
            local okE, errE = pcall(SecureHandlerExecute, g, [[ self:SetAttribute("vbexec", 7) ]])
            VB:Print(("  SecureHandlerExecute: ok=%s result=%s %s"):format(
                tostring(okE), tostring(g:GetAttribute("vbexec")), okE and "" or tostring(errE)))
        end

        -- Setting _onenter only stores text; compilation happens when a snippet
        -- runs, so only the two executions above say anything.
        VB:Print("  pong=42 and result=7 mean snippets compile and run here.")
    elseif msg == "spelllog" then
        VB:SpellLogToggle()
    elseif msg == "spellranks" or msg:find("^spellranks%s+") then
        VB:SpellLogRanks(msg:match("^spellranks%s+(.+)$"))
    elseif msg == "healdebug" then
        VB:HealDebug()
    elseif msg == "auratest" or msg:find("^auratest%s+") then
        VB:AuraTest(rawMsg:match("^%S+%s+(.+)$"))
    elseif msg == "spec" then
        VB:PrintTalentSpec()
    elseif msg == "auradebug" then
        VB:ScreenAuraDebug()
    elseif msg == "templatecheck" then
        VB:TemplateCheck()
    elseif msg == "cursor" then
        -- Type it while holding a spell: what the game hands a drop zone
        VB:Print("Cursor: " .. VB:DescribeCursor())
    elseif msg == "dispeldebug" then
        VB:DispelDebug()
    elseif msg == "rezdebug" then
        VB:SpellLogRez()
    elseif msg == "debugcontainer" then
        -- Can this client do AuraContainers? They are the sanctioned way to show
        -- auras without reading them: the client tracks, filters and renders,
        -- the addon only styles. Nothing secret crosses into Lua.
        VB:Print("=== Debug AuraContainer ===")
        VB:Print("  C_AuraContainerUtil: " .. tostring(C_AuraContainerUtil ~= nil))
        if C_XMLUtil and C_XMLUtil.GetTemplateInfo then
            local ok, info = pcall(C_XMLUtil.GetTemplateInfo, "CustomAuraContainerTemplate")
            VB:Print("  CustomAuraContainerTemplate: " .. tostring(ok and info ~= nil))
        end

        local ok, container = pcall(CreateFrame, "AuraContainer", nil, UIParent,
                                    "CustomAuraContainerTemplate")
        VB:Print("  CreateFrame(AuraContainer) ok=" .. tostring(ok)
            .. " got=" .. tostring(ok and container ~= nil))
        if not ok then
            VB:Print("  -> " .. tostring(container))
            return
        end
        if not container then return end

        local methods = {}
        for _, m in ipairs({ "SetUnit", "AddAuraGroup", "AddAuraSlot", "SetEnabled",
                             "UpdateAllAuras", "GetAuraGroupFrameCount",
                             "GetAuraGroupFrame", "SetFlowLayoutAxis",
                             "SetAuraGroupMaxFrameCount", "SetAuraGroupCandidateFilters",
                             "SetFlowLayoutAnchorPoint" }) do
            if type(container[m]) == "function" then methods[#methods + 1] = m end
        end
        VB:Print("  methods: " .. (#methods > 0 and table.concat(methods, ", ") or "(none)"))

        -- Live test against a grouped ally
        local unit
        for _, u in ipairs(VB:GetUnitsFlat()) do
            if UnitExists(u) and not UnitIsUnit(u, "player") then unit = u break end
        end
        unit = unit or "player"

        local okU = pcall(container.SetUnit, container, unit)
        local okG = pcall(container.AddAuraGroup, container, "vbProbe", "HELPFUL|PLAYER",
                          { maxFrameCount = 4 })
        pcall(container.UpdateAllAuras, container)
        local okC, count = pcall(container.GetAuraGroupFrameCount, container, "vbProbe")

        VB:Print(("  unit=%s SetUnit=%s AddAuraGroup=%s"):format(unit, tostring(okU), tostring(okG)))
        VB:Print(("  in combat=%s secret=%s -> HELPFUL||PLAYER frames=%s"):format(
            tostring(InCombatLockdown()), tostring(VB:AurasAreSecret()),
            okC and tostring(count) or "(raised)"))

        -- Tear the probe down: it is parented to UIParent and unpositioned, so
        -- leaving it enabled scatters live aura icons across the screen.
        pcall(container.SetEnabled, container, false)
        pcall(container.SetUnit, container, nil)
        container:Hide()
    elseif msg == "debugrole" then
        VB:Print("=== Debug Role Icons ===")
        local units = VB:GetUnitsFlat()
        for _, unit in ipairs(units) do
            if UnitExists(unit) then
                local name = UnitName(unit) or "?"
                local role = UnitGroupRolesAssigned(unit) or "NONE"
                local specRole = "N/A"
                if UnitIsUnit(unit, "player") then
                    specRole = VB:GetPlayerSpecRole() or "N/A"
                end
                local btn = VB.unitButtons[unit]
                local iconShown = btn and btn.roleIcon and btn.roleIcon:IsShown() or false
                local iconTex = btn and btn.roleIcon and btn.roleIcon:GetTexture() or "nil"
                local iconAlpha = btn and btn.roleIcon and btn.roleIcon:GetAlpha() or 0
                VB:Print("  " .. name .. " (" .. unit .. "): role=" .. role .. " specRole=" .. specRole .. " shown=" .. tostring(iconShown) .. " tex=" .. tostring(iconTex) .. " alpha=" .. tostring(iconAlpha))
            end
        end
    elseif msg == "debughealth" then
        VB:Print("=== Debug Health Values ===")
        local units = VB:GetUnitsFlat()
        for _, unit in ipairs(units) do
            if UnitExists(unit) then
                local name = UnitName(unit) or "?"
                VB:Print("--- " .. name .. " (" .. unit .. ") ---")
                
                -- format %d (known to work for display)
                local ok1, s1 = pcall(function()
                    return "h=" .. string.format("%d", UnitHealth(unit)) .. " m=" .. string.format("%d", UnitHealthMax(unit))
                end)
                VB:Print("  format: " .. (ok1 and s1 or "FAIL"))
                
                -- UnitHealthPercent exists?
                VB:Print("  UnitHealthPercent exists: " .. tostring(UnitHealthPercent ~= nil))
                
                -- UnitHealthPercent with different formats
                local ok2, s2 = pcall(function()
                    local pct = UnitHealthPercent(unit)
                    return "type=" .. type(pct) 
                        .. " %%d=" .. string.format("%d", pct)
                        .. " %%.0f=" .. string.format("%.0f", pct)
                        .. " %%.2f=" .. string.format("%.2f", pct)
                        .. " %%.4f=" .. string.format("%.4f", pct)
                        .. " %%f=" .. string.format("%f", pct)
                end)
                VB:Print("  UnitHealthPercent: " .. (ok2 and s2 or "FAIL: " .. tostring(s2)))
                
                -- UnitHealthPercent formatted as integer %
                local ok3, s3 = pcall(function()
                    return string.format("%.0f", UnitHealthPercent(unit)) .. "%"
                end)
                VB:Print("  PCT = " .. (ok3 and s3 or "FAIL: " .. tostring(s3)))
            end
        end
    elseif msg == "minimap" then
        if VB.IsMinimapButtonShown then
            local shown = VB:IsMinimapButtonShown()
            VB:SetMinimapButtonShown(not shown)
            VB:Print(not shown and VB.L["MINIMAP_SHOWN"] or VB.L["MINIMAP_HIDDEN"])
        end
    elseif msg == "debug" then
        VB.config.debug = not VB.config.debug
        VB:Print("Debug: " .. (VB.config.debug and "ON" or "OFF"))
        if VB.config.debug then
            VB:Print("  Group type: " .. tostring(VB.groupType))
            VB:Print("  Units: " .. #VB:GetUnitsFlat())
            local count = 0
            for _ in pairs(VB.unitButtons) do count = count + 1 end
            VB:Print("  Buttons created: " .. count)
            VB:Print("  Click castings: " .. #VB.clickCastings)
            VB:Print("  Main frame: " .. (VB.frames.main and "exists" or "nil"))
            VB:Print("  Container: " .. (VB.frames.container and "exists" or "nil"))
            if VB.frames.main then
                local w, h = VB.frames.main:GetSize()
                VB:Print("  Frame size: " .. math.floor(w) .. "x" .. math.floor(h))
                VB:Print("  Frame shown: " .. tostring(VB.frames.main:IsShown()))
            end
        end
    else
        VB:Print(VB.L["COMMANDS"])
        VB:Print("  /vb config - " .. VB.L["CONFIG_OPEN"])
        VB:Print("  /vb lock - " .. VB.L["LOCK"])
        VB:Print("  /vb unlock - " .. VB.L["UNLOCK"])
        VB:Print("  /vb reset - " .. VB.L["RESET_POS"])
        VB:Print("  /vb minimap - " .. VB.L["MINIMAP_TOGGLE"])
    end
end
