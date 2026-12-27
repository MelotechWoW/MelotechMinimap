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
    v.banner = v.header:CreateTexture(nil, "BACKGROUND", nil, 1)
    v.banner:SetAllPoints(v.header)
    v.banner:SetTexture(art .. "StreamerHeader.tga")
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

-- Money changes need a layout pass only when the row geometry actually changes.
function ns.UpdateBalance(v)
    ns.Balance(v)
    local w = v.db.width-4
    local row = math.max(24,v.db.size+8)
    local width = v.clock:GetUnboundedStringWidth()
    local stacked = width+v.money:GetUnboundedStringWidth()+80 > w
    local mh = math.max(row,math.ceil(v.money:GetStringHeight())+12)
    return stacked ~= v.stacked or (stacked and row+mh-1 or row) ~= v.infoHeight
end

local function point(obj, ...)
    obj:ClearAllPoints()
    obj:SetPoint(...)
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
    v.banner:SetShown(d.streamer)
    v.banner:SetAlpha(alpha)
    if d.streamer then
        header:SetBackdropColor(.065,.035,.10,alpha)
        v.title:SetTextColor(.96,.92,.82)
    else
        header:SetBackdropColor(.16,.125,.065,alpha)
        v.title:SetTextColor(.90,.75,.46)
    end
    stats:SetBackdropColor(.04,.035,.025,alpha)
    v.clock:SetTextColor(d.red/100,d.green/100,d.blue/100)
    for _, label in ipairs({v.title,v.clock,v.money}) do label:SetFont(v.font,size,v.flags) end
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
    local width = clock:GetUnboundedStringWidth()
    local cw = math.max(w*.32,width+18)
    local stacked = width+money:GetUnboundedStringWidth()+80 > w
    v.clockWidth = stacked and w or cw
    money:SetWidth(w-(stacked and 64 or cw+60))
    local mh = math.max(row, math.ceil(money:GetStringHeight())+12)
    local info = stacked and row+mh-1 or row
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
