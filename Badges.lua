local addon, ns = ...
local db, badges, queued = nil, {}, false
local tiles={WARRIOR=0,MAGE=1,ROGUE=2,DRUID=3,HUNTER=4,SHAMAN=5,PRIEST=6,WARLOCK=7,PALADIN=8}
local events = CreateFrame("Frame")
local function note(msg) print("|cffffcf72职业徽章|r  "..msg) end
local function readable(x) return not issecretvalue or not issecretvalue(x) end
local function friendly(unit) return UnitIsFriend("player",unit) and UnitIsConnected(unit) end

ns.units = {"player","target","party","focus"}
ns.labels = {player="自己", target="目标", party="小队", focus="焦点"}
ns.keys = {"Left","Right","ShiftLeft","ShiftRight","CtrlLeft","CtrlRight","AltLeft","AltRight"}
ns.actions = {"none","inspect","trade","tell","invite","request","copy"}
ns.text = {none="无操作", inspect="查看装备", trade="发起交易", tell="密语", invite="邀请入队", request="申请入队", copy="复制姓名"}
local defaults = {Left="inspect", Right="trade", ShiftLeft="tell", CtrlLeft="invite", CtrlRight="request", AltLeft="copy"}

function ns.resetClicks()
    db.binds = {}
    for _,k in ipairs(ns.keys) do db.binds[k] = defaults[k] or "none" end
end

function ns.resetUnit(k)
    db[k] = {angle=(k=="player" or k=="party") and 42 or 138,
        radius=k=="party" and 2 or 3, size=k=="party" and 18 or 26, enabled=true}
end

local function unitOf(b)
    if b.kind=="party" then return b.host.unit end
    return b.kind
end

local function resolve(b)
    local unit=unitOf(b)
    if not readable(unit) or not unit or not UnitExists(unit) then return end
    local player=UnitIsPlayer(unit)
    if not readable(player) or not player then return end
    local _,class=UnitClass(unit)
    if not readable(class) or not class then return end
    return unit,class
end

local function keyName(k)
    return k:gsub("Left","左键"):gsub("Right","右键"):gsub("Shift","Shift + "):gsub("Ctrl","Ctrl + "):gsub("Alt","Alt + ")
end
ns.keyName=keyName

local function click(b,button)
    if not db.quickActions or not db.classButtons or not db[b.kind].enabled then return end
    local mod=""
    for _,k in ipairs({"Shift","Ctrl","Alt"}) do
        if _G["Is"..(k=="Ctrl" and "Control" or k).."KeyDown"]() then
            if mod~="" then return end
            mod=k
        end
    end
    local action=db.binds[mod..(button=="LeftButton" and "Left" or "Right")]
    if not action or action=="none" then return end
    local unit=resolve(b)
    if not unit then return end
    local guid=UnitGUID(unit)
    if not readable(guid) or not guid or guid~=b.guid then
        return note("目标已变化，请重新点击。")
    end
    local name=GetUnitName(unit,true)
    if not readable(name) or not name then return end
    if action=="copy" then return ns.copyName(name) end
    if UnitIsUnit(unit,"player") then
        if action=="inspect" then ToggleCharacter("PaperDollFrame") end
        return
    end
    if action=="tell" then return ChatFrame_SendTell(name) end
    if InCombatLockdown() then return note("请脱战后操作。") end
    if action=="inspect" then
        if CanInspect(unit) and CheckInteractDistance(unit,1) then return InspectUnit(unit) end
        return note("无法查看装备，请靠近可查看的玩家。")
    end
    if not friendly(unit) then return note("仅支持在线友方玩家。") end
    if action=="trade" then
        if not CheckInteractDistance(unit,2) then return note("请靠近交易对象。") end
        local trade=InitiateTrade or (C_TradeInfo and C_TradeInfo.InitiateTrade)
        if trade then return trade(unit) end
    elseif action=="invite" or action=="request" then
        if UnitInParty(unit) or UnitInRaid(unit) then return note("已经在同一队伍。") end
        if action=="invite" then
            local invite=(C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
            if invite then return invite(name) end
        else
            local request=RequestInviteFromUnit or (C_PartyInfo and C_PartyInfo.RequestInviteFromUnit)
            if request then return request(unit) end
        end
    end
    note("此操作请使用头像右键菜单。")
end

local function tooltip(b)
    local unit,class=resolve(b)
    if not unit then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    GameTooltip:SetText(LOCALIZED_CLASS_NAMES_MALE[class] or class)
    local own=UnitIsUnit(unit,"player")
    for _,key in ipairs(ns.keys) do
        local a=db.binds[key]
        if a~="none" and (not own or a=="inspect" or a=="copy") then
            GameTooltip:AddDoubleLine(keyName(key),own and a=="inspect" and "角色面板" or ns.text[a],1,.82,.35,1,1,1)
        end
    end
    GameTooltip:Show()
end

-- Concentric discs use only the client's own textures.
local function disc(b,layer,inset,r,g,blue)
    local t=b:CreateTexture(nil,"ARTWORK",nil,layer)
    t:SetPoint("TOPLEFT",b,"TOPLEFT",inset,-inset)
    t:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-inset,inset)
    if r then t:SetColorTexture(r,g,blue,1) end
    local mask=b:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(t)
    t:AddMaskTexture(mask)
    return t
end

-- Animate the artwork only. Keep the button and its hit area stationary.
local function animate(self,dt)
    local a=self.motion
    a.time=a.time+dt
    local t=math.min(1,a.time/a.duration)
    a.scale=a.goal+(a.start-a.goal)*(1-t)^2
    a:SetScale(a.scale)
    if t==1 then self:SetScript("OnUpdate",nil) end
end

local function press(self,down)
    local a=self.motion
    a.start,a.goal,a.time,a.duration=a.scale,down and .86 or 1,0,down and .065 or .12
    self:SetScript("OnUpdate",animate)
    if down then animate(self,.012) end
end

local function release(self)
    if self.motion.goal~=1 then press(self,false) end
end

local function create(host,kind)
    local b=CreateFrame("Button",nil,host)
    b.host,b.kind=host,kind
    b:SetFrameLevel(host:GetFrameLevel()+10)
    local art=CreateFrame("Frame",nil,b)
    b.motion=art
    art.scale,art.goal=1,1
    art:SetPoint("CENTER",b,"CENTER")
    art:EnableMouse(false)
    disc(art,0,0,.10,.065,.035)
    local gold=disc(art,1,1,.90,.70,.31)
    disc(art,2,2,.12,.09,.04)
    b.icon=disc(art,3,2.8)
    b.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    -- Optional ClassicUI Forever ring. Its visible area occupies part of a 64px sheet.
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ClassicUIForever") then
        local ring=art:CreateTexture(nil,"OVERLAY")
        ring:SetAllPoints(art)
        ring:SetTexCoord(3/64,35/64,2/64,34/64)
        if ring:SetTexture("Interface\\AddOns\\ClassicUIForever\\media\\EraMinimapTrackingBorder.blp") then
            gold:Hide()
        else
            ring:Hide()
        end
    end
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnMouseUp",release)
    b:SetScript("OnHide",function(self)
        self:SetScript("OnUpdate",nil)
        self.motion.scale,self.motion.goal=1,1
        self.motion:SetScale(1)
        self.guid=nil
    end)
    b:SetScript("OnMouseDown",function(self,button)
        if button~="LeftButton" and button~="RightButton" then return end
        press(self,true)
        local unit=resolve(self)
        local guid=unit and UnitGUID(unit)
        self.guid=readable(guid) and guid or nil
    end)
    b:SetScript("OnClick",function(self,button)
        local ok=pcall(click,self,button)
        self.guid=nil
        if not ok then note("客户端未允许此操作，请使用头像菜单。") end
    end)
    b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function(self) release(self) GameTooltip:Hide() end)
    badges[host]=b
    return b
end

local function update(host,kind)
    if not host then return end
    local cfg=db[kind]
    local container=host.PlayerFrameContainer or host.TargetFrameContainer
    local portrait=host.portrait or host.Portrait or (container and (container.PlayerPortrait or container.Portrait))
    if not portrait or not db.classButtons or not cfg.enabled then return end
    local b=badges[host] or create(host,kind)
    local unit,class=resolve(b)
    local coords=class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not coords and tiles[class] then
        local x,y=tiles[class]%4/4,math.floor(tiles[class]/4)/4
        coords={x,x+.25,y,y+.25}
    end
    if not unit or not coords then return end
    local angle=math.rad(cfg.angle)
    local radius=portrait:GetWidth()/2+cfg.radius
    b:ClearAllPoints()
    b:SetPoint("CENTER",portrait,"CENTER",radius*math.cos(angle),radius*math.sin(angle))
    b:SetSize(cfg.size,cfg.size)
    b.motion:SetSize(cfg.size,cfg.size)
    b.icon:SetTexCoord(unpack(coords))
    b:EnableMouse(db.quickActions)
    b:Show()
end

function ns.refresh()
    queued=false
    for _,b in pairs(badges) do b:Hide() end
    update(PlayerFrame,"player")
    update(TargetFrame,"target")
    update(FocusFrame,"focus")
    local pool=PartyFrame and PartyFrame.PartyMemberFramePool
    if pool then
        for f in pool:EnumerateActive() do update(f,"party") end
    end
end
local function queue()
    if db and not queued then queued=true C_Timer.After(0,ns.refresh) end
end

-- Avoid double icons without writing ClassIcons' own saved preferences.
local function suppress(frame)
    if db.classButtons then frame:Hide() end
end
function ns.sync()
    for _,name in ipairs({"PlayerFrameClassIcon","TargetFrameClassIcon","FocusFrameClassIcon",
        "PartyFrameClassIcon1","PartyFrameClassIcon2","PartyFrameClassIcon3","PartyFrameClassIcon4"}) do
        local f=_G[name]
        if f then
            if not f.classBadgeHook then f:HookScript("OnShow",suppress) f.classBadgeHook=true end
            suppress(f)
        end
    end
    if not db.classButtons and CLASSICONS_CONFIG then
        for _,k in ipairs({"PlayerFrame","TargetFrame","FocusFrame","PartyFrames"}) do
            local fn=_G["ClassIcons_Update"..k]
            if fn then pcall(fn) end
        end
    end
    ns.refresh()
end

events:SetScript("OnEvent",function(_,event,arg)
    if event=="ADDON_LOADED" then
        if arg~=addon then return end
        ClassBadgeDB=ClassBadgeDB or {classButtons=true,quickActions=true}
        db=ClassBadgeDB
        ns.db=db
        if not db.binds then ns.resetClicks() end
        for _,k in ipairs(ns.units) do if not db[k] then ns.resetUnit(k) end end
    elseif event=="PLAYER_LOGIN" then
        ns.sync()
    elseif event~="UNIT_PORTRAIT_UPDATE" or arg=="target" or arg=="player" or arg=="focus" or (arg and arg:match("^party")) then
        queue()
    end
end)
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED",
    "PLAYER_FOCUS_CHANGED","GROUP_ROSTER_UPDATE","PARTY_MEMBER_ENABLE","UNIT_PORTRAIT_UPDATE","UI_SCALE_CHANGED",
    "PLAYER_REGEN_ENABLED","EDIT_MODE_LAYOUTS_UPDATED"}) do
    pcall(events.RegisterEvent,events,event)
end
