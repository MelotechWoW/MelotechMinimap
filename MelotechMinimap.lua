local name, ns = ...
ns.version = C_AddOns.GetAddOnMetadata(name, "Version")
local db

function ns.IsEnabled()
    return db and db.enabled
end

local function control(category, key, label, default, low, high, formatter)
    local kind = low and Settings.VarType.Number or Settings.VarType.Boolean
    local function valid(value)
        return type(value) == type(default) and
            (not low or (value >= low and value <= high and value % 1 == 0))
    end
    if not valid(db[key]) then db[key] = default end
    local function get() return db[key] end
    local function set(value)
        if not valid(value) or value == db[key] then return end
        db[key] = value
        if key == "mailAnimation" then ns.UpdateMail() else ns.RefreshPanel() end
    end
    local setting = Settings.RegisterProxySetting(category, name .. "_" .. key,
        kind, label, default, get, set)
    if low then
        local options = Settings.CreateSliderOptions(low, high, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter or tostring)
        Settings.CreateSlider(category, setting, options)
    else
        Settings.CreateCheckbox(category, setting)
    end
end

local function clockColor(category, layout)
    local function channel(key, fallback)
        local value = db[key]
        if type(value) ~= "number" or not (value >= 0 and value <= 100) then
            db[key] = fallback
        end
    end
    channel("red",147/255*100)
    channel("green",187/255*100)
    channel("blue",206/255*100)
    -- Migrate the earlier cyan tint once. Preserve other picker choices.
    if not db.clockTintVersion then
        local function byte(value) return math.floor(value*2.55+.5) end
        if byte(db.red)==98 and byte(db.green)==181 and byte(db.blue)==212 then
            db.red,db.green,db.blue = 147/255*100,187/255*100,206/255*100
        end
        db.clockTintVersion = 1
    end
    local function choose()
        if ColorPickerFrame:IsShown() then return end
        local r,g,b = db.red,db.green,db.blue
        local function apply(red,green,blue)
            db.red,db.green,db.blue = red,green,blue
            ns.UpdateClockColor()
        end
        ColorPickerFrame:SetupColorPickerAndShow({
            r=r/100, g=g/100, b=b/100, hasOpacity=false,
            swatchFunc=function()
                local red,green,blue = ColorPickerFrame:GetColorRGB()
                apply(red*100,green*100,blue*100)
            end,
            cancelFunc=function() apply(r,g,b) end,
        })
    end
    layout = layout or SettingsPanel:GetLayout(category)
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Clock Color", choose,
        "Choose the color of the minimap clock.", false))
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loaded)
    if loaded ~= name then return end
    self:UnregisterEvent("ADDON_LOADED")
    if type(MelotechMinimapDB) ~= "table" then MelotechMinimapDB = {} end
    db = MelotechMinimapDB
    local category, layout = Settings.RegisterVerticalLayoutCategory("Melotech Minimap")
    control(category, "enabled", "Enabled", true)
    control(category, "width", "Panel Width", 280, 220, 600)
    control(category, "size", "Font Size", 12, 9, 22)
    control(category, "coordinateCorner", "Coordinate Corner", 2, 1, #ns.corners, function(value)
        return ns.corners[value] and ns.corners[value].label or ""
    end)
    control(category, "transparency", "Background Transparency (%)", 8, 0, 100)
    clockColor(category, layout)


    control(category, "mailAnimation", "Mail Animation", true)
    local vibes = {"Default","For the Horde","For the Alliance","Class Based"}
    control(category, "vibe", "Vibe", 1, 1, #vibes, function(value) return vibes[value] or "" end)
    layout = layout or SettingsPanel:GetLayout(category)
    local function preview(label, key, value)
        layout:AddInitializer(CreateSettingsButtonInitializer("", label, function()
            ns.Preview(key,value)
        end, "Show on the enabled minimap for 6 seconds. Select again to stop.", false))
    end
    preview("Preview Day","sky",true)
    preview("Preview Night","sky",false)
    preview("Preview Mail","envelope",true)
    Settings.RegisterAddOnCategory(category)
    ns.InitializePanel(db, category)
end)
