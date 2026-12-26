local name, ns = ...
ns.version = C_AddOns.GetAddOnMetadata(name, "Version")

local db
function ns.IsEnabled()
    return db ~= nil and db.enabled
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loaded)
    if loaded ~= name then return end
    self:UnregisterEvent("ADDON_LOADED")

    if type(MelotechMinimapDB) ~= "table" then MelotechMinimapDB = {} end
    db = MelotechMinimapDB
    if type(db.enabled) ~= "boolean" then db.enabled = true end

    local category = Settings.RegisterVerticalLayoutCategory("Melotech Minimap")
    local setting = Settings.RegisterProxySetting(category, name .. "_enabled",
        Settings.VarType.Boolean, "Enabled", true, ns.IsEnabled, function(value)
            if type(value) == "boolean" and db.enabled ~= value then
                db.enabled = value
            end
        end)
    Settings.CreateCheckbox(category, setting)
    Settings.RegisterAddOnCategory(category)
end)
