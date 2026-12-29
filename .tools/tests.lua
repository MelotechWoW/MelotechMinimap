local name = "MelotechMinimap"
local function simulate(saved, expected, location)
    local native = location=="container"
    local expectedAnimation = not saved or saved.mailAnimation~=false
    local env, ns, frames, settings, callbacks, queue = {}, {}, {}, {}, {}, {}
    local combat, mail, amount = false,false,120304
    local violation, opened, clock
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
        local f = {horizontal="CENTER",vertical="MIDDLE",parent=parent or false, width=150,height=150,scale=1,alpha=1,level=2,strata="LOW",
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
    function methods:SetDesaturated(value) self.desaturated=value end
    function methods:SetAllPoints(target) self.allPoints=target or self.parent end
    function methods:SetBlendMode(mode) self.blend=mode end
    function methods:SetGradient(direction,first,last)
        assert(direction=="HORIZONTAL")
        self.first,self.last=first,last
    end
    function methods:SetTexCoord(left,right,top,bottom)
        if rawget(self,"desaturated") then
            assert(top==0 and bottom==1)
            self.left,self.right=left,right
            return
        end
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
    function methods:RegisterEvent(key)
        assert(not key:find("MOVING") and not key:find("PLAYER_CONTROL"))
        self.events[key]=true
    end
    function methods:UnregisterEvent(key) self.events[key]=nil end
    function methods:UnregisterAllEvents() self.events={} end
    function methods:GetFont() return "font",self.size,"" end
    function methods:SetTextColor(r,g,b,a) self.tint={r,g,b,a or 1} end
    function methods:GetTextColor()
        if rawget(self,"tint") then return unpack(self.tint) end
        return 1,1,1,1
    end
    function methods:GetMaxLines() return 1 end
    function methods:GetJustifyH() return self.horizontal end
    function methods:SetJustifyH(value) self.horizontal=value end
    function methods:GetJustifyV() return self.vertical end
    function methods:SetJustifyV(value) self.vertical=value end
    function methods:SetFont(_,size) self.size=size end
    function methods:GetText() return self.value end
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
    local label=frame(nil,nil,c)
    label:SetPoint("TOP",c,"TOP",3,4)
    local visibleText=label
    if location=="container" then
        label.SetJustifyH=false
        visibleText=frame(nil,nil,label)
        visibleText:SetPoint("LEFT",label,"LEFT",40,0)
        label.GetRegions=function() return visibleText end
    end
    visibleText:SetText("Native")
    c.MinimapContainer={PlayerCoords=location=="container" and label or false}
    map.PlayerCoords=location=="map" and label or false
    map.ZoomIn,map.ZoomOut=frame(),frame()
    map.parent,map.mask=c,"round"
    map:SetPoint("TOP",c,"TOP",1,2)
    map:SetPoint("LEFT",c,"LEFT",3,4)
    env.UIParent,env.MinimapCluster,env.Minimap=frame(),c,map
    env.GameTimeFrame,env.TimeManagerClockButton,env.AddonCompartmentFrame=button(),frame(),frame()
    env.MinimapZoneText,env.MinimapBorder,env.MinimapCompassTexture=frame(),frame(),frame()
    env.MinimapNorthTag,env.MinimapCompassTextureUnderlay=frame(),frame()
    env.TimeManagerClockTicker=false
    env.MinimapMailFrameUpdate=false
    env.C_CurrencyInfo=false
    local mailTips=0
    env.MinimapZoneText.parent=c.ZoneTextButton
    env.MinimapZoneText:SetPoint("CENTER",c.ZoneTextButton,"CENTER",0,0)
    env.MinimapZoneText:SetText("Tarren Mill")
    if native then
        env.TimeManagerClockTicker=frame(nil,nil,env.TimeManagerClockButton)
        env.TimeManagerClockTicker:SetPoint("CENTER",env.TimeManagerClockButton,"CENTER",0,0)
        env.TimeManagerClockTicker:SetText("10:46")
        env.MinimapMailFrameUpdate=function() mailTips=mailTips+1 end
        env.C_CurrencyInfo={GetCoinTextureString=function(n,size) return "coins "..n.." |Tgold:"..size..":"..size..":2:0:64:64|t |A:coin-silver:"..size..":"..size.."|a |Tcopper:"..size.."|t" end}
    else
        env.MinimapZoneText.SetParent=false
    end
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
        NewTicker=function() reject(nil,"NewTicker") end,
        NewTimer=function(seconds,fn)
            if seconds==0 then
                local t=timer(fn)
                table.insert(queue,function() if not t.cancelled then t.run() end end)
                return t
            end
            if seconds==6 then previewTimer=timer(fn) return previewTimer end
            clock=timer(fn) return clock
        end,
    }
    env.C_DateAndTime={IsDayTime=function() return true end}
    env.GetServerTime=function() return 33 end
    env.issecretvalue=function() return false end
    local time="10:46"
    env.GameTime_GetTime=function(full) assert(full) return time end
    env.GetMoney=function() return amount end
    env.BreakUpLargeNumbers=tostring
    env.GetMinimapZoneText=function() return "Tarren Mill" end
    env.IsLoggedIn=function() return true end
    env.InCombatLockdown=function() return combat end
    env.EventRegistry={RegisterCallback=function(_,key,fn) assert(not callbacks[key]) callbacks[key]=fn end,
        UnregisterCallback=function(_,key) callbacks[key]=nil end}
    env.CreateColor=function(r,g,b) return {r=r,g=g,b=b} end
    local token = native and "ROGUE" or "MAGE"
    local tint = native and env.CreateColor(1,.96,.41) or env.CreateColor(.25,.78,.92)
    env.UnitClass=function(unit) assert(unit=="player") return "Localized",token end
    env.C_ClassColor=native and {GetClassColor=function(key) assert(key==token) return tint end} or false
    env.RAID_CLASS_COLORS=location and {[token]=tint} or {}
    env.CreateFrame=frame
    env.C_AddOns={GetAddOnMetadata=function(n,k) assert(n==name and k=="Version") return "test" end}
    env.MinimalSliderWithSteppersMixin={Label={Right=1}}
    local category={GetID=function() return 42 end}
    local pages,rows,destination={},{},nil
    local function register(cat,row)
        assert(not settings[row.label])
        settings[row.label]=row
        local key=cat==category and "root" or cat.title
        rows[key]=(rows[key] and rows[key].."," or "")..row.label
    end
    env.OPEN="Open"
    env.CreateSecureDelegate=native and function(fn) return fn end or false
    env.CreateSettingsButtonInitializer=function(title,label,click)
        return {label=title=="" and label or title,click=click}
    end
    env.C_SettingsUtil=native and {OpenSettingsPanel=function(id) destination=id end} or false
    env.securecallfunction=function(fn,id) fn(id) end
    local picker=frame()
    env.ColorPickerFrame=picker
    picker:Hide()
    function picker:SetupColorPickerAndShow(info) self.info=info self:Show() end
    function picker:GetColorRGB() return .25,.5,.75 end
    local menu=false
    function c.Tracking.Button:IsMenuOpen() return menu end
    env.Settings={
        VarType={Number="number",Boolean="boolean"},
        RegisterVerticalLayoutCategory=function(title) assert(title=="Melotech Minimap") return category end,
        RegisterVerticalLayoutSubcategory=function(root,title)
            assert(root==category)
            local page={title=title,id=43+#pages,GetID=function(self) return self.id end}
            table.insert(pages,page)
            return page
        end,
        RegisterInitializer=register,
        RegisterProxySetting=function(cat,id,kind,label,default,get,set)
            assert(type(default)==kind)
            return {label=label,get=get,set=set}
        end,
        CreateSliderOptions=function() return {SetLabelFormatter=function(self,_,fn) self.format=fn end} end,
        CreateCheckbox=register,
        CreateSlider=function(cat,setting,options) setting.format=options.format register(cat,setting) end,
        RegisterAddOnCategory=function(root) assert(root==category) end,
        OpenToCategory=function(id)
            if id==42 then opened=true else assert(not native) destination=id end
        end,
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
    assert(rows.root=="Enabled,Panel,Font,Map,Mail" and #pages==4)
    assert(rows.Panel=="Panel Width,Background Transparency (%),Vibe")
    assert(rows.Font=="Font Size,Clock Color" and rows.Map=="Coordinate Corner")
    assert(rows.Mail=="Mail Animation,Preview Mail")
    assert(not settings["Preview Day"] and not settings["Preview Night"])
    for _,page in ipairs(pages) do
        destination=nil
        combat=true
        settings[page.title].click()
        assert(not destination)
        combat=false
        settings[page.title].click()
        assert(destination==page.id)
    end
    local animation=settings["Mail Animation"]
    assert(animation.get()==expectedAnimation)
    animation.set(true)
    local corner=settings["Coordinate Corner"]
    assert(corner.get()==(location=="map" and 3 or 2))
    corner.set(2)
    local enable=settings.Enabled
    assert(enable.get()==expected and ns.version=="test")
    if not expected then assert(not v) enable.set(true) end
    assert(v.root.visible and map.parent==v.box and map.mask:find("ChatFrameBackground"))
    assert(map.width*map.scale==v.box.width and v.header.width==v.box.width)
    assert(v.root.height==v.header.height+v.stats.height+v.box.height+4)
    if location then
        assert(label.parent==v.footer and label.points[1][1]=="TOPRIGHT" and label.points[1][3]=="TOPRIGHT" and label.points[1][4]==-8 and label.points[1][5]==-8 and visibleText.value=="Native")
    else
        assert(label.parent==c)
    end
    local names={"Upper Left","Upper Right","Lower Left","Lower Right"}
    for index,anchor in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do
        assert(corner.format(index)==names[index])
        corner.set(index)
        assert(corner.get()==index and v.db.coordinateCorner==index)
        if location then
            local p=visibleText.points[1]
            assert(#visibleText.points==1)
            assert(p[1]==anchor and p[3]==anchor and p[2]==v.footer)
            assert(p[4]==(index%2==0 and -8 or 8) and p[5]==(index<=2 and -8 or 8))
            assert(visibleText.vertical..visibleText.horizontal==anchor and visibleText.value=="Native")
        end
        assert(map.ZoomOut.points[1][5]==(location and index==4 and 36 or 12))
    end
    corner.set(5)
    corner.set(1.5)
    assert(corner.get()==4)
    corner.set(2)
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
    if native then
        assert(v.title==env.MinimapZoneText and v.clock==env.TimeManagerClockTicker and not clock)
        assert(v.money.value=="|cffffd10012|r |A:coin-gold:11:11|a  |cffd8d8e03|r |A:coin-silver:11:11|a  |cffe5a16c4|r |A:coin-copper:11:11|a")
        time="10:47"
        v.clock:SetText(time)
        v.title:SetText("Client zone")
        fire("ZONE_CHANGED")
        assert(v.title.value=="Client zone" and v.clock.value=="10:47" and #queue==0)
    else
        assert(v.money.value:find("12|r") and clock)
    end
    assert(not v.mover.visible and not opened)
    if not native then assert(v.money.value:find("coin%-gold:11:11")) end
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
    if os.getenv("MM_BENCH")=="1" and location=="container" then
        local attaches, writes, originalAttach, originalBalance = 0,0,ns.Attach,ns.Balance
        ns.Attach=function(...) attaches=attaches+1 return originalAttach(...) end
        ns.Balance=function(...) writes=writes+1 return originalBalance(...) end
        local function workload(label,n,action)
            collectgarbage("collect")
            local mem=collectgarbage("count")
            collectgarbage("stop")
            attaches,writes=0,0
            local start=os.clock()
            for i=1,n do action(i) end
            local elapsed=os.clock()-start
            local allocated=collectgarbage("count")-mem
            collectgarbage("restart")
            assert(not violation)
            print(string.format("%s n=%d attach=%d balance=%d ms=%.2f KiB=%.1f", label,n,attaches,writes,elapsed*1000,allocated))
        end
        workload("idle",1000,flush)
        workload("move",1000,function() fire("PLAYER_STARTED_MOVING") fire("PLAYER_STOPPED_MOVING") end)
        workload("money",1000,function() amount=amount+1 fire("PLAYER_MONEY") flush() end)
        workload("burst",100,function()
            for i=1,10 do amount=amount+1 fire("PLAYER_MONEY") fire("ZONE_CHANGED") end
            flush()
        end)
        workload("combat",500,function()
            combat=true fire("PLAYER_REGEN_DISABLED")
            combat=false fire("PLAYER_REGEN_ENABLED") flush()
        end)
        enable.set(false)
        workload("disabled",1000,function() fire("PLAYER_MONEY") flush() end)
        enable.set(true)
        ns.Attach,ns.Balance=originalAttach,originalBalance
    end
    local count,attach=0,ns.Attach
    ns.Attach=function(...) count=count+1 return attach(...) end
    local bags,options,other=frame(),frame(),frame()
    local windows={bags,options,other}
    bags.selection,options.selection,other.selection="slot","slider","row"
    local focus,bindings
    local function takeFocus(owner)
        focus=owner
        bindings={A=owner,Back=owner,selection=owner.selection}
        owner.bindings=bindings
    end
    local function unchanged(owner,snapshot)
        assert(not violation and focus==owner and bindings==snapshot)
        assert(owner.bindings==snapshot and bindings.selection==owner.selection)
        assert(bindings.A==owner and bindings.Back==owner and not opened)
    end
    -- Bind the mock APIs to the same state that passive callbacks must preserve.
    local function steal(self)
        focus=self
        reject(nil,"SetFocus")
    end
    methods.SetFocus=steal
    rawset(env,"SetOverrideBinding",function(owner)
        bindings.A=owner
        reject(nil,"SetOverrideBinding")
    end)
    rawset(env,"GetBindingKey",function()
        reject(nil,"GetBindingKey")
    end)
    rawset(env,"ClearOverrideBindings",function()
        bindings.Back=nil
        reject(nil,"ClearOverrideBindings")
    end)
    for i,owner in ipairs(windows) do
        takeFocus(owner)
        local before=bindings
        settings["Panel Width"].set(219)
        enable.set("bad")
        assert(settings["Panel Width"].get()==280 and enable.get() and not violation,owner)
        fire("ZONE_CHANGED")
        amount=amount+1
        fire("PLAYER_MONEY")
        fire("PLAYER_MONEY")
        assert(#queue==1)
        unchanged(owner,before)
        local nextOwner=windows[i%3+1]
        takeFocus(nextOwner)
        local after=bindings
        flush()
        unchanged(nextOwner,after)
        assert(before.A==owner and before.Back==owner)
    end
    assert(count==0)
    local snapshot=bindings
    for _,mode in ipairs({"useGamepadUI","rotateMinimap","useGamepadUI"}) do
        fire("CVAR_UPDATE",mode)
        flush()
        unchanged(windows[1],snapshot)
    end
    enable.set(false)
    unchanged(windows[1],snapshot)
    enable.set(true)
    unchanged(windows[1],snapshot)
    for key,fault in pairs({
        SetFocus=function() map:SetFocus() end,
        SetOverrideBinding=function() env.SetOverrideBinding(map) end,
        ClearOverrideBindings=function() env.ClearOverrideBindings(bags) end,
        GetBindingKey=function() env.GetBindingKey("PAD1") end,
    }) do
        assert(not pcall(fault) and violation==key)
        violation=nil
        assert(pcall(unchanged,bags,snapshot)==(key=="GetBindingKey"))
        takeFocus(windows[1])
        snapshot=bindings
    end
    -- Let subsequent unexpected reads fail at lookup again.
    methods.SetFocus=nil
    for _,key in ipairs({"SetOverrideBinding","ClearOverrideBindings","GetBindingKey"}) do
        rawset(env,key,nil)
    end
    assert(v.money.value:find("e5a16c7|r") or os.getenv("MM_BENCH")=="1")
    ns.Attach=attach
    if native then
        local function checkBalance()
            local width,size=settings["Panel Width"],settings["Font Size"]
            width.set(274)
            size.set(14)
            assert(v.stacked,"balance should stack at 274 x 14")
            for font=9,22 do
                size.set(font)
                for pixels=220,600 do
                    width.set(pixels)
                    local full = pixels-4
                    local clock = math.max(full*.32,v.clock:GetUnboundedStringWidth()+18)
                    local fits = v.money:GetUnboundedStringWidth() <= full-clock-60
                    assert(v.stacked==(not fits))
                    assert(v.money:GetStringHeight() <= v.infoHeight-(v.stacked and v.header.height-1 or 0))
                end
            end
            width.set(280)
            size.set(12)
            local measure=v.money.GetUnboundedStringWidth
            local limit=v.money:GetWidth()
            local length=limit
            v.money.GetUnboundedStringWidth=function() return length end
            assert(not ns.UpdateBalance(v) and not v.stacked)
            length=limit+1
            assert(ns.UpdateBalance(v))
            ns.ArrangeStats(v)
            assert(v.stacked and not ns.UpdateBalance(v))
            length=limit
            assert(ns.UpdateBalance(v))
            ns.ArrangeStats(v)
            assert(not v.stacked)
            v.money.GetUnboundedStringWidth=measure
            ns.RefreshPanel()
        end

        local function checkOwnership()
            local square=map.mask
            map:SetMaskTexture("newOwner")
            ns.RefreshPanel()
            assert(map.mask=="newOwner","refresh reclaimed external mask")
            enable.set(false)
            assert(map.mask=="newOwner","disable lost external mask")
            map:SetMaskTexture("round")
            enable.set(true)
            ns.RefreshPanel()
            assert(map.mask==square)
            enable.set(false)
            assert(map.mask=="round")
            map.GetMaskTexture=false
            enable.set(true)
            assert(map.mask==square)
            enable.set(false)
            assert(map.mask==[[Textures\MinimapMask]])
            map.GetMaskTexture=nil
            map:SetMaskTexture("round")
            enable.set(true)

            local calendar,owner=env.GameTimeFrame,frame()
            local zone=env.MinimapZoneText
            calendar:SetParent(owner)
            calendar:ClearAllPoints()
            calendar:SetPoint("TOP",owner,"TOP",3,4)
            label:ClearAllPoints()
            label:SetPoint("CENTER",c,"CENTER",13,14)
            zone:SetFont("font",18,"")
            zone:SetTextColor(.12,.23,.34)
            ns.RefreshPanel()
            assert(calendar.alpha==1 and not tiles[calendar].texture.visible)
            assert(label.points[1][2]==c and label.points[1][4]==13)
            assert(zone.size==18 and zone:GetTextColor()==.12)
            enable.set(false)
            assert(calendar.parent==owner and calendar.points[1][2]==owner)
            assert(zone.size==18 and zone:GetTextColor()==.12)
            zone:SetFont("font",12,"")
            zone:SetTextColor(1,1,1)
            calendar:SetParent(c)
            calendar:ClearAllPoints()
            calendar:SetPoint("TOP",c,"TOP",6,3)
            label:ClearAllPoints()
            label:SetPoint("TOP",c,"TOP",3,4)
            enable.set(true)
            calendar:SetParent(owner)
            label:SetParent(owner)
            label:ClearAllPoints()
            label:SetPoint("TOP",owner,"TOP",7,8)
            enable.set(false)
            assert(calendar.parent==owner and calendar.points[1][2]==c)
            assert(label.parent==owner and label.points[1][2]==owner)
            assert(visibleText.points[1][2]==label)
            calendar:SetParent(c)
            calendar:ClearAllPoints()
            label:SetParent(c)
            label:ClearAllPoints()
            label:SetPoint("TOP",c,"TOP",3,4)
            enable.set(true)
            local zoom,other=map.ZoomIn,map.ZoomOut
            local a,b,d,x,y=zoom:GetPoint(1)
            zoom:ClearAllPoints()
            zoom:SetPoint(a,b,d,x+7,y)
            other:SetPoint("LEFT",map,"LEFT",18,0)
            enable.set(false)
            assert(zoom:GetNumPoints()==1 and zoom.points[1][4]==x+7,"lost newer zoom offset")
            assert(other:GetNumPoints()==2 and other.points[2][4]==18)
            zoom:ClearAllPoints()
            zoom:SetPoint("BOTTOM",map,"BOTTOM",1,2)
            other:ClearAllPoints()
            env.GameTimeFrame:SetPoint("TOP",c,"TOP",6,3)
            enable.set(true)
            zoom:ClearAllPoints()
            zoom:SetPoint("RIGHT",map,"RIGHT",15,12)
            ns.RefreshPanel()
            assert(zoom.points[1][1]=="RIGHT" and zoom.points[1][4]==15)
            local calendar=env.GameTimeFrame
            calendar:ClearAllPoints()
            calendar:SetPoint("LEFT",v.header,"LEFT",99,0)
            local nested=visibleText
            nested:ClearAllPoints()
            nested:SetPoint("LEFT",v.footer,"LEFT",50,0)
            enable.set(false)
            assert(calendar.points[1][2]==c and calendar.points[1][4]==6)
            assert(nested.points[1][2]==label and nested.points[1][4]==40)
            assert(zoom.points[1][2]==map and zoom.points[1][4]==15)
            enable.set(true)
            enable.set(false)
            assert(zoom.points[1][1]=="RIGHT" and zoom.points[1][4]==15)
            enable.set(true)
        end
        checkBalance()
        checkOwnership()
    end
    settings["Panel Width"].set(220)
    settings["Font Size"].set(22)
    assert(v.title.points[1][4]==4 and c.ZoneTextButton.points[1][4]==2)
    assert(v.stats.height>v.header.height and v.box.width==216)
    local vibe=settings.Vibe
    assert(vibe.get()==(location=="map" and 4 or 1))
    local function checkClass()
        local smoke=v.banners[2].first
        assert(v.banners[2].visible and smoke.r==tint.r and smoke.g==tint.g and smoke.b==tint.b)
    end
    if location=="map" then checkClass() end
    assert(vibe.format(1)=="Default" and vibe.format(2)=="For the Horde" and vibe.format(3)=="For the Alliance")
    vibe.set(2)
    assert(#v.banners==4 and v.banners[1].first.r>v.banners[1].first.b)
    local crest=v.banners[2].last
    assert(crest==v.banners[3].first and crest.r==1 and crest.g<.06 and crest.b<.04)
    assert(v.banners[2].first.r>.9 and v.banners[3].last.r>.9)
    for _,strip in ipairs(v.banners) do assert(strip.blend=="ADD") end
    assert(v.emberShade.visible and v.emberShade.blend=="BLEND" and v.emberShade.alpha==v.banners[2].alpha)
    assert(v.emberShade.allPoints==v.header)
    vibe.set(3)
    assert(not v.emberShade.visible)
    for _,strip in ipairs(v.banners) do assert(strip.blend=="ADD") end
    local edge=0
    for i,strip in ipairs(v.banners) do
        assert(strip.visible and strip.left==edge and strip.height==v.header.height)
        assert(strip.width==216*(strip.right-strip.left) and strip.alpha==1-v.db.transparency/100)
        if i>1 then assert(strip.first==v.banners[i-1].last) end
        edge=strip.right
    end
    local gold=v.banners[2].last
    assert(edge==1 and gold.r>gold.g and gold.g>gold.b and v.banners[1].first.b>.9)
    vibe.set(5)
    assert(vibe.get()==3)
    vibe.set(1)
    for _,strip in ipairs(v.banners) do assert(not strip.visible) end
    vibe.set(3)
    settings["Panel Width"].set(280)
    assert(v.banners[1].visible and v.banners[1].width==276*v.banners[1].right)
    assert(vibe.format(4)=="Class Based")
    vibe.set(4)
    if location then checkClass()
    else
        for _,strip in ipairs(v.banners) do assert(not strip.visible) end
    end
    settings["Font Size"].set(12)
    settings["Preview Mail"].click()
    local cancelled=previewTimer
    settings["Preview Mail"].click()
    assert(cancelled.cancelled and not v.mail.visible)
    settings["Preview Mail"].click()
    cancelled.run()
    assert(v.mail.visible)
    fire("DIEL_CYCLE_CHANGED",false)
    assert(tiles[c.DielFrame].left==32.5/64)
    fire("DIEL_CYCLE_CHANGED",true)
    assert(tiles[c.DielFrame].left==.5/64 and v.mail.visible)
    local envelope=previewTimer
    fire("UPDATE_PENDING_MAIL")
    assert(v.mail.visible and not mail and v.mailPulse:IsPlaying() and v.mailGlow.visible)
    animation.set(false)
    assert(v.mail.visible and not v.mailPulse:IsPlaying() and not v.mailGlow.visible)
    animation.set(true)
    assert(v.mail.visible and v.mailPulse:IsPlaying() and v.mailGlow.visible)
    v.mail.scripts.OnEnter(v.mail)
    assert(env.GameTooltip.value=="Mail preview")
    assert(v.mail.visible)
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
    if native then assert(mailTips>0) end
    mail=false
    fire("UPDATE_PENDING_MAIL")
    assert(not v.mail.visible and not env.GameTooltip.visible and not v.mailPulse:IsPlaying())
    -- No movement, speed or map APIs exist in this simulation.
    label:Hide()
    visibleText:SetText("Updated by client")
    combat=true
    fire("PLAYER_REGEN_DISABLED")
    fire("PLAYER_STARTED_MOVING")
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    assert(v.root.visible and not label.visible and visibleText.value=="Updated by client")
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
    settings["Preview Mail"].click()
    local stale=previewTimer
    assert(v.mailPulse:IsPlaying())
    combat=true
    fire("PLAYER_REGEN_DISABLED")
    enable.set(false)
    stale.run()
    assert(not v.mailPulse:IsPlaying())
    assert(stale.cancelled and not v.envelope)
    assert(v.root.visible and (not clock or clock.cancelled))
    assert(not callbacks["MenuProxy.OnShow"] and not callbacks["MenuProxy.OnHide"])
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    if native then
        assert(env.TimeManagerClockTicker.parent==env.TimeManagerClockButton)
        assert(env.MinimapZoneText.parent==c.ZoneTextButton and env.MinimapZoneText.points[1][1]=="CENTER")
    end
    assert(visibleText.horizontal=="CENTER" and visibleText.vertical=="MIDDLE")
    if visibleText~=label then
        local p=visibleText.points[1]
        assert(visibleText.parent==label and p[1]=="LEFT" and p[2]==label and p[4]==40)
    end
    assert(label.parent==c and label.points[1][1]=="TOP" and label.points[1][5]==4)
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
    local owner=frame()
    local priorButton=env.TimeManagerClockButton
    env.TimeManagerClockButton=false
    env.MinimapCluster.DielFrame=false
    enable.set(true)
    assert(v.clock==v.clockFallback and clock and not clock.cancelled)
    env.TimeManagerClockButton=priorButton
    fire("ADDON_LOADED","Blizzard_TimeManager")
    flush()
    if native then assert(v.clock==env.TimeManagerClockTicker and clock.cancelled) end
    time="9:45 PM"
    amount=1034544
    ns.RefreshPanel()
    assert(v.clock==v.clockFallback and v.clock.value==time and priorButton.mouse)
    assert(v.money.value=="|cffffd100103|r |A:coin-gold:11:11|a  |cffd8d8e045|r |A:coin-silver:11:11|a  |cffe5a16c44|r |A:coin-copper:11:11|a")
    assert(v.clockWidth==v.box.width*.32 and v.stats.height==24)
    env.GameTimeFrame:SetSize(33,33)
    env.GameTimeFrame:SetScale(1.25)
    c.Tracking:SetParent(owner)
    fire("PLAYER_MONEY")
    enable.set(false)
    flush()
    assert(not v.root.visible and not violation)
    assert(c.Tracking:GetParent()==owner and env.GameTimeFrame:GetWidth()==33)
    assert(env.GameTimeFrame:GetScale()==1.25)
    for _,key in ipairs({"SetFocus","GetBindingKey","SetOverrideBinding","ClearOverrideBindings","EnableGamePadButton","hooksecurefunc"}) do
        assert(not pcall(function() return env[key]() end) and violation==key)
        violation=nil
    end
    assert(not pcall(function() map:SetFocus() end) and violation=="SetFocus")
    return env.MelotechMinimapDB
end
local db=simulate(nil,true,"container")
db.coordinateCorner=3
db.mailAnimation=false
simulate(db,false,"map")
local migrated=simulate({streamer=true,enabled=true,width=0,coordinateCorner=99,red=98/2.55,green=181/2.55,blue=212/2.55},true)
assert(migrated.red==147/255*100 and migrated.blue==206/255*100)
print("Minimap lifecycle, geometry, readouts, Edit Mode, combat, recovery and input checks passed")
