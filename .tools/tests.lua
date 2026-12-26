local name = "MelotechMinimap"
local function simulate(saved, expected)
    local expectedAnimation = not saved or saved.mailAnimation~=false
    local env, ns, frames, settings, callbacks, queue = {}, {}, {}, {}, {}, {}
    local combat, instance, secret, mail, amount, moving = false,false,false,false,120304,false
    local violation, opened, ticker, clock
    local function reject(_, key)
        violation = key
        error("Unexpected access: "..key)
    end
    local methods = {}
    local function noop() end
    for method in ("SetBackdrop SetBackdropColor SetBackdropBorderColor SetMovable SetClampedToScreen RegisterForDrag SetUserPlaced SetTextColor SetShadowOffset SetJustifyH SetMaxLines SetWordWrap SetColorTexture SetTexture SetAllPoints SetOwner"):gmatch("%S+") do
        methods[method]=noop
    end
    local function frame(_,_,parent)
        local f = {parent=parent or false, width=150,height=150,scale=1,alpha=1,level=2,strata="LOW",
            points={}, events={}, scripts={}, visible=true, mouse=true, value="", size=12}
        frames[#frames+1]=f
        return setmetatable(f,{__index=function(_,key) return methods[key] or reject(f,key) end})
    end
    for key,field in pairs({Width="width",Height="height",Parent="parent",FrameStrata="strata",
        FrameLevel="level",Scale="scale",Alpha="alpha",MaskTexture="mask"}) do
        methods["Get"..key]=function(f) return f[field] end
        methods["Set"..key]=function(f,v) f[field]=v end
    end
    function methods:CreateAnimationGroup()
        local group={playing=false}
        function group:SetLooping(mode) assert(mode=="BOUNCE") end
        function group:CreateAnimation(kind)
            assert(kind=="Alpha")
            return {SetFromAlpha=noop,SetToAlpha=noop,SetDuration=noop,SetSmoothing=noop}
        end
        function group:Play() assert(not self.playing) self.playing=true end
        function group:Stop() self.playing=false end
        function group:IsPlaying() return self.playing end
        return group
    end
    local tiles={}
    function methods:SetTexCoord(left,right,top,bottom)
        if top==0 and bottom==1 then
            assert(right-left==.5)
            return
        end
        assert(right-left==31/64 and bottom-top==31/64)
        assert(self.parent.alpha==1 and self.points[1][2].alpha==0)
        tiles[self.points[1][2]]={left=left,top=top,texture=self}
    end
    function methods:SetSize(w,h) assert(w>0 and h>0) self.width,self.height=w,h end
    function methods:SetPoint(...) table.insert(self.points,{...}) end
    function methods:GetPoint(i) return unpack(self.points[i] or {}) end
    function methods:GetNumPoints() return #self.points end
    function methods:ClearAllPoints() self.points={} end
    function methods:GetRegions() return self.Background,self.decor end
    function methods:CreateTexture() return frame(nil,nil,self) end
    methods.CreateFontString=methods.CreateTexture
    function methods:EnableMouse(v) self.mouse=v end
    function methods:IsMouseEnabled() return self.mouse end
    function methods:IsMouseOver() return true end
    function methods:Show() self.visible=true end
    function methods:Hide() self.visible=false end
    function methods:IsShown() return self.visible end
    function methods:SetShown(v) self.visible=v end
    function methods:SetScript(key,fn)
        assert(({OnShow=true,OnEvent=true,OnDragStart=true,OnDragStop=true,OnMouseUp=true,OnMouseDown=true,
            OnHide=true,OnEnter=true,OnLeave=true})[key])
        self.scripts[key]=fn
    end
    function methods:RegisterEvent(key) self.events[key]=true end
    function methods:UnregisterEvent(key) self.events[key]=nil end
    function methods:UnregisterAllEvents() self.events={} end
    function methods:GetFont() return "font",12,"" end
    function methods:SetFont(_,size) self.size=size end
    function methods:SetText(s) self.value=s end
    function methods:SetFormattedText(...) self.value=string.format(...) end
    function methods:GetUnboundedStringWidth()
        return self.value:find("coin") and self.size*9 or self.size*3
    end
    function methods:GetStringHeight() return self.size*math.ceil(self:GetUnboundedStringWidth()/self.width) end
    function methods:GetRight() return self==env.UIParent and 1000 or 930 end
    function methods:GetTop() return self==env.UIParent and 800 or 765 end
    function methods:StartMoving() self.moving=true end
    function methods:StopMovingOrSizing() self.moving=false end
    local function fire(key,...)
        for _,f in ipairs(frames) do
            if f.events[key] then f.scripts.OnEvent(f,key,...) end
        end
    end
    local function flush()
        local tasks=queue
        queue={}
        for _,fn in ipairs(tasks) do fn() end
        assert(#queue==0)
    end
    local function timer(fn) return {run=fn,Cancel=function(t) t.cancelled=true end} end
    local function button()
        local b=frame()
        b.StateTexture,b.AddTexture=frame(),frame()
        return b
    end
    local c, map = frame(),frame()
    c.Tracking,c.DielFrame,c.ZoneTextButton=frame(),frame(),button()
    c.Tracking.Button,c.Tracking.Background=button(),frame()
    c.DielFrame.Background,c.DielFrame.decor=frame(),frame()
    c.IndicatorFrame={MailFrame=frame()}
    c.InstanceDifficulty,c.Selection,c.GamepadHudBackground=frame(),frame(),frame()
    c.MinimapContainer={PlayerCoords=frame()}
    map.PlayerCoords,map.ZoomIn,map.ZoomOut=frame(),frame(),frame()
    map.parent,map.mask=c,"round"
    map:SetPoint("TOP",c,"TOP",1,2)
    map:SetPoint("LEFT",c,"LEFT",3,4)
    env.UIParent,env.MinimapCluster,env.Minimap=frame(),c,map
    env.GameTimeFrame,env.TimeManagerClockButton,env.AddonCompartmentFrame=button(),frame(),frame()
    env.MinimapZoneText,env.MinimapBorder,env.MinimapCompassTexture=frame(),frame(),frame()
    env.MinimapNorthTag,env.MinimapCompassTextureUnderlay=frame(),frame()
    env.GameTooltip=frame()
    function env.GameTooltip:IsOwned(f) return self.parent==f end
    function env.GameTooltip:SetOwner(f) self.parent=f end
    env.GetLatestThreeSenders=function() return "Sender" end
    env.HAVE_MAIL_FROM="Mail"
    env.FormatUnreadMailTooltip=noop
    env.HasNewMail=function() return mail end
    local previewTimer
    env.C_Timer={
        After=function(_,fn) table.insert(queue,fn) end,
        NewTicker=function(_,fn) ticker=timer(fn) return ticker end,
        NewTimer=function(seconds,fn)
            if seconds==6 then previewTimer=timer(fn) return previewTimer end
            clock=timer(fn) return clock
        end,
    }
    env.C_DateAndTime={IsDayTime=function() return true end}
    env.GetServerTime=function() return 33 end
    env.GetUnitSpeed=function() return moving and 3 or 0 end
    env.UnitOnTaxi=function() return false end
    env.GameTime_GetTime=function() return "10:46" end
    env.GetMoney=function() return amount end
    env.BreakUpLargeNumbers=tostring
    env.GetMinimapZoneText=function() return "Tarren Mill" end
    env.IsInInstance=function() return instance,"party" end
    env.issecretvalue=function() return secret end
    env.C_Map={GetBestMapForUnit=function() return 7 end,
        GetPlayerMapPosition=function() return {GetXY=function() return .253,.612 end} end}
    env.IsLoggedIn=function() return true end
    env.InCombatLockdown=function() return combat end
    env.EventRegistry={RegisterCallback=function(_,key,fn) callbacks[key]=fn end}
    env.CreateFrame=frame
    env.C_AddOns={GetAddOnMetadata=function(n,k) assert(n==name and k=="Version") return "test" end}
    env.MinimalSliderWithSteppersMixin={Label={Right=1}}
    local category={GetID=function() return 42 end}
    local layout={AddInitializer=function(_,row) settings[row.label]=row end}
    env.CreateSettingsButtonInitializer=function(_,label,click) return {label=label,click=click} end
    local picker=frame()
    env.ColorPickerFrame=picker
    picker:Hide()
    function picker:SetupColorPickerAndShow(info) self.info=info self:Show() end
    function picker:GetColorRGB() return .25,.5,.75 end
    local menu=false
    function c.Tracking.Button:IsMenuOpen() return menu end
    env.Settings={
        VarType={Number="number",Boolean="boolean"},
        RegisterVerticalLayoutCategory=function(title) assert(title=="Melotech Minimap") return category,layout end,
        RegisterProxySetting=function(cat,id,kind,label,default,get,set)
            assert(cat==category and type(default)==kind)
            settings[label]={get=get,set=set}
            return settings[label]
        end,
        CreateSliderOptions=function() return {SetLabelFormatter=noop} end,
        CreateCheckbox=noop,CreateSlider=noop,RegisterAddOnCategory=noop,
        OpenToCategory=function(id) assert(id==42) opened=true end,
    }
    env.MelotechMinimapDB=saved
    for _,key in ipairs({"math","type","ipairs","pairs","error","pcall","tostring","unpack","select"}) do env[key]=_G[key] end
    env._G=env
    setmetatable(env,{__index=function(t,k) if k~=name.."DB" then reject(t,k) end end,
        __newindex=function(t,k,v) if k~=name.."DB" then reject(t,k) end rawset(t,k,v) end})
    for _,file in ipairs({"View","Native","Panel",name}) do
        setfenv(assert(loadfile(file..".lua")),env)(name,ns)
    end
    local build,v=ns.Build
    ns.Build=function(...) v=build(...) return v end
    fire("ADDON_LOADED","Other")
    assert(not next(settings))
    fire("ADDON_LOADED",name)
    local animation=settings["Mail Animation"]
    assert(animation.get()==expectedAnimation)
    animation.set(true)
    local enable=settings.Enabled
    assert(enable.get()==expected and ns.version=="test")
    if not expected then assert(not v) enable.set(true) end
    assert(v.root.visible and map.parent==v.box and map.mask:find("ChatFrameBackground"))
    assert(map.width*map.scale==v.box.width and v.header.width==v.box.width)
    assert(v.root.height==v.header.height+v.stats.height+v.box.height+4)
    assert(v.coords.points[1][3]==10)
    assert(tiles[env.GameTimeFrame].left==.5/64 and tiles[c.Tracking.Button].left==32.5/64)
    assert(tiles[env.GameTimeFrame].texture.width==13 and tiles[c.Tracking.Button].texture.width==13)
    assert(env.GameTimeFrame.width==20 and c.Tracking.Button.width==20)
    assert(c.Tracking.alpha==0 and c.Tracking.Button.mouse and c.DielFrame.mouse)
    assert(tiles[c.DielFrame].top==32.5/64 and tiles[c.DielFrame].left==.5/64)
    fire("DIEL_CYCLE_CHANGED",false)
    assert(tiles[c.DielFrame].left==32.5/64 and tiles[c.DielFrame].texture.width==14)
    fire("DIEL_CYCLE_CHANGED",true)
    assert(tiles[c.DielFrame].left==.5/64)
    assert(c.DielFrame.width*c.DielFrame.scale==16)
    assert(v.title.points[1][4]==6 and c.ZoneTextButton.points[1][4]==4)
    assert(v.title.value=="Tarren Mill" and v.clock.value=="10:46")
    assert(env.MinimapBorder.alpha==0 and env.TimeManagerClockButton.alpha==0)
    assert(c.Tracking.parent==v.header and env.GameTimeFrame.parent==v.header)
    assert(v.money.value:find("12|r") and v.coords.value=="25.3, 61.2")
    assert(not ticker and not v.mover.visible and not opened)
    assert(v.money.value:find("coin%-gold:11:11:0:1"))
    assert(c.ZoneTextButton.alpha==0 and c.ZoneTextButton.mouse and env.GameTimeFrame.mouse)
    local r,g,b=v.db.red,v.db.green,v.db.blue
    settings["Clock Color"].click()
    assert(picker.info.r==r/100 and not settings["Clock Red (%)"])
    picker.info.swatchFunc()
    assert(v.db.red==25 and v.db.green==50 and v.db.blue==75)
    picker.info.cancelFunc()
    picker:Hide()
    assert(v.db.red==r and v.db.green==g and v.db.blue==b)
    local tip=env.GameTooltip
    tip:SetOwner(c.Tracking.Button)
    tip:Show()
    callbacks["MenuProxy.OnShow"]()
    flush()
    assert(tip.visible)
    menu=true
    callbacks["MenuProxy.OnShow"]()
    flush()
    assert(not tip.visible)
    tip:Show()
    v.tipObserver.scripts.OnShow()
    assert(not tip.visible)
    tip:SetOwner(env.GameTimeFrame)
    tip:Show()
    v.tipObserver.scripts.OnShow()
    assert(tip.visible)
    menu=false
    callbacks["MenuProxy.OnHide"]()
    assert(not v.tipObserver.visible)
    for _,owner in ipairs({"Bags","Options","Other"}) do
        settings["Panel Width"].set(219)
        enable.set("bad")
        assert(settings["Panel Width"].get()==280 and enable.get() and not violation,owner)
        fire("ZONE_CHANGED")
        fire("PLAYER_MONEY")
        assert(#queue==1)
        flush()
    end
    settings["Panel Width"].set(220)
    settings["Font Size"].set(22)
    assert(v.title.points[1][4]==4 and c.ZoneTextButton.points[1][4]==2)
    assert(v.stats.height>v.header.height and v.box.width==216)
    settings["Streamer Mode"].set(true)
    assert(v.banner.visible)
    settings["Panel Width"].set(280)
    settings["Font Size"].set(12)
    settings["Preview Night"].click()
    local night=previewTimer
    fire("DIEL_CYCLE_CHANGED",true)
    assert(tiles[c.DielFrame].left==32.5/64)
    settings["Preview Mail"].click()
    local envelope=previewTimer
    fire("UPDATE_PENDING_MAIL")
    assert(v.mail.visible and not mail and v.mailPulse:IsPlaying() and v.mailGlow.visible)
    animation.set(false)
    assert(v.mail.visible and not v.mailPulse:IsPlaying() and not v.mailGlow.visible)
    animation.set(true)
    assert(v.mail.visible and v.mailPulse:IsPlaying() and v.mailGlow.visible)
    v.mail.scripts.OnEnter(v.mail)
    assert(env.GameTooltip.value=="Mail preview")
    settings["Preview Day"].click()
    local day=previewTimer
    night.run()
    assert(night.cancelled and v.sky==true and v.mail.visible)
    settings["Preview Day"].click()
    assert(day.cancelled and v.sky==nil)
    envelope.run()
    assert(not v.mail.visible and not env.GameTooltip.visible and not v.mailPulse:IsPlaying())
    settings["Preview Mail"].click()
    mail=true
    previewTimer.run()
    assert(v.mail.visible and not v.envelope and v.mailPulse:IsPlaying())
    animation.set(false)
    fire("UPDATE_PENDING_MAIL")
    assert(v.mail.visible and not v.mailPulse:IsPlaying() and not v.mailGlow.visible)
    animation.set(true)
    fire("UPDATE_PENDING_MAIL")
    assert(v.mail.visible)
    v.mail.scripts.OnEnter(v.mail)
    mail=false
    fire("UPDATE_PENDING_MAIL")
    assert(not v.mail.visible and not env.GameTooltip.visible and not v.mailPulse:IsPlaying())
    moving=true
    fire("PLAYER_STARTED_MOVING")
    instance=true
    ticker.run()
    assert(not v.coords.visible)
    instance,secret=false,true
    ticker.run()
    assert(not v.coords.visible)
    moving,secret=false,false
    fire("PLAYER_STOPPED_MOVING")
    assert(v.coords.visible and ticker.cancelled)
    callbacks["EditMode.Enter"]()
    flush()
    assert(v.mover.visible and not c.Selection.mouse)
    local m=v.mover
    m.scripts.OnDragStart()
    m.scripts.OnDragStop()
    m.scripts.OnMouseUp(m,"LeftButton")
    assert(not opened and v.db.x==-70 and v.db.y==-35)
    m.scripts.OnMouseDown()
    m.scripts.OnMouseUp(m,"LeftButton")
    assert(opened)
    callbacks["EditMode.Exit"]()
    flush()
    assert(not m.visible and c.Selection.mouse)
    settings["Preview Night"].click()
    local stale=previewTimer
    settings["Preview Mail"].click()
    assert(v.mailPulse:IsPlaying())
    combat=true
    fire("PLAYER_REGEN_DISABLED")
    enable.set(false)
    stale.run()
    assert(not v.mailPulse:IsPlaying())
    assert(stale.cancelled and v.sky==nil)
    assert(v.root.visible and clock.cancelled)
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    assert(not v.root.visible and map.parent==c and map.mask=="round" and #map.points==2)
    assert(c.DielFrame.alpha==1 and env.GameTimeFrame.alpha==1 and c.Tracking.alpha==1 and c.Tracking.Button.alpha==1)
    assert(not tiles[c.DielFrame].texture.visible)
    assert(c.DielFrame.Background.alpha==1 and c.DielFrame.decor.alpha==1 and not tiles[env.GameTimeFrame].texture.visible)
    assert(env.MinimapBorder.alpha==1 and c.IndicatorFrame.MailFrame.mouse and c.ZoneTextButton.alpha==1)
    assert(env.TimeManagerClockButton.alpha==1 and not violation)
    local original=map.SetMaskTexture
    map.SetMaskTexture=function(self,path)
        if path~="round" then error("injected") end
        original(self,path)
    end
    local ok,err=pcall(enable.set,true)
    assert(not ok and err:find("injected") and map.parent==c and not v.root.visible)
    map.SetMaskTexture=original
    enable.set(false)
    enable.set(true)
    fire("PLAYER_MONEY")
    enable.set(false)
    flush()
    assert(not v.root.visible and not violation)
    for _,key in ipairs({"SetFocus","GetBindingKey","SetOverrideBinding","ClearOverrideBindings","EnableGamePadButton","hooksecurefunc"}) do
        assert(not pcall(function() return env[key]() end) and violation==key)
        violation=nil
    end
    assert(not pcall(function() map:SetFocus() end) and violation=="SetFocus")
    return env.MelotechMinimapDB
end
local db=simulate(nil,true)
db.mailAnimation=false
simulate(db,false)
simulate({enabled=true,width=0},true)
print("Minimap lifecycle, geometry, readouts, Edit Mode, combat, recovery and input checks passed")
