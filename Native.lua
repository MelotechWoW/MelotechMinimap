local _, ns = ...
local frames, faded, muted, glyphs = {}, {}, {}, {}
local mask, appliedMask
local square = [[Interface\ChatFrame\ChatFrameBackground]]

local function fade(region)
    if not region then return end
    if faded[region] == nil then faded[region] = region:GetAlpha() end
    region:SetAlpha(0)
end

local function unfade(region)
    if region and faded[region] ~= nil then
        if region:GetAlpha()==0 then region:SetAlpha(faded[region]) end
        faded[region]=nil
    end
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

-- A layout writes exactly one anchor. Save the client-normalized values so a
-- later offset, edge or additional anchor on the same map counts as a change.
local function matchesPlacement(f,s)
    if not s.point or f:GetNumPoints() ~= 1 then return false end
    local point,relative,edge,x,y = f:GetPoint(1)
    return point==s.point and relative==s.relative and edge==s.edge and x==s.x and y==s.y
end

-- Keep independent anchors, but never strand a control on a hidden panel.
local function restorePoints(f, original, retiring)
    local retained
    if retiring then
        retained = {}
        for i=1,f:GetNumPoints() do
            local point,relative,edge,x,y = f:GetPoint(i)
            if relative ~= retiring then
                retained[#retained+1] = {point,relative,edge,x,y}
            end
        end
        if #retained>0 then
            if #retained==f:GetNumPoints() then return end
            original = retained
        end
    end
    f:ClearAllPoints()
    for _,p in ipairs(original) do f:SetPoint(unpack(p,1,5)) end
end

local function place(f, parent, scale, level, point, relative, x, y, width, height)
    if not f then return end
    local s = remember(f)
    if s.owner and f:GetParent() ~= s.owner then
        unfade(f)
        if glyphs[f] then glyphs[f]:Hide() end
        return false
    end
    if s.owner == Minimap and not matchesPlacement(f,s) then return end
    s.owner = parent
    f:ClearAllPoints()
    f:SetParent(parent)
    if width then
        s.sized = true
        s.appliedWidth,s.appliedHeight = width,height
        f:SetSize(width,height)
    end
    f:SetScale(scale)
    f:SetFrameStrata(parent:GetFrameStrata())
    f:SetFrameLevel(parent:GetFrameLevel()+level)
    s.appliedScale,s.appliedStrata,s.appliedLevel = f:GetScale(),f:GetFrameStrata(),f:GetFrameLevel()
    f:SetPoint(point,parent,relative,x/scale,y/scale)
    s.point,s.relative,s.edge,s.x,s.y = f:GetPoint(1)
    return true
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
    if not dial or not frames[dial] or dial:GetParent()~=v.header then return end
    if v.sky ~= nil then day = v.sky end
    if day == nil then day = C_DateAndTime.IsDayTime() end
    glyph(v.header,dial,day and 0 or 32,32,14)
end
-- WoW owns coordinate text, visibility and updates. Only move its display.
ns.corners = {
    {label="Upper Left",    point="TOPLEFT",     h="LEFT",  v="TOP",    x= 8, y=-8},
    {label="Upper Right",   point="TOPRIGHT",    h="RIGHT", v="TOP",    x=-8, y=-8},
    {label="Lower Left",    point="BOTTOMLEFT",  h="LEFT",  v="BOTTOM", x= 8, y= 8},
    {label="Lower Right",   point="BOTTOMRIGHT", h="RIGHT", v="BOTTOM", x=-8, y= 8},
}
local coordinateState
local function restoreCoordinates()
    local state = coordinateState
    if not state then return end
    coordinateState = nil
    local label = state.label
    local owned = label:GetParent() == state.owner
    local text = state.text
    if state.textPoints and (text:GetParent()==label or text:GetNumPoints()>0) then
        restorePoints(text,state.textPoints,state.footer)
    end
    if state.h and text:GetJustifyH()==state.appliedH then text:SetJustifyH(state.h) end
    if state.v and text:GetJustifyV()==state.appliedV then text:SetJustifyV(state.v) end
    if owned and state.owner ~= state.parent then label:SetParent(state.parent) end
    if owned or label:GetNumPoints()>0 then restorePoints(label,state.points,state.footer) end
end

local function anchoredTo(f, parent)
    if f:GetNumPoints() ~= 1 then return false end
    local _, relative = f:GetPoint(1)
    return relative == parent
end

local function placeCoordinates(label, footer, corner)
    if coordinateState and coordinateState.label ~= label then restoreCoordinates() end
    if not label then return end
    if not coordinateState then
        local points = {}
        for i=1,label:GetNumPoints() do points[i]={label:GetPoint(i)} end
        local parent = label:GetParent()
        local text = label
        if not label.SetJustifyH and label.GetRegions then
            for _,region in ipairs({label:GetRegions()}) do
                if region.SetJustifyH then text=region break end
            end
        end
        local textPoints
        if text ~= label then
            textPoints = {}
            for i=1,text:GetNumPoints() do textPoints[i]={text:GetPoint(i)} end
        end
        coordinateState = {label=label, parent=parent, points=points, footer=footer, textPoints=textPoints,
            text=text, h=text.GetJustifyH and text:GetJustifyH(), v=text.GetJustifyV and text:GetJustifyV(),
            owner=label.SetParent and footer or parent}
    elseif label:GetParent() ~= coordinateState.owner or not anchoredTo(label,footer)
        or (coordinateState.textPoints and (coordinateState.text:GetParent()~=label
            or not anchoredTo(coordinateState.text,footer))) then
        return
    end
    label:ClearAllPoints()
    if label.SetParent and label:GetParent() ~= footer then label:SetParent(footer) end
    local state = coordinateState
    if state.h then state.text:SetJustifyH(corner.h) state.appliedH=corner.h end
    if state.v then state.text:SetJustifyV(corner.v) state.appliedV=corner.v end
    label:SetPoint(corner.point,footer,corner.point,corner.x,corner.y)
    -- A nested FontString can have a separate inset inside the stock frame.
    -- Anchor the visible text to the same edge without changing its owner.
    if state.textPoints then
        state.text:ClearAllPoints()
        state.text:SetPoint(corner.point,footer,corner.point,corner.x,corner.y)
    end
end

-- Keep the original FontStrings so Blizzard continues to supply localized text.
local labels = {}
local function matches(values,a,b,c,d)
    return values and values[1]==a and values[2]==b and values[3]==c and values[4]==d
end

-- Compare client-normalized values so a refresh cannot reclaim a newer style.
function ns.LabelColor(key,f,r,g,b)
    local s=labels[key]
    if not s or s.label~=f then f:SetTextColor(r,g,b) return end
    if f:GetParent()~=s.owner or (s.tint and not matches(s.tint,f:GetTextColor())) then return end
    f:SetTextColor(r,g,b)
    s.tint={f:GetTextColor()}
end

function ns.LabelFont(key,f,font,size,flags)
    local s=labels[key]
    if not s or s.label~=f then f:SetFont(font,size,flags) return end
    if f:GetParent()~=s.owner or (s.face and not matches(s.face,f:GetFont())) then return end
    f:SetFont(font,size,flags)
    s.face={f:GetFont()}
end

local function releaseLabel(key)
    local s = labels[key]
    if not s then return end
    labels[key] = nil
    local f = s.label
    if f:GetParent() ~= s.owner then
        if f:GetNumPoints()>0 then restorePoints(f,s.points,s.owner) end
        return
    end
    f:SetParent(s.parent)
    restorePoints(f,s.points,s.owner)
    if matches(s.face,f:GetFont()) then f:SetFont(unpack(s.font)) end
    if matches(s.tint,f:GetTextColor()) then f:SetTextColor(unpack(s.color)) end
    f:SetJustifyH(s.align)
    f:SetWidth(s.width)
    f:SetMaxLines(s.lines)
end

local function useLabel(key, label, parent, fallback)
    if labels[key] and labels[key].label ~= label then releaseLabel(key) end
    if not label or not label.SetParent or not label.GetMaxLines or not label:GetFont() then
        fallback:Show()
        return fallback
    end
    local state = labels[key]
    if not state then
        local points = {}
        for i=1,label:GetNumPoints() do points[i]={label:GetPoint(i)} end
        state = {label=label,parent=label:GetParent(),owner=parent,points=points,
            font={label:GetFont()},color={label:GetTextColor()},align=label:GetJustifyH(),
            width=label:GetWidth(),lines=label:GetMaxLines()}
        labels[key] = state
        label:ClearAllPoints()
        label:SetParent(parent)
        label:SetJustifyH(key=="zone" and "LEFT" or "CENTER")
        label:SetMaxLines(1)
        if key=="time" then label:SetWidth(0) end
    elseif label:GetParent() ~= parent then
        fallback:Show()
        return fallback
    end
    fallback:Hide()
    return label
end

function ns.BindLabels(v)
    v.title = useLabel("zone",MinimapZoneText,v.header,v.zoneFallback)
    local ticker = TimeManagerClockButton and TimeManagerClockTicker
    -- Some clock buttons omit the meridiem. Keep their click target in either layout.
    if ticker and GameTime_GetTime then
        local current = ticker:GetText()
        if (issecretvalue and issecretvalue(current)) or current ~= GameTime_GetTime(true) then
            ticker = nil
        end
    end
    v.clock = useLabel("time",ticker,v.stats,v.clockFallback)
end

function ns.Attach(v, editing)
    local c, map, w = MinimapCluster, Minimap, v.box:GetWidth()
    local zone, dial, track = c.ZoneTextButton, c.DielFrame, c.Tracking
    local extra = dial and 24 or 0
    if zone and place(zone,v.header,1,5,"LEFT","LEFT",v.zoneLeft,0,v.zoneWidth+8-v.zoneLeft,v.header:GetHeight()-4) then
        -- Keep the native hover target and tooltip, including when its state art changes.
        fade(zone)
        fade(zone.StateTexture)
        fade(zone.AddTexture)
    elseif zone then
        unfade(zone.StateTexture)
        unfade(zone.AddTexture)
    end
    if v.title == v.zoneFallback then fade(MinimapZoneText) end
    mute(AddonCompartmentFrame)
    if TimeManagerClockButton then
        local button = TimeManagerClockButton
        local _,_,relative,x,y = v.clock:GetPoint(1)
        if place(button,v.stats,1,4,"CENTER",relative,x,y,v.clockWidth,v.header:GetHeight()) then
            fade(button)
        end
    end
    mute(c.IndicatorFrame and c.IndicatorFrame.MailFrame or MiniMapMailFrame)
    if place(GameTimeFrame,v.header,1,5,"CENTER","LEFT",w-40-extra,0,20,20) then
        glyph(v.header,GameTimeFrame,0,0,13)
    end
    if track and place(track,v.header,1,5,"CENTER","LEFT",w-18-extra,0,20,20) then
        fade(track)
        if track.Button then
            local state = remember(track.Button)
            state.sized,state.appliedWidth,state.appliedHeight = true,20,20
            track.Button:SetSize(20,20)
            glyph(v.header,track.Button,32,0,13)
        end
    elseif track and track.Button then
        unfade(track.Button)
        if glyphs[track.Button] then glyphs[track.Button]:Hide() end
    end
    if dial then
        place(dial,v.header,16/math.max(1,remember(dial).width),5,"CENTER","LEFT",w-18,0)
        ns.UpdateDaylight(v)
    end

    if c.Selection then
        if editing then mute(c.Selection)
        elseif muted[c.Selection] ~= nil then
            if not c.Selection:IsMouseEnabled() then c.Selection:EnableMouse(muted[c.Selection]) end
            if c.Selection:GetAlpha()==0 then c.Selection:SetAlpha(faded[c.Selection]) end
            muted[c.Selection], faded[c.Selection] = nil,nil
        end
    end
    local base = math.max(1,remember(map).width)
    local scale = w/base
    place(map,v.box,scale,1,"TOPLEFT","TOPLEFT",0,0,base,base)
    -- Acquire once. A later mask change belongs to the client or another addon.
    if not mask and map:GetParent()==v.box then
        mask = map.GetMaskTexture and map:GetMaskTexture() or [[Textures\MinimapMask]]
        map:SetMaskTexture(square)
        appliedMask = map.GetMaskTexture and map:GetMaskTexture()
    end
    v.footer:SetFrameLevel(map:GetFrameLevel()+10)
    fade(MinimapBorder)
    fade(MinimapCompassTexture)
    fade(MinimapCompassTextureUnderlay)
    fade(MinimapNorthTag)
    fade(c.GamepadHudBackground)
    local coords = (c.MinimapContainer and c.MinimapContainer.PlayerCoords) or map.PlayerCoords
    local corner = ns.corners[v.db.coordinateCorner]
    placeCoordinates(coords, v.footer, corner)
    local lift = coords and corner.point=="BOTTOMRIGHT" and 24 or 0
    place(map.ZoomIn or MinimapZoomIn,map,1/scale,15,"CENTER","BOTTOMRIGHT",-12/scale,(34+lift)/scale)
    place(map.ZoomOut or MinimapZoomOut,map,1/scale,15,"CENTER","BOTTOMRIGHT",-12/scale,(12+lift)/scale)
    place(c.InstanceDifficulty,map,1/scale,12,"BOTTOMRIGHT","BOTTOMRIGHT",-4/scale,(4+lift)/scale)
end

function ns.Detach()
    releaseLabel("zone")
    releaseLabel("time")
    restoreCoordinates()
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
        local owned = f:GetParent() == (s.owner or s.parent)
        local resize = owned and s.sized and math.abs(f:GetWidth()-s.appliedWidth)<.01
            and math.abs(f:GetHeight()-s.appliedHeight)<.01
        if s.owner and not owned and s.owner~=Minimap and f:GetNumPoints()>0 then
            restorePoints(f,s.points,s.owner)
        elseif s.owner and owned then
            local restore = s.owner ~= Minimap or not s.point or matchesPlacement(f,s)
            local scale,strata,level = f:GetScale(),f:GetFrameStrata(),f:GetFrameLevel()
            f:SetParent(s.parent)
            if scale == s.appliedScale then f:SetScale(s.scale) end
            f:SetFrameStrata(strata == s.appliedStrata and s.strata or strata)
            f:SetFrameLevel(level == s.appliedLevel and s.level or level)
            if restore then
                local retiring = s.owner ~= Minimap and s.owner or nil
                restorePoints(f,s.points,retiring)
            end
        end
        if resize then f:SetSize(s.width,s.height) end
        frames[f]=nil
    end
end
