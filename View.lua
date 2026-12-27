local name, ns = ...
local art = "Interface\\AddOns\\" .. name .. "\\"

local function section(parent)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop({bgFile = [[Interface\Buttons\WHITE8X8]]})
    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(.55,.48,.36,.35)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    return f
end

local function text(f, font)
    local label = f:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    label:SetJustifyH("CENTER")
    return label
end

local function mailTip(v)
    if v.envelope and not HasNewMail() then
        GameTooltip:SetText("Mail preview")
        GameTooltip:Show()
        return
    end
    if MinimapMailFrameUpdate then
        MinimapMailFrameUpdate()
        return
    end
    local senders = {GetLatestThreeSenders()}
    FormatUnreadMailTooltip(GameTooltip, #senders > 0 and HAVE_MAIL_FROM or HAVE_MAIL, senders)
    GameTooltip:Show()
end

function ns.Mail(v, enabled)
    local show = enabled and (v.envelope or HasNewMail()) or false
    v.mail:SetShown(show)
    local animate = show and v.db.mailAnimation
    v.mailGlow:SetShown(animate)
    if animate then
        if not v.mailPulse:IsPlaying() then v.mailPulse:Play() end
    elseif v.mailPulse:IsPlaying() then
        v.mailPulse:Stop()
    end
    if GameTooltip:IsOwned(v.mail) then
        if show then mailTip(v) else GameTooltip:Hide() end
    end
end

local function anchor(v)
    local db = v.db
    local function offset(n)
        return type(n) == "number" and math.abs(n) < 100000 and n or -4
    end
    v.root:ClearAllPoints()
    v.root:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", offset(db.x), offset(db.y))
end

function ns.StopDrag(v)
    if not v.dragging then return end
    local root = v.root
    v.dragging = false
    root:StopMovingOrSizing()
    root:SetUserPlaced(false)
    v.db.x = root:GetRight() - UIParent:GetRight()
    v.db.y = root:GetTop() - UIParent:GetTop()
    anchor(v)
end

function ns.Build(db, category)
    local root = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    root:Hide()
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:SetBackdrop({edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], edgeSize = 9})
    local v = {root=root, db=db, header=section(root), stats=section(root)}
    anchor(v)
    v.banners = {}
    v.title = text(v.header, "GameFontNormal")
    v.title:SetJustifyH("LEFT")
    v.title:SetMaxLines(1)

    v.clock = text(v.stats)
    v.zoneFallback,v.clockFallback = v.title,v.clock
    v.money = text(v.stats, "WhiteNormalNumberFont")
    v.money:SetWordWrap(true)
    local font, _, flags = v.clock:GetFont()
    v.font, v.flags = font, flags
    v.box = CreateFrame("Frame", nil, root)
    v.footer = CreateFrame("Frame", nil, v.box)
    v.footer:SetAllPoints(v.box)
    v.headerLine = v.header:CreateTexture(nil, "ARTWORK")
    v.statsLine = v.stats:CreateTexture(nil, "ARTWORK")
    v.headerLine:SetColorTexture(.55,.48,.36,.4)
    v.statsLine:SetColorTexture(.55,.48,.36,.4)
    local mail = CreateFrame("Frame", nil, v.stats)
    v.mail = mail
    mail:SetSize(16,16)
    mail:EnableMouse(true)
    local icon = mail:CreateTexture(nil, "OVERLAY")
    icon:SetTexture(art .. "MinimapMail.tga")
    icon:SetPoint("CENTER")
    icon:SetSize(18,18)
    icon:SetTexCoord(0,.5,0,1)

    -- Only the halo and glint pulse. The seal stays readable throughout.
    local glow = mail:CreateTexture(nil,"ARTWORK")
    glow:SetTexture(art .. "MinimapMail.tga")
    glow:SetTexCoord(.5,1,0,1)
    glow:SetPoint("CENTER")
    glow:SetSize(27,27)
    v.mailGlow = glow
    local pulse = glow:CreateAnimationGroup()
    v.mailPulse = pulse
    pulse:SetLooping("BOUNCE")
    local alpha = pulse:CreateAnimation("Alpha")
    alpha:SetFromAlpha(.18)
    alpha:SetToAlpha(.95)
    alpha:SetDuration(1.5)
    alpha:SetSmoothing("IN_OUT")
    mail:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        mailTip(v)
    end)
    mail:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local mover = CreateFrame("Frame", nil, root)
    v.mover = mover
    mover:Hide()
    mover:SetAllPoints(root)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnMouseDown", function() v.dragged = false end)
    mover:SetScript("OnDragStart", function()
        if InCombatLockdown() or not db.enabled or not mover:IsShown() then return end
        v.dragging, v.dragged = true, true
        root:StartMoving()
    end)
    mover:SetScript("OnDragStop", function() ns.StopDrag(v) end)
    mover:SetScript("OnHide", function() ns.StopDrag(v) end)
    mover:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" and not v.dragged and self:IsMouseOver() and self:IsShown()
            and db.enabled and not InCombatLockdown() then
            Settings.OpenToCategory(category:GetID())
        end
    end)
    return v
end

function ns.Time(v)
    if v.clock ~= v.clockFallback then return end
    if GameTime_GetTime then
        v.clock:SetText(GameTime_GetTime(true))
    else
        local h,m = GetGameTime()
        v.clock:SetFormattedText("%02d:%02d", h,m)
    end
end

-- The standard coin string can omit zero denominations and has no per-unit colors.
function ns.Balance(v)
    local n = GetMoney()
    local size = math.max(9,v.db.size-1)
    v.money:SetFormattedText("|cffffd100%s|r |A:coin-gold:%d:%d|a  |cffd8d8e0%d|r |A:coin-silver:%d:%d|a  |cffe5a16c%d|r |A:coin-copper:%d:%d|a",
        BreakUpLargeNumbers(math.floor(n/10000)), size,size, math.floor(n/100)%100, size,size, n%100, size,size)
end

-- Use the actual clock column and both mail gutters for the fit test.
local function balanceColumns(v)
    local w = v.db.width-4
    local cw = math.max(w*.32,v.clock:GetUnboundedStringWidth()+18)
    local available = w-cw-60
    local stacked = v.money:GetUnboundedStringWidth() > available
    return stacked, cw, stacked and w-64 or available
end

local function balanceHeight(money, row, stacked)
    if not stacked then return row,row end
    local mh = math.max(row, math.ceil(money:GetStringHeight())+12)
    return row+mh-1,mh
end

function ns.UpdateBalance(v)
    ns.Balance(v)
    local stacked, cw = balanceColumns(v)
    if stacked ~= v.stacked or (not stacked and cw ~= v.clockWidth) then return true end
    return balanceHeight(v.money, math.max(24,v.db.size+8), stacked) ~= v.infoHeight
end

local function point(obj, ...)
    obj:ClearAllPoints()
    obj:SetPoint(...)
end

-- Place both faction accents at the smoke crest.
local stops = {0,.57,.69,.79,1}
local palettes = {
    [2] = {CreateColor(.68,.035,.03), CreateColor(1,.08,.04), CreateColor(1,.055,.035),
           CreateColor(.96,.065,.04), CreateColor(.68,.035,.03)},
    [3] = {CreateColor(.08,.23,.94), CreateColor(.14,.47,1), CreateColor(1,.8,.18),
           CreateColor(.15,.44,1), CreateColor(.08,.23,.94)},
}

-- Cache only for this character's UI session. The account saves the slider position.
local function classPalette()
    local _, token = UnitClass("player")
    if not token then return end
    local color = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(token)
        or RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if not color then return end
    local r,g,b = color.r,color.g,color.b
    local edge = CreateColor(r*.65,g*.65,b*.65)
    local smoke = CreateColor(r,g,b)
    local dust = CreateColor(.18+r*.82,.18+g*.82,.18+b*.82)
    return {edge,smoke,dust,smoke,edge}
end

local function applyVibe(v,w,row,alpha)
    if v.db.vibe == 4 and not palettes[4] then palettes[4] = classPalette() end
    local palette = palettes[v.db.vibe]
    -- Shade the edges above the smoke but below the header controls.
    if v.db.vibe == 2 then
        if not v.emberShade then
            v.emberShade = v.header:CreateTexture(nil,"BACKGROUND",nil,2)
            v.emberShade:SetTexture(art .. "HordeWisp.tga")
            v.emberShade:SetBlendMode("BLEND")
            v.emberShade:SetAllPoints(v.header)
        end
        v.emberShade:SetAlpha(alpha)
        v.emberShade:Show()
    elseif v.emberShade then
        v.emberShade:Hide()
    end
    if not palette then
        for _, strip in ipairs(v.banners) do strip:Hide() end
        v.header:SetBackdropColor(.16,.125,.065,alpha)
        ns.LabelColor("zone",v.title,.90,.75,.46)
        return
    end
    if v.db.vibe == 4 then
        local color = palette[2]
        v.header:SetBackdropColor(color.r*.16,color.g*.16,color.b*.16,alpha)
    elseif v.db.vibe == 2 then v.header:SetBackdropColor(.30,.008,.012,alpha)
    else v.header:SetBackdropColor(.012,.06,.21,alpha) end
    ns.LabelColor("zone",v.title,.96,.92,.82)
    for i=1,#stops-1 do
        local left, right = stops[i], stops[i+1]
        local strip = v.banners[i]
        if not strip then
            strip = v.header:CreateTexture(nil,"BACKGROUND",nil,1)
            strip:SetTexture(art .. "StreamerHeader.tga")
            strip:SetDesaturated(true)
            strip:SetBlendMode("ADD")
            strip:SetTexCoord(left,right,0,1)
            v.banners[i] = strip
        end
        strip:ClearAllPoints()
        strip:SetPoint("TOPLEFT",v.header,"TOPLEFT",w*left,0)
        strip:SetSize(w*(right-left),row)
        strip:SetGradient("HORIZONTAL",palette[i],palette[i+1])
        strip:SetAlpha(alpha)
        strip:Show()
    end
end

function ns.Layout(v, editing)
    local d, root, header, stats = v.db, v.root, v.header, v.stats
    local w, size, alpha = d.width-4, d.size, 1-d.transparency/100
    local row = math.max(24, size+8)
    root:SetFrameStrata(editing and "DIALOG" or "MEDIUM")
    if editing then root:SetBackdropBorderColor(.36,.72,1,1)
    else root:SetBackdropBorderColor(.55,.48,.36,1) end
    v.mover:SetFrameLevel(root:GetFrameLevel()+30)
    v.mover:SetShown(editing)
    applyVibe(v,w,row,alpha)
    stats:SetBackdropColor(.04,.035,.025,alpha)
    ns.LabelColor("time",v.clock,d.red/100,d.green/100,d.blue/100)
    ns.LabelFont("zone",v.title,v.font,size,v.flags)
    ns.LabelFont("time",v.clock,v.font,size,v.flags)
    v.money:SetFont(v.font,size,v.flags)
    if v.title == v.zoneFallback then v.title:SetText(GetMinimapZoneText()) end
    local extra = MinimapCluster.DielFrame and 24 or 0
    v.zoneWidth = w-78-extra
    local inset = (row-size)/2
    point(v.title,"LEFT",header,"LEFT",inset,0)
    v.title:SetWidth(v.zoneWidth-2-inset)
    v.zoneLeft = inset-2
    point(v.headerLine,"CENTER",header,"LEFT",w-56-extra,0)
    v.headerLine:SetSize(1,row-12)
    ns.Time(v)
    ns.Balance(v)
    ns.ArrangeStats(v)
    ns.Mail(v,true)
end

function ns.ArrangeStats(v)
    local d, root, header, stats = v.db, v.root, v.header, v.stats
    local w, row = d.width-4, math.max(24,d.size+8)
    local clock, money = v.clock, v.money
    local stacked, cw, width = balanceColumns(v)
    v.clockWidth = stacked and w or cw
    money:SetWidth(width)
    local info, mh = balanceHeight(money,row,stacked)
    v.stacked, v.infoHeight = stacked,info
    if stacked then
        point(clock,"CENTER",stats,"TOP",0,-row/2)
        point(money,"CENTER",stats,"BOTTOM",0,mh/2)
        point(v.statsLine,"TOP",stats,"TOP",0,1-row)
        v.statsLine:SetSize(w-8,1)
    else
        point(clock,"CENTER",stats,"LEFT",cw/2,0)
        point(money,"CENTER",stats,"LEFT",(w+cw)/2,0)
        point(v.statsLine,"CENTER",stats,"LEFT",cw,0)
        v.statsLine:SetSize(1,row-8)
    end
    point(v.mail,"CENTER",stats,"BOTTOMRIGHT",-14,(stacked and mh or info)/2)
    root:SetSize(d.width,row+info+w+4)
    header:SetSize(w,row)
    point(header,"TOPLEFT",root,"TOPLEFT",2,-2)
    stats:SetSize(w,info)
    point(stats,"TOPLEFT",header,"BOTTOMLEFT",0,0)
    v.box:SetSize(w,w)
    point(v.box,"TOPLEFT",stats,"BOTTOMLEFT",0,0)
end
