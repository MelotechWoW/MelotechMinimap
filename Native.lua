local _, ns = ...
local frames, faded, muted, glyphs = {}, {}, {}, {}
local mask, appliedMask
local square = [[Interface\ChatFrame\ChatFrameBackground]]

local function fade(region)
    if not region then return end
    if faded[region] == nil then faded[region] = region:GetAlpha() end
    region:SetAlpha(0)
end

local function mute(frame)
    if not frame then return end
    fade(frame)
    if muted[frame] == nil then muted[frame] = frame:IsMouseEnabled() end
    frame:EnableMouse(false)
end

local function remember(f)
    if frames[f] then return frames[f] end
    local state = {parent=f:GetParent(), width=f:GetWidth(), height=f:GetHeight(),
        scale=f:GetScale(), strata=f:GetFrameStrata(), level=f:GetFrameLevel(), points={}}
    for i=1,f:GetNumPoints() do state.points[i]={f:GetPoint(i)} end
    frames[f]=state
    return state
end

local function place(f, parent, scale, level, point, relative, x, y, width, height)
    if not f then return end
    local s = remember(f)
    s.owner = parent
    f:ClearAllPoints()
    f:SetParent(parent)
    if width then
        s.sized = true
        f:SetSize(width,height)
    end
    f:SetScale(scale)
    f:SetFrameStrata(parent:GetFrameStrata())
    f:SetFrameLevel(parent:GetFrameLevel()+level)
    f:SetPoint(point,parent,relative,x/scale,y/scale)
end

-- Half-texel insets keep neighboring tiles out of the filtered edges.
local sheet = [[Interface\AddOns\MelotechMinimap\HeaderIcons.tga]]
local function glyph(header, button, x, y, size)
    if not button then return end
    -- Keep native hit testing and tooltips. Draw independently of button state art.
    fade(button)
    local icon = glyphs[button]
    if not icon then
        icon = header:CreateTexture(nil,"OVERLAY")
        icon:SetTexture(sheet)
        icon:SetPoint("CENTER",button,"CENTER",0,0)
        icon:SetSize(size,size)
        glyphs[button] = icon
    end
    icon:SetTexCoord((x+.5)/64,(x+31.5)/64,(y+.5)/64,(y+31.5)/64)
    icon:Show()
end

function ns.UpdateDaylight(v, day)
    local dial = MinimapCluster.DielFrame
    if not dial or not frames[dial] then return end
    if v.sky ~= nil then day = v.sky end
    if day == nil then day = C_DateAndTime.IsDayTime() end
    glyph(v.header,dial,day and 0 or 32,32,14)
end
function ns.Attach(v, editing)
    local c, map, w = MinimapCluster, Minimap, v.box:GetWidth()
    local zone, dial, track = c.ZoneTextButton, c.DielFrame, c.Tracking
    local extra = dial and 24 or 0
    if zone then
        place(zone,v.header,1,5,"LEFT","LEFT",v.zoneLeft,0,v.zoneWidth+8-v.zoneLeft,v.header:GetHeight()-4)
        -- Keep the native hover target and tooltip, including when its state art changes.
        fade(zone)
        fade(zone.StateTexture)
        fade(zone.AddTexture)
    end
    fade(MinimapZoneText)
    mute(AddonCompartmentFrame)
    mute(TimeManagerClockButton)
    mute(c.IndicatorFrame and c.IndicatorFrame.MailFrame or MiniMapMailFrame)
    place(GameTimeFrame,v.header,1,5,"CENTER","LEFT",w-40-extra,0,20,20)
    glyph(v.header,GameTimeFrame,0,0,13)
    if track then
        place(track,v.header,1,5,"CENTER","LEFT",w-18-extra,0,20,20)
        fade(track)
        if track.Button then
            remember(track.Button).sized = true
            track.Button:SetSize(20,20)
            glyph(v.header,track.Button,32,0,13)
        end
    end
    if dial then
        place(dial,v.header,16/math.max(1,remember(dial).width),5,"CENTER","LEFT",w-18,0)
        ns.UpdateDaylight(v)
    end

    if c.Selection then
        if editing then mute(c.Selection)
        elseif muted[c.Selection] ~= nil then
            c.Selection:EnableMouse(muted[c.Selection])
            c.Selection:SetAlpha(faded[c.Selection])
            muted[c.Selection], faded[c.Selection] = nil,nil
        end
    end
    local base = math.max(1,remember(map).width)
    local scale = w/base
    if not mask then
        mask = map.GetMaskTexture and map:GetMaskTexture() or [[Textures\MinimapMask]]
    end
    place(map,v.box,scale,1,"TOPLEFT","TOPLEFT",0,0,base,base)
    map:SetMaskTexture(square)
    appliedMask = map.GetMaskTexture and map:GetMaskTexture()
    v.footer:SetFrameLevel(map:GetFrameLevel()+10)
    fade(MinimapBorder)
    fade(MinimapCompassTexture)
    fade(MinimapCompassTextureUnderlay)
    fade(MinimapNorthTag)
    fade(c.GamepadHudBackground)
    fade(c.MinimapContainer and c.MinimapContainer.PlayerCoords)
    fade(map.PlayerCoords)
    place(map.ZoomIn or MinimapZoomIn,map,1/scale,15,"CENTER","BOTTOMRIGHT",-12/scale,34/scale)
    place(map.ZoomOut or MinimapZoomOut,map,1/scale,15,"CENTER","BOTTOMRIGHT",-12/scale,12/scale)
    place(c.InstanceDifficulty,map,1/scale,12,"BOTTOMRIGHT","BOTTOMRIGHT",-4/scale,4/scale)
end

function ns.Detach()
    for _,icon in pairs(glyphs) do icon:Hide() end
    for region,alpha in pairs(faded) do
        if region:GetAlpha() == 0 then region:SetAlpha(alpha) end
        faded[region] = nil
    end
    for f,mouse in pairs(muted) do
        if not f:IsMouseEnabled() then f:EnableMouse(mouse) end
        muted[f] = nil
    end
    if mask then
        if not Minimap.GetMaskTexture or Minimap:GetMaskTexture() == appliedMask then
            Minimap:SetMaskTexture(mask)
        end
        mask, appliedMask = nil,nil
    end
    for f,s in pairs(frames) do
        if s.owner and f:GetParent() == s.owner then
            local relative = f:GetNumPoints() > 0 and select(2,f:GetPoint(1))
            f:SetParent(s.parent)
            f:SetScale(s.scale)
            f:SetFrameStrata(s.strata)
            f:SetFrameLevel(s.level)
            if not relative or relative == s.owner then
                f:ClearAllPoints()
                for _,p in ipairs(s.points) do f:SetPoint(unpack(p)) end
            end
        end
        if s.sized then f:SetSize(s.width,s.height) end
        frames[f]=nil
    end
end
