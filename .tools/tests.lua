local name = "MelotechMinimap"
local function exercise(saved, expected, owner)
    local violation, event, handler, get, set, registered
    local function forbidden(_, key)
        violation = key
        error("unexpected access " .. key)
    end
    local guard = { __index = forbidden, __newindex = forbidden }
    local frame = setmetatable({
        RegisterEvent = function(_, e) assert(not event and e == "ADDON_LOADED") event = e end,
        UnregisterEvent = function(_, e) assert(event == e) event = nil end,
        SetScript = function(_, k, f) assert(k == "OnEvent" and not handler) handler = f end,
    }, guard)
    local category, setting = {}, {}
    local settings = {
        VarType = { Boolean = "boolean" },
        RegisterVerticalLayoutCategory = function(title)
            assert(title == "Melotech Minimap")
            return category
        end,
        RegisterProxySetting = function(c, id, kind, label, default, getter, setter)
            assert(c == category and id == name .. "_enabled" and kind == "boolean")
            assert(label == "Enabled" and default == true and not get)
            get, set = getter, setter
            return setting
        end,
        CreateCheckbox = function(c, s) assert(c == category and s == setting) end,
        RegisterAddOnCategory = function(c) assert(c == category and not registered) registered = true end,
    }
    local env = {
        type = type, MelotechMinimapDB = saved, Settings = setmetatable(settings, guard),
        CreateFrame = function(kind) assert(kind == "Frame") return frame end,
        C_AddOns = { GetAddOnMetadata = function(n, k)
            assert(n == name and k == "Version")
            return "test-version"
        end },
    }
    env._G = env
    setmetatable(env, {
        __index = function(t, k) if k ~= name .. "DB" then forbidden(t, k) end end,
        __newindex = function(t, k, v)
            if k ~= name .. "DB" then forbidden(t, k) end
            rawset(t, k, v)
        end,
    })
    local ns = {}
    setfenv(assert(loadfile(name .. ".lua")), env)(name, ns)
    assert(ns.version == "test-version" and not ns.IsEnabled())
    handler(frame, event, "Other")
    assert(event and not registered)
    handler(frame, event, name)
    assert(registered and not event and get() == expected)
    local db = env.MelotechMinimapDB
    for _, context in ipairs({owner, "Bags", "Options", "Other"}) do
        assert(get() == expected and db.enabled == expected)
        set("invalid")
        assert(get() == expected)
        set(not expected)
        set(not expected)
        assert(ns.IsEnabled() == (not expected) and db.enabled == (not expected))
        set(expected)
        assert(not violation and not event, context)
    end
    for key, probe in pairs({
        SetFocus = function() frame:SetFocus() end,
        GetBindingKey = function() env.GetBindingKey(owner) end,
        SetOverrideBinding = function() env.SetOverrideBinding(frame) end,
        ClearOverrideBindings = function() env.ClearOverrideBindings(frame) end,
        EnableGamePadButton = function() frame:EnableGamePadButton(true) end,
        C_Timer = function() env.C_Timer.After(0, get) end,
    }) do
        assert(not pcall(probe) and violation == key)
        violation = nil
    end
    set(not expected)
    assert(not violation)
    return db
end

for _, owner in ipairs({"Options", "Bags", "Other"}) do
    local db = exercise(nil, true, owner)
    exercise(db, false, owner)
    exercise(db, true, owner)
    exercise({enabled = "bad"}, true, owner)
end
print("Minimap startup, persistence, native settings and input guards passed")
