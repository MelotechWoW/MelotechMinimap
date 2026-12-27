local _, ns = ...
local events = CreateFrame("Frame")
local db, category, view
local editing, busy, queued = false, false, false
local minute, balanceTimer
local generation = 0
local function live()
    return db and db.enabled and view and view.root:IsShown()
end

function ns.UpdateMail()
    if live() then ns.Mail(view,true) end
end

function ns.UpdateClockColor()
    if live() then ns.LabelColor("time",view.clock,db.red/100,db.green/100,db.blue/100) end
end

local function dismissTrackingTip()
    if not live() then return end
    local track = MinimapCluster.Tracking
    local button = track and track.Button
    if button and GameTooltip:IsOwned(button) and button.IsMenuOpen and button:IsMenuOpen() then
        GameTooltip:Hide()
    end
end

local function menuShown()
    if not live() then return end
    local track = MinimapCluster.Tracking
    if not (track and track.Button and GameTooltip:IsOwned(track.Button)) then return end
    local current = generation
    -- The dropdown may assign its menu after the show event.
    C_Timer.After(0,function()
        if current ~= generation or not live() then return end
        local track = MinimapCluster.Tracking
        local button = track and track.Button
        if not (button and button.IsMenuOpen and button:IsMenuOpen()) then return end
        -- Observe repeat hovers with our own noninteractive child. Leave native scripts intact.
        if not view.tipObserver then
            view.tipObserver = CreateFrame("Frame",nil,GameTooltip)
            view.tipObserver:SetScript("OnShow",dismissTrackingTip)
        end
        view.tipObserver:Show()
        dismissTrackingTip()
    end)
end

local function menuHidden()
    if view and view.tipObserver then
        local track = MinimapCluster.Tracking
        local button = track and track.Button
        if not (button and button.IsMenuOpen and button:IsMenuOpen()) then view.tipObserver:Hide() end
    end
end

local previews = {}
local function clearPreview(key)
    if previews[key] then
        previews[key]:Cancel()
        previews[key] = nil
        view[key] = nil
    end
end

local function paintPreview(key)
    if key == "sky" then ns.UpdateDaylight(view) else ns.Mail(view,true) end
end

function ns.Preview(key,value)
    if not live() then return end
    local toggleOff = view[key] == value
    clearPreview(key)
    if not toggleOff then
        view[key] = value
        local timer
        timer = C_Timer.NewTimer(6,function()
            if previews[key] ~= timer then return end
            previews[key], view[key] = nil,nil
            if live() then paintPreview(key) end
        end)
        previews[key] = timer
    end
    paintPreview(key)
end

local function clearPreviews()
    clearPreview("sky")
    clearPreview("envelope")
end

local function clockTick()
    minute = nil
    if not live() then return end
    ns.Time(view)
    minute = C_Timer.NewTimer(60-GetServerTime()%60,clockTick)
end

local function cancelUpdates()
    generation = generation+1
    queued = false
    clearPreviews()
    if balanceTimer then balanceTimer:Cancel() balanceTimer=nil end
    if minute then minute:Cancel() minute=nil end
    if view and view.listening then
        EventRegistry:UnregisterCallback("MenuProxy.OnShow",events)
        EventRegistry:UnregisterCallback("MenuProxy.OnHide",events)
        view.listening=false
    end
end

local function stop()
    cancelUpdates()
    events:UnregisterAllEvents()
    if view then
        ns.StopDrag(view)
        if view.tipObserver then view.tipObserver:Hide() end
        ns.Mail(view,false)
        ns.Detach()
        view.root:Hide()
    end
end

local updates = {
    "DIEL_CYCLE_CHANGED",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_MONEY", "UPDATE_PENDING_MAIL",
    "EDIT_MODE_LAYOUTS_UPDATED", "CVAR_UPDATE", "PLAYER_REGEN_DISABLED",
    "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED",
}

local function apply()
    if not db.enabled and InCombatLockdown() then cancelUpdates() end
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        if not db.enabled then
            if view then ns.Mail(view,false) end
            if view and view.tipObserver then view.tipObserver:Hide() end
            events:UnregisterAllEvents()
            events:RegisterEvent("PLAYER_REGEN_ENABLED")
        end
        return
    end
    if not db.enabled then stop() return end
    if not Minimap or not MinimapCluster or not IsLoggedIn() then
        events:RegisterEvent("PLAYER_LOGIN")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        return
    end
    if not view then view = ns.Build(db, category) end
    if not editing then ns.StopDrag(view) end
    ns.BindLabels(view)
    ns.Layout(view,editing)
    ns.Attach(view,editing)
    view.root:Show()
    events:UnregisterAllEvents()
    for _,event in ipairs(updates) do events:RegisterEvent(event) end
    if not TimeManagerClockButton then events:RegisterEvent("ADDON_LOADED") end
    if view.title == view.zoneFallback then
        events:RegisterEvent("ZONE_CHANGED")
        events:RegisterEvent("ZONE_CHANGED_INDOORS")
        events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    end
    if view.clock == view.clockFallback then
        if not minute then clockTick() end
    elseif minute then
        minute:Cancel()
        minute=nil
    end
    if not view.listening then
        EventRegistry:RegisterCallback("MenuProxy.OnShow",menuShown,events)
        EventRegistry:RegisterCallback("MenuProxy.OnHide",menuHidden,events)
        view.listening=true
    end
end

function ns.RefreshPanel()
    if busy then return end
    busy = true
    local ok,err = pcall(apply)
    busy = false
    if not ok then
        if not InCombatLockdown() then stop() end
        error(err)
    end
end

-- Reconcile once after the client's own event handlers have finished.
local function schedule()
    if queued then return end
    queued = true
    local current = generation
    C_Timer.After(0,function()
        if generation ~= current then return end
        queued = false
        if db.enabled then ns.RefreshPanel() end
    end)
end

events:SetScript("OnEvent",function(_,event,arg)
    if event == "PLAYER_REGEN_ENABLED" then
        ns.RefreshPanel()
    elseif not db.enabled then return
    elseif event == "PLAYER_LOGIN" then
        ns.RefreshPanel()
    elseif event == "ADDON_LOADED" then
        if arg == "Blizzard_TimeManager" then schedule() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if view then ns.StopDrag(view) end
    elseif event == "DIEL_CYCLE_CHANGED" then
        if live() then ns.UpdateDaylight(view,arg) end
    elseif event == "UPDATE_PENDING_MAIL" then
        if live() then ns.Mail(view,true) end
    elseif event == "PLAYER_MONEY" then
        if not live() or balanceTimer then return end
        balanceTimer = C_Timer.NewTimer(0,function()
            balanceTimer = nil
            if live() and ns.UpdateBalance(view) then schedule() end
        end)
    elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" or event == "ZONE_CHANGED_NEW_AREA" then
        if live() and view.title == view.zoneFallback then view.title:SetText(GetMinimapZoneText()) end
    elseif event == "CVAR_UPDATE" then
        if arg == "timeMgrUseMilitaryTime" or arg == "timeMgrUseLocalTime" then
            if live() then ns.Time(view) end
            schedule()
        elseif arg == "rotateMinimap" or arg == "useGamepadUI" then schedule() end
    else
        schedule()
    end
end)

function ns.InitializePanel(settings, options)
    db, category = settings, options
    local function edit(value)
        editing = value
        if db.enabled then schedule() end
    end
    EventRegistry:RegisterCallback("EditMode.Enter",function() edit(true) end,events)
    EventRegistry:RegisterCallback("EditMode.Exit",function() edit(false) end,events)
    ns.RefreshPanel()
end
