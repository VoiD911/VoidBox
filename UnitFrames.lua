--[[
    VoidBox - Unit Frames Module
    Création des frames sécurisés pour le click-casting (compatible 12.0+)
    
    Layout at 100% scale (base 80x55):
      Row 1 (11px): [RoleIcon] Name (left) + Health % (right)
      Row 2 (20px): Debuff icons (HARMFUL, max 5) + stacks
      Row 3 (12px): HOT/shield icons from PLAYER only (max 5) + other healer indicator
      Row 4 (4px):  Power bar (mana, rage, etc.)
      Padding: remaining pixels distributed as gaps
    
    Scaling: scaleW% and scaleH% multiply the base dimensions.
    All internal sizes (fonts, icons, power bar) scale with scaleH.
]]

local addonName, VB = ...

-- Base dimensions at 100%
local BASE_WIDTH = 80
local BASE_HEIGHT = 55

-- Dispel highlight: ColorCurve mapping dispel type IDs to colors
-- Dispel type IDs per Wowhead: 0=none, 1=Magic, 2=Curse, 3=Disease, 4=Poison, 9=Enrage
-- Dynamic: rebuilt per class/spec so only types the player can dispel show visible colors
local dispelColorCurve

-- Dispel colors (visible)
local DISPEL_COLORS = {
    [1] = CreateColor(0.2, 0.6, 1, 1),   -- Magic (blue)
    [2] = CreateColor(0.6, 0.2, 1, 1),   -- Curse (purple)
    [3] = CreateColor(0.6, 0.4, 0, 1),   -- Disease (brown)
    [4] = CreateColor(0, 0.6, 0.1, 1),   -- Poison (green)
    [9] = CreateColor(1, 0.2, 0, 1),     -- Enrage (red-orange)
}
local DISPEL_TRANSPARENT = CreateColor(0, 0, 0, 0)

-- Class/spec dispel capabilities for WoW 12.0 (Midnight)
-- Key = class, Value = { default = {typeIDs}, [specID] = {typeIDs} }
-- Magic dispel is spec-restricted for most healers
local CLASS_DISPEL_TYPES = {
    PRIEST      = { default = {1, 3} },                          -- Magic + Disease (all specs)
    DRUID       = { default = {2, 4}, [105] = {1, 2, 4} },      -- Curse+Poison; Resto adds Magic
    PALADIN     = { default = {3, 4}, [65] = {1, 3, 4} },       -- Disease+Poison; Holy adds Magic
    SHAMAN      = { default = {2}, [264] = {1, 2} },             -- Curse; Resto adds Magic
    MONK        = { default = {3, 4}, [270] = {1, 3, 4} },      -- Disease+Poison; Mistweaver adds Magic
    EVOKER      = { default = {4}, [1468] = {1, 4} },            -- Poison; Preservation adds Magic
    MAGE        = { default = {2} },                              -- Curse only
    WARLOCK     = { default = {} },                               -- No friendly dispel
    WARRIOR     = { default = {} },
    ROGUE       = { default = {} },
    DEATHKNIGHT = { default = {} },
    DEMONHUNTER = { default = {} },
    HUNTER      = { default = {} },
}

-- Build (or rebuild) the dispelColorCurve based on current class + spec
-- Types the player CAN dispel → visible color; others → transparent (alpha=0)
-- Step curve: must explicitly map ALL known IDs to avoid fallback to nearest lower point
function VB:BuildDispelColorCurve()
    local classData = CLASS_DISPEL_TYPES[VB.playerClass]
    local canDispel = VB:GetForeverDispelTypes()

    if canDispel then
        -- Forever: Vanilla has no specs, dispel schools come from known spells
    elseif classData then
        canDispel = {}
        -- Start with default types for the class
        for _, id in ipairs(classData.default) do
            canDispel[id] = true
        end

        -- Override with spec-specific if available
        if VB.playerSpecID and classData[VB.playerSpecID] then
            canDispel = {}
            for _, id in ipairs(classData[VB.playerSpecID]) do
                canDispel[id] = true
            end
        end
    else
        canDispel = {}
    end

    -- Same allow-list, in the shape AuraButton:AddDispelTypeTexture wants:
    -- dispellable types get their colour, everything else stays transparent.
    VB.dispelColorMap = {}
    for id, color in pairs(DISPEL_COLORS) do
        VB.dispelColorMap[id] = canDispel[id] and color or DISPEL_TRANSPARENT
    end

    if not C_CurveUtil or not C_CurveUtil.CreateColorCurve then return end

    dispelColorCurve = C_CurveUtil.CreateColorCurve()
    dispelColorCurve:SetType(Enum.LuaCurveType.Step)

    -- Must map ALL known IDs explicitly (Step curve falls back to nearest lower)
    local allIDs = {0, 1, 2, 3, 4, 9}
    for _, id in ipairs(allIDs) do
        if id == 0 then
            dispelColorCurve:AddPoint(0, DISPEL_TRANSPARENT)
        elseif canDispel[id] then
            dispelColorCurve:AddPoint(id, DISPEL_COLORS[id])
        else
            dispelColorCurve:AddPoint(id, DISPEL_TRANSPARENT)
        end
    end

    VB:Debug("Dispel curve rebuilt for " .. (VB.playerClass or "?") .. " spec " .. tostring(VB.playerSpecID))
end

-- Re-render the name and HP% text of every frame (display toggles)
function VB:RefreshFrameTexts()
    for _, group in ipairs({ VB.unitButtons, VB.tankButtons, VB.petButtons, VB.targetButtons }) do
        for _, button in pairs(group) do
            VB:UpdateName(button)
            VB:UpdateHealthBar(button)
        end
    end
end

-- Base layout sizes at 100% (total = 11+2+20+1+12+1+4+2+2 = 55)
local BASE_ROW1_FONT = 10
local BASE_DEBUFF_SIZE = 18   -- what the old 1/3-height cap actually displayed
local BASE_BUFF_SIZE = 12
local BASE_POWERBAR_H = 4

local MAX_DEBUFF_ICONS = 4
local MAX_BUFF_ICONS = 4
local AURA_ICON_SPACING = 1

-- Compute scaled dimensions from config
local function GetScaledSizes()
    local sw = (VB.config.scaleWidth or 100) / 100
    local sh = (VB.config.scaleHeight or 100) / 100
    local baseFrameH = math.floor(BASE_HEIGHT * sh)
    -- Icon sizes are taken as set. They used to be capped at a third of the
    -- frame height (18px at 100%), so any slider value above that did nothing;
    -- the frame now grows instead, like it does for a taller mana bar.
    local debuffSize = math.max(6, VB.config.debuffIconSize or BASE_DEBUFF_SIZE)
    local buffSize = math.max(6, VB.config.buffIconSize or BASE_BUFF_SIZE)
    local row1Font = math.max(7, math.floor(BASE_ROW1_FONT * sh))

    -- Mana bar height (Options slider). A taller bar grows the frame rather
    -- than eating into the health bar: the aura rows are laid out from the
    -- top of the health bar and the HoT row would otherwise overflow onto the
    -- mana bar. At the default height nothing changes.
    local defaultPowerH = math.max(2, math.floor(BASE_POWERBAR_H * sh))
    local powerBarH = math.max(2, math.floor((VB.config.powerBarHeight or BASE_POWERBAR_H) * sh))
    local frameH = baseFrameH
    if VB.config.showPowerBar then
        frameH = frameH + math.max(0, powerBarH - defaultPowerH)
    end

    -- Height the three rows need inside the health bar: 1px top border, row 1
    -- (name/health), 2px gap, debuff row, 1px gap, HoT row, 1px margin, then
    -- the mana bar area below the health bar (same insets as CreateUnitButton).
    local bottomInset = VB.config.showPowerBar and (powerBarH + 2) or 1
    local needed = 1 + (row1Font + 2) + 2 + debuffSize + 1 + buffSize + 1 + bottomInset
    frameH = math.max(frameH, needed)

    return {
        frameW     = math.floor(BASE_WIDTH * sw),
        frameH     = frameH,
        row1Font   = row1Font,
        debuffSize = debuffSize,
        buffSize   = buffSize,
        powerBarH  = powerBarH,
    }
end

-- Frame size for the grid layouts in Core, so they agree with the buttons
-- (the mana bar slider can make frames taller than the base 55px).
function VB:GetFrameSize()
    local S = GetScaledSizes()
    return S.frameW, S.frameH
end

-------------------------------------------------
-- Unit Button Pool
-------------------------------------------------
local buttonCount = 0

-- One box per unit token, for good (see "Boxes during combat" in Core.lua)
function VB:GetOrCreateUnitButton(unit)
    local button = VB.unitButtons[unit]
    if button then return button end
    buttonCount = buttonCount + 1
    button = VB:CreateUnitButton(unit, buttonCount)
    VB:RefreshButtonOnShow(button)
    VB.unitButtons[unit] = button
    return button
end

-- Redraw a box for whoever is behind its unit token now. Nothing here is
-- protected, so it also runs in combat. The aura rows are only rebuilt when the
-- unit really changed (or cannot be told): rebuilding makes the icons flicker.
function VB:RefreshButtonUnit(button, forceAuras)
    local unit = button.unit
    if not unit or not VB:SafeBool(UnitExists(unit)) then return end
    local ok, guid = pcall(UnitGUID, unit)
    -- Secret check first: comparing a secret value, even to nil, raises
    if not ok or (issecretvalue and issecretvalue(guid)) then guid = nil end
    local rebuild = forceAuras or guid == nil or guid ~= button._vbGUID
    button._vbGUID = guid
    VB:UpdateUnitButton(button)
    VB:UpdateThreat(button)
    if rebuild then
        for _, key in ipairs({ "debuffContainer", "buffContainer", "dispelRing" }) do
            local container = button[key]
            if container then pcall(container.UpdateAllAuras, container) end
        end
    end
end

-- The client shows boxes by itself (state drivers): draw them at that moment
function VB:RefreshButtonOnShow(button)
    button:HookScript("OnShow", function(self) VB:RefreshButtonUnit(self, true) end)
end

-------------------------------------------------
-- Create aura icon frames
-------------------------------------------------
local function CreateAuraIcons(parent, count, iconSize)
    local icons = {}
    for i = 1, count do
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(iconSize, iconSize)
        f._iconSize = iconSize
        local tex = f:CreateTexture(nil, "OVERLAY", nil, 6)
        tex:SetAllPoints()
        f.icon = tex

        -- Stack badge: dark bg overlapping bottom-right
        local badgeSize = math.max(9, math.floor(iconSize * 0.55))
        local badge = CreateFrame("Frame", nil, f, "BackdropTemplate")
        badge:SetSize(badgeSize, badgeSize)
        badge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        badge:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        badge:SetBackdropColor(0, 0, 0, 0.85)
        badge:SetBackdropBorderColor(0, 0, 0, 1)
        badge:SetFrameLevel(f:GetFrameLevel() + 2)
        badge:Hide()
        f.badge = badge

        local stkFont = math.max(7, math.floor(iconSize * 0.45))
        local stk = badge:CreateFontString(nil, "OVERLAY")
        stk:SetFont(VB.config.font, stkFont, "OUTLINE")
        stk:SetPoint("CENTER", badge, "CENTER", 0, 0)
        stk:SetTextColor(1, 0.85, 0)
        f.stacks = stk

        -- Cooldown sweep overlay
        local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
        cd:SetAllPoints()
        cd:SetDrawEdge(false)
        cd:SetDrawBling(false)
        cd:SetHideCountdownNumbers(true)
        cd:SetReverse(true)
        f.cooldown = cd

        f:Hide()
        icons[i] = f
    end
    return icons
end

-------------------------------------------------
-- Create Unit Button
-------------------------------------------------
function VB:CreateUnitButton(unit, index)
    local S = GetScaledSizes()

    local button = CreateFrame("Button", "VoidBoxButton"..index, VB.frames.container,
        "SecureUnitButtonTemplate,SecureHandlerEnterLeaveTemplate,BackdropTemplate")
    button:SetSize(S.frameW, S.frameH)
    button.unit = unit
    button:SetAttribute("unit", unit)
    button:SetAttribute("toggleForVehicle", true)
    button:RegisterForClicks("AnyUp")
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    button:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
    button:SetBackdropBorderColor(0, 0, 0, 1)

    -- Always attached (cheap runtime check), so /vb debugmouseover covers
    -- frames created after the toggle - a scan done only at toggle time missed
    -- frames for group members who joined afterwards.
    button:HookScript("OnEnter", function(self)
        if not VB._debugMouseover then return end
        local top = GetMouseFoci and GetMouseFoci()[1]
        VB:Print(("  [enter] %s unit=%s topFrame=%s"):format(
            self:GetName() or "?", tostring(self.unit), tostring(top and top:GetName())))
    end)
    button:HookScript("OnLeave", function(self)
        if not VB._debugMouseover then return end
        VB:Print(("  [leave] %s unit=%s"):format(self:GetName() or "?", tostring(self.unit)))
    end)

    local powerBarH = VB.config.showPowerBar and (S.powerBarH + 2) or 1
    local row1H = S.row1Font + 2

    -- Health bar (fills button minus power bar)
    local healthBar = VB:CreateHealthBar(button)
    healthBar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    healthBar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, powerBarH)
    button.healthBar = healthBar

    -- Power bar
    if VB.config.showPowerBar then
        local powerBar = VB:CreatePowerBar(button)
        powerBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
        powerBar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
        powerBar:SetHeight(S.powerBarH)
        button.powerBar = powerBar
    end

    -- === Row 1: Role icon + Name (left) + Health % (right) ===
    local roleIcon = healthBar:CreateTexture(nil, "OVERLAY", nil, 7)
    roleIcon:SetSize(S.row1Font, S.row1Font)
    roleIcon:SetPoint("TOPLEFT", healthBar, "TOPLEFT", 2, -1)
    roleIcon:Hide()
    button.roleIcon = roleIcon

    local healthText = healthBar:CreateFontString(nil, "OVERLAY")
    healthText:SetFont(VB.config.font, S.row1Font, "OUTLINE")
    healthText:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT", -2, -1)
    healthText:SetHeight(row1H)
    healthText:SetJustifyH("RIGHT")
    healthText:SetJustifyV("TOP")
    healthText:SetTextColor(0.9, 0.9, 0.9)
    healthText:SetWordWrap(false)
    button.healthText = healthText

    local nameText = healthBar:CreateFontString(nil, "OVERLAY")
    nameText:SetFont(VB.config.font, S.row1Font, "OUTLINE")
    nameText:SetPoint("TOPLEFT", roleIcon, "TOPRIGHT", 1, 0)
    nameText:SetPoint("RIGHT", healthText, "LEFT", -2, 0)
    nameText:SetHeight(row1H)
    nameText:SetJustifyH("LEFT")
    nameText:SetJustifyV("TOP")
    nameText:SetTextColor(1, 1, 1)
    nameText:SetWordWrap(false)
    button.nameText = nameText

    -- Status icon (dead, offline)
    local statusIcon = healthBar:CreateTexture(nil, "OVERLAY", nil, 7)
    statusIcon:SetSize(16, 16)
    statusIcon:SetPoint("CENTER", healthBar, "CENTER", 0, 0)
    statusIcon:Hide()
    button.statusIcon = statusIcon

    -- === Rows 2 & 3: debuffs and HoTs ===
    -- Native AuraContainers when the client has them: the client tracks and
    -- renders, so the rows survive combat secrecy. Otherwise the Lua icon pool.
    local row2Top = row1H + 2
    button._row2Top = row2Top
    local row3Top = row2Top + S.debuffSize + 1
    button._row3Top = row3Top

    if not VB:SetupButtonAuraContainers(button, S, MAX_DEBUFF_ICONS, MAX_BUFF_ICONS) then
        button.debuffIcons = CreateAuraIcons(healthBar, MAX_DEBUFF_ICONS, S.debuffSize)
        button.buffIcons = CreateAuraIcons(healthBar, MAX_BUFF_ICONS, S.buffSize)
    end

    -- "Others healing" indicator: small + icon bottom-right of healthBar
    local othersIndicator = healthBar:CreateFontString(nil, "OVERLAY")
    othersIndicator:SetFont(VB.config.font, math.max(7, S.buffSize - 2), "OUTLINE")
    othersIndicator:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", -1, 1)
    othersIndicator:SetTextColor(0.5, 1, 0.5, 0.8)
    othersIndicator:SetText("")
    button.othersIndicator = othersIndicator

    -- Highlight
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.1)

    button.inRange = true
    VB:RegisterUnitButtonEvents(button)
    VB:ApplyClickCastings(button)
    VB:UpdateUnitButton(button)
    return button
end

-------------------------------------------------
-- Resize an existing button to match current scale
-- Called from UpdateAllFrames when scale changes
-------------------------------------------------
function VB:ResizeUnitButton(button)
    local S = GetScaledSizes()
    local powerBarH = VB.config.showPowerBar and (S.powerBarH + 2) or 1
    local row1H = S.row1Font + 2

    -- Resize button
    button:SetSize(S.frameW, S.frameH)

    -- Resize health bar anchors (already anchored to button edges, just update bottom)
    button.healthBar:ClearAllPoints()
    button.healthBar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    button.healthBar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, powerBarH)

    -- Power bar
    if button.powerBar then
        button.powerBar:ClearAllPoints()
        button.powerBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
        button.powerBar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
        button.powerBar:SetHeight(S.powerBarH)
    end

    -- Row 1: role icon
    button.roleIcon:SetSize(S.row1Font, S.row1Font)

    -- Row 1: fonts
    button.healthText:SetFont(VB.config.font, S.row1Font, "OUTLINE")
    button.healthText:SetHeight(row1H)
    button.nameText:SetFont(VB.config.font, S.row1Font, "OUTLINE")
    button.nameText:SetHeight(row1H)

    -- Row 2: debuff icons (positions set dynamically in UpdateAuras)
    local row2Top = row1H + 2
    button._row2Top = row2Top
    for i, f in ipairs(button.debuffIcons or {}) do
        f:SetSize(S.debuffSize, S.debuffSize)
        f._iconSize = S.debuffSize
        if f.badge then
            local badgeSize = math.max(9, math.floor(S.debuffSize * 0.55))
            f.badge:SetSize(badgeSize, badgeSize)
            local stkFont = math.max(7, math.floor(S.debuffSize * 0.45))
            f.stacks:SetFont(VB.config.font, stkFont, "OUTLINE")
        end
    end

    -- Row 3: buff/HOT icons (positions set dynamically in UpdateAuras)
    local row3Top = row2Top + S.debuffSize + 1
    button._row3Top = row3Top
    VB:AnchorAuraContainers(button, S)
    for i, f in ipairs(button.buffIcons or {}) do
        f:SetSize(S.buffSize, S.buffSize)
        f._iconSize = S.buffSize
        if f.badge then
            local badgeSize = math.max(9, math.floor(S.buffSize * 0.55))
            f.badge:SetSize(badgeSize, badgeSize)
            local stkFont = math.max(7, math.floor(S.buffSize * 0.45))
            f.stacks:SetFont(VB.config.font, stkFont, "OUTLINE")
        end
    end

    -- Others indicator
    if button.othersIndicator then
        button.othersIndicator:SetFont(VB.config.font, math.max(7, S.buffSize - 2), "OUTLINE")
    end
end

-------------------------------------------------
-- Events
-------------------------------------------------
local UNIT_BUTTON_EVENTS = {
    "UNIT_HEALTH",
    "UNIT_MAXHEALTH",
    "UNIT_POWER_UPDATE",
    "UNIT_MAXPOWER",
    "UNIT_AURA",
    "UNIT_NAME_UPDATE",
    "UNIT_CONNECTION",
    "PLAYER_FLAGS_CHANGED",
    "UNIT_THREAT_SITUATION_UPDATE",
    "UNIT_ABSORB_AMOUNT_CHANGED",
    "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
    "UNIT_HEAL_PREDICTION",
    "READY_CHECK",
    "READY_CHECK_CONFIRM",
    "READY_CHECK_FINISHED",
    "INCOMING_RESURRECT_CHANGED",
}

function VB:RegisterUnitButtonEvents(button)
    -- Forever does not implement every Midnight unit event; registering one it
    -- does not know raises, so each is filtered through SafeRegisterEvent.
    for _, event in ipairs(UNIT_BUTTON_EVENTS) do
        VB:SafeRegisterEvent(button, event)
    end
    button.rangeCheckTimer = 0

    button:SetScript("OnEvent", function(self, event, ...)
        local unit = ...
        if unit and unit ~= self.unit then return end
        if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
            VB:UpdateHealthBar(self)
        elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" then
            VB:UpdatePowerBar(self)
        elseif event == "UNIT_AURA" then
            VB:UpdateAuras(self)
            VB:UpdateStatus(self)
        elseif event == "UNIT_NAME_UPDATE" then
            VB:UpdateName(self)
        elseif event == "UNIT_CONNECTION" then
            VB:UpdateStatus(self)
        elseif event == "PLAYER_FLAGS_CHANGED" then
            VB:UpdateStatus(self)
        elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
            VB:UpdateThreat(self)
        elseif event == "UNIT_ABSORB_AMOUNT_CHANGED" or event == "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" or event == "UNIT_HEAL_PREDICTION" then
            VB:UpdateHealPrediction(self)
        elseif event == "READY_CHECK" or event == "READY_CHECK_CONFIRM" or event == "READY_CHECK_FINISHED" then
            VB:UpdateReadyCheck(self)
        elseif event == "INCOMING_RESURRECT_CHANGED" then
            VB:UpdateResurrect(self)
        end
    end)

    button:SetScript("OnUpdate", function(self, elapsed)
        self.rangeCheckTimer = self.rangeCheckTimer + elapsed
        if self.rangeCheckTimer >= 0.2 then
            self.rangeCheckTimer = 0
            VB:UpdateRange(self)
        end
    end)

    button:HookScript("OnEnter", function(self)
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetUnit(self.unit)
        if VB.config.showTooltipBindings ~= false and VB.clickCastings and #VB.clickCastings > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(VB.L["TOOLTIP_BINDINGS_HEADER"])
            for _, binding in ipairs(VB.clickCastings) do
                GameTooltip:AddDoubleLine(VB:GetBindingDisplayText(binding), VB:GetActionDisplayText(binding))
            end
        end
        GameTooltip:Show()
    end)
    button:HookScript("OnLeave", function(self) GameTooltip:Hide() end)

    -- Auto-target on click-cast (HealBot style)
    -- PostClick cannot call TargetUnit (protected). Instead handled via macro wrapping in ApplyClickCastings.
    
end

-------------------------------------------------
-- Update Functions
-------------------------------------------------
function VB:UpdateUnitButton(button)
    if not button or not button.unit then return end
    VB:UpdateName(button)
    VB:UpdateHealthBar(button)
    VB:UpdatePowerBar(button)
    VB:UpdateStatus(button)
    VB:UpdateRole(button)
    VB:UpdateAuras(button)
    VB:UpdateRange(button)
end

function VB:UpdateName(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) or VB.config.showName == false then
        button.nameText:SetText("")
        return
    end
    local name = UnitName(unit)
    -- Names of hostile units are secret in dungeons: they cannot be measured
    -- or cut, only handed to SetText. The name text is anchored between the
    -- role icon and the health text with word wrap off, so it clips by itself.
    if name and issecretvalue and issecretvalue(name) then
        button.nameText:SetText(name)
        return
    end
    if name then
        local S = GetScaledSizes()
        local iconWidth = button.roleIcon:IsShown() and (S.row1Font + 3) or 0
        -- Reserve room for "100%" only when HP% is shown; otherwise the name
        -- gets that space and is truncated less
        local pctWidth = (VB.config.showHealth ~= false) and (S.row1Font * 3) or 0
        local availWidth = S.frameW - 6 - iconWidth - pctWidth
        local charWidth = math.max(4, math.floor(S.row1Font * 0.65))
        local maxChars = math.floor(availWidth / charWidth)
        if maxChars < 3 then maxChars = 3 end
        if #name > maxChars then
            name = name:sub(1, maxChars) .. ".."
        end
        button.nameText:SetText(name)
    end
end

function VB:UpdateStatus(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end
    local statusIcon = button.statusIcon
    local healthBar = button.healthBar
    if VB:BoolOr(UnitIsDeadOrGhost, unit, false) then
        statusIcon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        statusIcon:Show()
        healthBar:SetStatusBarColor(0.3, 0.3, 0.3)
    elseif not VB:BoolOr(UnitIsConnected, unit, true) then
        statusIcon:SetTexture("Interface\\CharacterFrame\\Disconnect-Icon")
        statusIcon:Show()
        healthBar:SetStatusBarColor(0.3, 0.3, 0.3)
    elseif VB.config.showEatDrink ~= false and VB:GetEatDrinkIcon(unit) then
        statusIcon:SetTexture(VB:GetEatDrinkIcon(unit))
        statusIcon:Show()
    else
        statusIcon:Hide()
    end
end

-- Food / drink buffs share one localized name per kind on every client
-- (checked on Wowhead 2026-09-30 for Forever, TBC and Retail):
--   433 Food ("Nourriture"), 430 Drink ("Boisson"),
--   167152 Refreshment ("Rafraîchissement", Forever and Retail only).
-- Names are resolved from these IDs so the client's own language is used.
local EAT_DRINK_IDS = { 430, 433, 167152 }
local eatDrinkNames

local function GetEatDrinkNames()
    if eatDrinkNames then return eatDrinkNames end
    local list = {}
    for _, id in ipairs(EAT_DRINK_IDS) do
        local name = VB:GetSpellName(id)
        if name then list[#list + 1] = { name = name, icon = VB:GetSpellIcon(id) } end
    end
    -- Spell data may not be loaded yet at login: only cache a real answer
    if #list > 0 then eatDrinkNames = list end
    return list
end

-- Icon of the food/drink buff on unit, or nil. Eating and drinking happen out
-- of combat, when auras are readable; while they are secret the lookup is
-- refused or returns a secret, and nothing is shown.
function VB:GetEatDrinkIcon(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return nil end
    for _, entry in ipairs(GetEatDrinkNames()) do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, entry.name, "HELPFUL")
        -- Secret check first: comparing a secret value, even to nil, raises
        if ok and not (issecretvalue and issecretvalue(aura)) and aura ~= nil then
            local icon = entry.icon
            pcall(function()
                if not (issecretvalue and issecretvalue(aura.icon)) and aura.icon then icon = aura.icon end
            end)
            return icon or 134062
        end
    end
    return nil
end

local roleAtlasNames = {
    TANK    = "roleicon-tank",
    HEALER  = "roleicon-healer",
    DAMAGER = "roleicon-dps",
}

function VB:UpdateRole(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end
    local roleIcon = button.roleIcon
    local role = UnitGroupRolesAssigned(unit)
    -- Hostile units report a secret role in dungeons: no role icon for them
    if role ~= nil and issecretvalue and issecretvalue(role) then role = nil end
    if (not role or role == "NONE") and VB:SafeBool(UnitIsUnit(unit, "player")) then
        role = VB:GetPlayerSpecRole() or role
    end
    local atlas = roleAtlasNames[role]
    if atlas then
        roleIcon:SetTexture(nil)
        roleIcon:SetTexCoord(0, 1, 0, 1)
        local ok = pcall(function() roleIcon:SetAtlas(atlas, false) end)
        if not ok or not roleIcon:GetTexture() then
            roleIcon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
            if role == "TANK" then
                roleIcon:SetTexCoord(0, 19/64, 22/64, 41/64)
            elseif role == "HEALER" then
                roleIcon:SetTexCoord(20/64, 39/64, 1/64, 20/64)
            elseif role == "DAMAGER" then
                roleIcon:SetTexCoord(20/64, 39/64, 22/64, 41/64)
            end
        end
        roleIcon:Show()
    else
        roleIcon:Hide()
    end
    VB:UpdateName(button)
end

-- Range check: multiple spell candidates per class, ordered by likelihood
-- ALL spells must be 40yd+ range (friendly) to match healer range
-- We try each until one works (IsSpellInRange returns non-nil)
-- The result is cached and invalidated on spec change
local rangeCheckCandidates = {
    DRUID       = { 8936, 774, 5185 },              -- Regrowth(40yd), Rejuvenation(40yd), Healing Touch(40yd)
    PRIEST      = { 2061, 17, 139 },                 -- Flash Heal(40yd), PW:Shield(40yd), Renew(40yd)
    PALADIN     = { 19750, 633, 4987 },              -- Flash of Light(40yd), Lay on Hands(40yd), Cleanse(40yd)
    SHAMAN      = { 8004, 51886 },                   -- Healing Surge(40yd), Cleanse Spirit(40yd)
    MONK        = { 116670, 115450 },                -- Vivify(40yd), Detox(40yd)
    EVOKER      = { 361469, 360823 },                -- Living Flame(25yd), Naturalize(40yd)
    MAGE        = { 475, 130 },                      -- Remove Curse(40yd), Slow Fall(40yd)
    WARLOCK     = { 20707, 5697 },                   -- Soulstone(40yd), Unending Breath(30yd)
    HUNTER      = { 34477 },                         -- Misdirection(40yd)
    ROGUE       = { 57934 },                         -- Tricks of the Trade(30yd)
    WARRIOR     = { 97462 },                         -- Rallying Cry(40yd)
    DEATHKNIGHT = { 61999 },                         -- Raise Ally(40yd)
    DEMONHUNTER = {},                                -- No long-range friendly spell
}

function VB:FindRangeCheckSpell()
    VB._rangeSpellID = nil
    VB._rangeSpellName = nil
    if not VB.playerClass then return end
    
    local candidates = VB:GetRangeSpellCandidates(VB.playerClass, rangeCheckCandidates)
    if not candidates or #candidates == 0 then return end
    
    -- C_Spell.IsSpellInRange is Dragonflight+ only. Indexing a nil C_Spell would
    -- error before pcall can catch it, so check it exists first (Retail/Forever
    -- have it; BCC Anniversary and other legacy-API clients do not - the range
    -- check is simply unavailable there).
    if not (C_Spell and C_Spell.IsSpellInRange) then return end

    for _, spellID in ipairs(candidates) do
        local name = VB:GetSpellName(spellID)
        if name then
            -- Verify the player actually knows this spell by checking if IsSpellInRange
            -- returns non-nil on "player" (always in range of self for friendly spells)
            local ok, result = pcall(C_Spell.IsSpellInRange, spellID, "player")
            if ok and result ~= nil then
                VB._rangeSpellID = spellID
                VB._rangeSpellName = name
                VB:Debug("Range spell: " .. name .. " (ID " .. spellID .. ")")
                return
            end
        end
    end
    
    VB:Debug("Range: no suitable spell found for " .. VB.playerClass)
end

function VB:UpdateRange(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end
    if unit == "player" then return end
    
    local inRange = true
    local checkHealRange = true
    if unit == "target" or unit == "targettarget" or unit == "focus" then
        -- A healing spell cannot measure distance to a hostile target. Keep
        -- these boxes opaque unless the unit is known to be assistable.
        -- Evaluate inside pcall in case the client protects the relationship.
        local ok, canAssist = pcall(function()
            return UnitCanAssist("player", unit) and true or false
        end)
        checkHealRange = ok and canAssist
    end
    
    local result, haveResult = nil, false
    if checkHealRange and VB._rangeSpellID and C_Spell and C_Spell.IsSpellInRange then
        local ok, r = pcall(C_Spell.IsSpellInRange, VB._rangeSpellID, unit)
        if ok then
            result, haveResult = r, true
        end
    elseif checkHealRange and VB:BoolOr(UnitIsConnected, unit, true)
           and (VB:BoolOr(UnitInParty, unit, false) or VB:BoolOr(UnitInRaid, unit, false)) then
        -- No usable spell (warrior, rogue, hunter..., or a client without
        -- C_Spell.IsSpellInRange such as BCC): Blizzard's own ~40 yd group
        -- check, the one oUF and the default raid frames use
        local ok, r = pcall(UnitInRange, unit)
        if ok then
            result, haveResult = r, true
        end
    end

    if haveResult and issecretvalue and issecretvalue(result) then
        -- In combat the answer is secret: it cannot be read, but the client
        -- can apply it to the frame itself (12.0 SetAlphaFromBoolean)
        if button.SetAlphaFromBoolean then
            pcall(button.SetAlphaFromBoolean, button, result, 1, 0.4)
            button.inRange = nil
            return
        end
        -- Older trick, kept for clients without SetAlphaFromBoolean:
        -- #tostring(true)=4, #tostring(false)=5
        local ok2, len = pcall(function() return #tostring(result) end)
        if ok2 and type(len) == "number" then
            inRange = (len == 4)
        end
    elseif haveResult then
        -- IsSpellInRange: nil = out of range or not checkable
        inRange = result and true or false
    end

    if inRange ~= button.inRange then
        button.inRange = inRange
        button:SetAlpha(inRange and 1 or 0.4)
    end
end

function VB:UpdateThreat(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end
    -- Dispel highlight takes priority over threat
    if button._hasDispelHighlight then return end
    local ok = pcall(function()
        local status = UnitThreatSituation(unit)
        if status and status >= 2 then
            button:SetBackdropBorderColor(1, 0, 0, 1)
        elseif status and status >= 1 then
            button:SetBackdropBorderColor(1, 1, 0, 1)
        else
            button:SetBackdropBorderColor(0, 0, 0, 1)
        end
    end)
    if not ok then button:SetBackdropBorderColor(0, 0, 0, 1) end
end

function VB:UpdateReadyCheck(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end
    local statusIcon = button.statusIcon
    local status = GetReadyCheckStatus(unit)
    if status == "ready" then
        statusIcon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        statusIcon:Show()
    elseif status == "notready" then
        statusIcon:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
        statusIcon:Show()
    elseif status == "waiting" then
        statusIcon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Waiting")
        statusIcon:Show()
    else
        if not UnitIsDeadOrGhost(unit) and UnitIsConnected(unit) then
            statusIcon:Hide()
        end
    end
end

function VB:UpdateResurrect(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end
    local statusIcon = button.statusIcon
    if VB:SafeBool(UnitHasIncomingResurrection(unit)) then
        statusIcon:SetTexture("Interface\\RaidFrame\\Raid-Icon-Rez")
        statusIcon:Show()
    elseif UnitIsDeadOrGhost(unit) then
        statusIcon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        statusIcon:Show()
    elseif UnitIsConnected(unit) then
        statusIcon:Hide()
    end
end

-------------------------------------------------
-- Aura Updates (12.0+ compatible)
-- Row 2: HARMFUL debuffs (icon + stacks, max 4)
-- Row 3: Player-cast HOTs/shields only (max 4)
--        + "others healing" indicator bottom-right
-------------------------------------------------
-- Dispel border overlay (4 edge textures)
-- Uses SetVertexColor with secret ColorMixin
-------------------------------------------------
local DISPEL_BORDER_SIZE = 4

function VB:CreateDispelBorder(button)
    if button._dispelBorder then return end
    local b = {}
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local tex = button:CreateTexture(nil, "OVERLAY", nil, 7)
        tex:SetColorTexture(1, 1, 1, 1)  -- white base, tinted by SetVertexColor
        if side == "TOP" then
            tex:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
            tex:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
            tex:SetHeight(DISPEL_BORDER_SIZE)
        elseif side == "BOTTOM" then
            tex:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
            tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
            tex:SetHeight(DISPEL_BORDER_SIZE)
        elseif side == "LEFT" then
            tex:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
            tex:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
            tex:SetWidth(DISPEL_BORDER_SIZE)
        elseif side == "RIGHT" then
            tex:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
            tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
            tex:SetWidth(DISPEL_BORDER_SIZE)
        end
        tex:Hide()
        b[side] = tex
    end
    -- Pulse animation group (shared by all 4 edges via a parent frame)
    local pulseFrame = CreateFrame("Frame", nil, button)
    pulseFrame:SetAllPoints()
    local ag = pulseFrame:CreateAnimationGroup()
    ag:SetLooping("BOUNCE")
    local fade = ag:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.3)
    fade:SetDuration(0.6)
    fade:SetSmoothing("IN_OUT")
    pulseFrame.ag = ag
    -- Parent the textures to pulseFrame so they inherit the alpha animation
    for _, tex in pairs(b) do
        tex:SetParent(pulseFrame)
    end
    b._pulseFrame = pulseFrame
    b._animGroup = ag
    button._dispelBorder = b
end

function VB:ShowDispelBorder(button, color)
    if not button._dispelBorder then VB:CreateDispelBorder(button) end
    local b = button._dispelBorder
    -- Try to use the actual color; if components are secret, try passing them directly
    local r, g, b_c, a = 0.2, 0.6, 1, 1  -- default: blue (Magic)
    local useReal = false
    pcall(function()
        local cr, cg, cb, ca = color:GetRGBA()
        if issecretvalue and (issecretvalue(cr) or issecretvalue(ca)) then
            for side, tex in pairs(b) do
                if side ~= "_pulseFrame" and side ~= "_animGroup" then
                    tex:SetVertexColor(cr, cg, cb, ca)
                    tex:Show()
                end
            end
            useReal = true
        else
            r, g, b_c, a = cr, cg, cb, ca
        end
    end)
    if not useReal then
        for side, tex in pairs(b) do
            if side ~= "_pulseFrame" and side ~= "_animGroup" then
                tex:SetVertexColor(r, g, b_c, a)
                tex:Show()
            end
        end
    end
    -- Start pulse animation
    if b._animGroup and not b._animGroup:IsPlaying() then
        b._animGroup:Play()
    end
end

function VB:HideDispelBorder(button)
    if not button._dispelBorder then return end
    local b = button._dispelBorder
    if b._animGroup then
        b._animGroup:Stop()
    end
    if b._pulseFrame then
        b._pulseFrame:SetAlpha(1)
    end
    for side, tex in pairs(b) do
        if side ~= "_pulseFrame" and side ~= "_animGroup" then
            tex:Hide()
        end
    end
end

-------------------------------------------------

-- Center N visible icons on a row
local function CenterAuraRow(icons, visibleCount, iconSize, parent, yOffset)
    -- Hide all first
    for _, f in ipairs(icons) do f:ClearAllPoints(); f:Hide(); if f.badge then f.badge:Hide() end end
    if visibleCount <= 0 then return end
    local totalW = visibleCount * iconSize + (visibleCount - 1) * AURA_ICON_SPACING
    for i = 1, visibleCount do
        local f = icons[i]
        local offset = (i - 1) * (iconSize + AURA_ICON_SPACING) - (totalW - iconSize) / 2
        f:ClearAllPoints()
        f:SetPoint("TOP", parent, "TOP", offset, -yOffset)
    end
end

local function SetAuraFrame(frame, aura)
    pcall(function() frame.icon:SetTexture(aura.icon) end)

    local showBadge = false
    local appVal = aura.applications

    if appVal ~= nil then
        local isSec = issecretvalue and issecretvalue(appVal) or false
        
        if isSec then
            -- Secret number: display via SetFormattedText
            -- We can't filter 0/1 (comparison crashes on secrets)
            -- Accept showing badge for all secret values
            local ok = pcall(function()
                frame.stacks:SetFormattedText("%d", appVal)
            end)
            if ok then
                frame.stacks:SetTextColor(1, 0.85, 0)
                showBadge = true
            end
        else
            -- Real number: compare normally, show only if >= 2
            if type(appVal) == "number" and appVal >= 2 then
                frame.stacks:SetText(tostring(appVal))
                frame.stacks:SetTextColor(1, 0.85, 0)
                showBadge = true
            end
        end
    end

    if not showBadge then
        frame.stacks:SetText("")
    end

    if frame.badge then
        frame.badge:SetShown(showBadge)
    end
    frame._showBadge = showBadge

    -- Cooldown sweep (timer animation)
    -- SetCooldownDuration(duration) starts from NOW — accepts secret values
    -- Always call on every UNIT_AURA to handle buff refreshes correctly
    -- (aura.duration is secret in combat, can't compare old vs new)
    if frame.cooldown then
        local cdOk = pcall(function()
            frame.cooldown:SetCooldownDuration(aura.duration)
        end)
        if not cdOk then
            pcall(function() frame.cooldown:Clear() end)
        end
    end

    frame:Show()
end

-- /vb dispeldebug helper: state of the frame-level dispel border
function VB:DispelCurveDebug(unit)
    local btn = VB.unitButtons and VB.unitButtons[unit]
    VB:Print("  curve built: " .. tostring(dispelColorCurve ~= nil)
        .. "  highlight enabled: " .. tostring(VB.config.showDispelHighlight ~= false)
        .. "  auras secret: " .. tostring(VB:AurasAreSecret()))
    VB:Print("  dispel ring container: " .. tostring(btn and btn.dispelRing ~= nil)
        .. (btn and btn.dispelRing and (" shown=" .. tostring(btn.dispelRing:IsShown())
            .. " unit=" .. tostring(btn.dispelRing:GetUnit())) or ""))
end

-- Frame-level dispel border. Needs the aura instance IDs of the HARMFUL list;
-- the colour comes from the client, so it works with secret auras too.
function VB:UpdateDispelHighlight(button, unit, harmful)
    local dispelEnabled = VB.config.showDispelHighlight ~= false
    local hasAPI = dispelColorCurve and C_UnitAuras and C_UnitAuras.GetAuraDispelTypeColor
    
    if dispelEnabled and hasAPI then
        local foundDispel = false
        for _, aura in ipairs(harmful) do
            local ok, color = pcall(C_UnitAuras.GetAuraDispelTypeColor, unit, aura.auraInstanceID, dispelColorCurve)
            if ok and color then
                -- Check if any RGBA component is secret (combat) or if alpha > 0 (out of combat)
                local isDispellable = false
                local compOk, compResult = pcall(function()
                    local r, g, b, a = color:GetRGBA()
                    -- If we can read them, check alpha > 0
                    if issecretvalue and (issecretvalue(r) or issecretvalue(a)) then
                        return "secret"
                    end
                    return a > 0
                end)
                if compOk then
                    if compResult == "secret" or compResult == true then
                        isDispellable = true
                    end
                end
                if isDispellable then
                    VB:ShowDispelBorder(button, color)
                    foundDispel = true
                    break
                end
            end
        end
        button._hasDispelHighlight = foundDispel
        if not foundDispel then
            VB:HideDispelBorder(button)
            VB:UpdateThreat(button)
        end
    else
        button._hasDispelHighlight = false
        VB:HideDispelBorder(button)
    end
end

function VB:UpdateAuras(button)
    local unit = button.unit
    if not unit or not UnitExists(unit) then return end

    -- Native containers: the client tracks, filters and renders these rows, so
    -- pointing them at the unit is the whole job and it keeps working in combat.
    if button.debuffContainer then
        VB:SetAuraContainersShown(button, VB.config.showDebuffs ~= false,
                                          VB.config.showBuffs ~= false)
        VB:UpdateAuraContainers(button)
        return
    end

    for _, f in ipairs(button.debuffIcons or {}) do f:Hide(); if f.badge then f.badge:Hide() end end
    for _, f in ipairs(button.buffIcons or {}) do f:Hide(); if f.badge then f.badge:Hide() end end
    if button.othersIndicator then button.othersIndicator:SetText("") end

    if not VB:HasAuraAPI() then return end

    local S = GetScaledSizes()
    -- One read per refresh: UNIT_AURA is noisy and both the debuff row and the
    -- dispel highlight walk the same HARMFUL list.
    local harmful = VB:GetAuras(unit, "HARMFUL")

    -- === DEBUFFS ===
    local debuffIdx = 0
    if VB.config.showDebuffs ~= false then
        for _, aura in ipairs(harmful) do
            local safeId = aura.spellId and VB:SafeSpellId(aura.spellId)
            if not VB:IsDebuffBlocked(safeId) and debuffIdx < MAX_DEBUFF_ICONS then
                debuffIdx = debuffIdx + 1
                SetAuraFrame(button.debuffIcons[debuffIdx], aura)
            end
        end
        -- Center only the visible debuff icons
        CenterAuraRow(button.debuffIcons, debuffIdx, S.debuffSize, button.healthBar, button._row2Top or 14)
        -- Re-show the ones that have data
        for i = 1, debuffIdx do
            button.debuffIcons[i]:Show()
            if button.debuffIcons[i]._showBadge and button.debuffIcons[i].badge then
                button.debuffIcons[i].badge:Show()
            end
        end
    end

    -- === HOTs / Shields (player-cast only) ===
    local buffIdx = 0
    local othersCount = 0

    if VB.config.showBuffs ~= false then
        -- Lean on the server-side filters rather than reading fields ourselves.
        -- "PLAYER" isolates our own auras without touching aura.sourceUnit, which
        -- turns secret in combat, and "RAID_IN_COMBAT" is the in-combat variant
        -- of "RAID" (it yields nothing out of combat, and vice versa).
        local mine = VB:GetAuras(unit, "HELPFUL PLAYER")
        if #mine == 0 then
            mine = VB:GetAuras(unit, "HELPFUL RAID_IN_COMBAT PLAYER")
        end

        local raid = VB:GetAuras(unit, "HELPFUL RAID")
        if #raid == 0 then
            raid = VB:GetAuras(unit, "HELPFUL RAID_IN_COMBAT")
        end

        -- Narrow to actual HoTs/shields only while the identity fields are
        -- readable. Under secrecy the server filter is all we get, so take it
        -- as-is rather than dropping every icon.
        local readable = mine[1] and VB:AuraFieldsReadable(mine[1])

        for _, aura in ipairs(mine) do
            if buffIdx >= MAX_BUFF_ICONS then break end
            if not readable or VB:IsHealBuff(aura) then
                buffIdx = buffIdx + 1
                SetAuraFrame(button.buffIcons[buffIdx], aura)
            end
        end

        -- "RAID" already includes our own auras, so subtract them back out
        local raidReadable = raid[1] and VB:AuraFieldsReadable(raid[1])
        for _, aura in ipairs(raid) do
            if not raidReadable or VB:IsHealBuff(aura) then
                othersCount = othersCount + 1
            end
        end
        othersCount = math.max(0, othersCount - buffIdx)
        -- Center only the visible buff icons
        CenterAuraRow(button.buffIcons, buffIdx, S.buffSize, button.healthBar, button._row3Top or 36)
        for i = 1, buffIdx do
            button.buffIcons[i]:Show()
            if button.buffIcons[i]._showBadge and button.buffIcons[i].badge then
                button.buffIcons[i].badge:Show()
            end
        end

        if button.othersIndicator and othersCount > 0 then
            button.othersIndicator:SetText("+" .. othersCount)
        end
    end

    VB:UpdateDispelHighlight(button, unit, harmful)
end
