local addon, ns = ...
local db, badges, queued = nil, {}, false
local tiles={WARRIOR=0,MAGE=1,ROGUE=2,DRUID=3,HUNTER=4,SHAMAN=5,PRIEST=6,WARLOCK=7,PALADIN=8}
local events = CreateFrame("Frame")
-- Pick one language for the whole interface. Saved action and unit IDs never change.
local locale=GetLocale and GetLocale() or "enUS"
local function tr(en,cn,tw)
    if locale=="zhCN" then return cn end
    if locale=="zhTW" then return tw end
    return en
end
local L={
    title=tr("ClassBadge","职业徽章","職業徽章"),
    clicks=tr("Shortcuts","点击操作","點擊操作"),
    look=tr("Badges","徽章外观","徽章外觀"),
    names=tr("Name sizes","名字字号","名稱字級"),
    enable=tr("Enable badges","启用职业徽章","啟用職業徽章"),
    show=tr("Show badge","显示所选徽章","顯示所選徽章"),
    size=tr("Icon size","图标大小","圖示大小"),
    sizeHelp=tr("Size 14–40. Hold Shift to adjust by 5.","图标大小为 14–40，按住 Shift 每次调 5 格。","圖示大小為 14–40，按住 Shift 每次調整 5 格。"),
    default=tr("Default","默认","預設"),
    nameHelp=tr("Size 7–18. Click a number to reset it.","字号为 7–18，点击数字恢复默认。","字級為 7–18，點擊數字還原預設值。"),
    quick=tr("Enable click shortcuts","启用徽章快捷操作","啟用徽章快捷操作"),
    left=tr("Left click","左键","左鍵"),
    right=tr("Right click","右键","右鍵"),
    plain=tr("Plain","普通","一般"),
    clickHelp=tr("Choose None to clear a shortcut.","选择「无操作」可取消快捷操作。","選擇「無操作」可取消快捷操作。"),
    resetNames=tr("Reset name sizes","重置名字字号","重設名稱字級"),
    resetClicks=tr("Reset shortcuts","重置点击操作","重設點擊操作"),
    resetBadge=tr("Reset %s badge","重置%s徽章","重設%s徽章"),
    done=tr("Done","完成","完成"),
    partySize=tr("Party name size","小队名字字号","隊伍名稱字級"),
    changed=tr("Target changed. Click again.","目标已变化，请重新点击。","目標已變更，請重新點擊。"),
    combat=tr("Wait until combat ends.","请脱战后操作。","請在離開戰鬥後操作。"),
    inspectRange=tr("Cannot inspect this player. Move closer and try again.","无法查看装备，请靠近玩家后重试。","無法查看裝備，請靠近玩家後再試。"),
    friendly=tr("Only available for friendly players who are online.","仅支持在线友方玩家。","僅限在線上的友方玩家。"),
    tradeRange=tr("Move closer to trade.","请靠近交易对象。","請靠近交易對象。"),
    grouped=tr("You are already in the same group.","已经在同一队伍。","已在同一隊伍中。"),
    menu=tr("Right-click the portrait to use the unit menu.","请右键点击头像，在菜单中操作。","請在頭像上按右鍵，使用選單操作。"),
    blocked=tr("Action blocked. Try the portrait menu.","此操作受限，请使用头像菜单。","此操作受限，請使用頭像選單。"),
    character=tr("Character sheet","角色面板","角色資訊"),
    player=tr("Player","玩家","玩家"),
}
ns.L=L
ns.labels={
    player=tr("Player","自己","自己"), target=tr("Target","目标","目標"),
    targettarget=tr("Target of target","目标的目标","目標的目標"),
    party=tr("Party","小队","隊伍"), focus=tr("Focus","焦点","專注目標"),
}
ns.text={
    none=tr("None","无操作","無操作"), inspect=tr("Inspect","查看装备","查看裝備"),
    trade=tr("Trade","发起交易","提出交易"), tell=tr("Whisper","密语","密語"),
    invite=tr("Invite","邀请入队","邀請入隊"), request=tr("Join group","申请入队","申請入隊"),
    follow=tr("Follow","跟随","跟隨"),
}
local classes={
    WARRIOR=tr("Warrior","战士","戰士"), MAGE=tr("Mage","法师","法師"),
    ROGUE=tr("Rogue","潜行者","盜賊"), DRUID=tr("Druid","德鲁伊","德魯伊"),
    HUNTER=tr("Hunter","猎人","獵人"), SHAMAN=tr("Shaman","萨满祭司","薩滿"),
    PRIEST=tr("Priest","牧师","牧師"), WARLOCK=tr("Warlock","术士","術士"),
    PALADIN=tr("Paladin","圣骑士","聖騎士"),
}

local function note(msg) print("|cffffcf72"..L.title.."|r  "..msg) end
local function readable(x) return not issecretvalue or not issecretvalue(x) end
local function friendly(unit) return UnitIsFriend("player",unit) and UnitIsConnected(unit) end

ns.units = {"player","target","party","focus"}
ns.keys = {"Left","Right","ShiftLeft","ShiftRight","CtrlLeft","CtrlRight","AltLeft","AltRight"}
ns.actions = {"none","inspect","trade","tell","invite","request","follow"}
local defaults = {Left="inspect", Right="trade", ShiftLeft="tell", CtrlLeft="invite", CtrlRight="request"}

function ns.resetClicks()
    db.binds = {}
    for _,k in ipairs(ns.keys) do db.binds[k] = defaults[k] or "none" end
end

function ns.resetUnit(k)
    local cfg=db[k] or {angle=(k=="player" or k=="party") and 42 or 138,
        radius=k=="party" and 2 or 3}
    cfg.size=k=="party" and 18 or 26
    cfg.enabled=true
    db[k]=cfg
end

local function unitOf(b)
    if b.kind=="party" then return b.host.unit end
    return b.token or b.kind
end

local mobs={
    caster={"法系","INV_Misc_Book_09"},
    ranged={"物理远程","INV_Weapon_Bow_02"},
    slime={"软泥怪","INV_Misc_Slime_01"},
    beast={"野兽","Ability_Druid_Maul"},
    undead={"亡灵","Spell_Shadow_RaiseDead"},
    dragon={"龙类","INV_Misc_Head_Dragon_01"},
    demon={"恶魔","Spell_Shadow_SummonFelHunter"},
    elemental={"元素生物","Spell_Nature_ElementalAbsorption"},
    giant={"巨人","Ability_Racial_Avatar"},
    mechanical={"机械","INV_Misc_Gear_01"},
    humanoid={"人型生物","INV_Helmet_03"},
    totem={"图腾","Spell_Nature_StoneClawTotem"},
    melee={"物理近战","Ability_DualWield"},
}
-- Some clients return only a localized name, others also return a type ID.
local creatureRoles={
    [1]="beast",[2]="dragon",[3]="demon",[4]="elemental",[5]="giant",
    [6]="undead",[7]="humanoid",[9]="mechanical",[11]="totem",
    Beast="beast",Dragonkin="dragon",Demon="demon",Elemental="elemental",
    Giant="giant",Undead="undead",Humanoid="humanoid",Mechanical="mechanical",Totem="totem",
    ["野獸"]="beast",["龍類"]="dragon",["龙族"]="dragon",["龍族"]="dragon",
    ["惡魔"]="demon",["元素"]="elemental",["不死族"]="undead",["不死生物"]="undead",
    ["人形生物"]="humanoid",["机械生物"]="mechanical",["機械"]="mechanical",
    ["機械生物"]="mechanical",["圖騰"]="totem",
}
for _,role in ipairs({"beast","dragon","demon","elemental","giant","undead","humanoid","mechanical","totem"}) do
    creatureRoles[mobs[role][1]]=role
end
local roleNames={
    slime={"软泥怪","软浆怪","泥浆怪","淤泥怪","污泥怪","粘液怪","黏液怪","軟泥怪","軟漿怪","泥漿怪","汙泥怪","ooze","slime","sludge"},
    caster={"法師","術士","巫師","牧師","治療師","治療者","醫師","薩滿","巫醫","元素師","咒術師","占卜師","法师","术士","巫师","祭司","牧师","治疗师","治疗者","医师","萨满","施法者","巫医","元素师","咒术师","占卜师","mage","warlock","priest","healer","shaman","sorcerer","wizard"},
    ranged={"弓箭手","弩手","射手","火槍手","槍砲手","擲斧者","火枪手","枪炮手","掷斧者","投斧手","archer","rifleman","sharpshooter","marksman","axethrower"},
    melee={
        "泼毒者","泼读者","喷胆者","吞咽者拉姆斯登",
        "潑毒者","噴膽者","吞嚥者拉姆斯登",
        "venom belcher","bile spewer","ramstein the gorger",
        "戰士","劍士","劍客","鬥士","战士","剑士","剑客","狂战士","刺客","斗士","刀斧手","warrior","swordsman","berserker","assassin",
    },
}
local function namedRole(name,role)
    for _,word in ipairs(roleNames[role]) do
        if name:find(word,1,true) then return true end
    end
end

-- Remember observed attacks only for the current occupant of each portrait.
local function monster(b,unit)
    if b.kind~="target" and b.kind~="focus" then return end
    if not UnitCanAttack or not UnitCreatureType then return end
    local hostile=UnitCanAttack("player",unit)
    local controlled=UnitPlayerControlled and UnitPlayerControlled(unit)
    if not readable(hostile) or not hostile or not readable(controlled) or controlled then return end
    local creature,creatureID=UnitCreatureType(unit)
    if not readable(creature) then creature=nil end
    if not readable(creatureID) then creatureID=nil end
    local guid=UnitGUID(unit)
    if not readable(guid) then guid=nil end
    if not guid or b.mobGUID~=guid then
        b.mobGUID,b.observed=guid,nil
    end
    local name=UnitName(unit)
    name=readable(name) and name and name:lower() or ""
    -- Oozes can be untyped. Keep their icon even when they cast or swing.
    if namedRole(name,"slime") or (creature and namedRole(creature:lower(),"slime")) then
        return unit,nil,"slime",creature
    end
    local _,class=UnitClass(unit)
    if not readable(class) then class=nil end
    local family=creatureRoles[creatureID] or creatureRoles[creature]
    local role=b.observed
    if role~="caster" and role~="ranged" then
        if namedRole(name,"caster") then role="caster"
        elseif namedRole(name,"ranged") then role="ranged"
        elseif family=="beast" then role="beast"
        elseif class=="MAGE" or class=="PRIEST" or class=="WARLOCK" then role="caster"
        elseif namedRole(name,"melee") then role="melee"
        elseif family and family~="humanoid" then role=family
        else role=role or family end
    end
    return unit,nil,role,creature
end

local function resolve(b,includeMobs)
    local unit=unitOf(b)
    if not readable(unit) or not unit or not UnitExists(unit) then return end
    local player=UnitIsPlayer(unit)
    if not readable(player) then return end
    if not player then
        if includeMobs then return monster(b,unit) end
        return
    end
    local _,class=UnitClass(unit)
    if not readable(class) or not class then return end
    return unit,class
end

local function keyName(k)
    local mod,side=k:match("^(.-)(Left)$")
    if not mod then mod,side=k:match("^(.-)(Right)$") end
    return (mod=="" and "" or mod.." + ")..(side=="Left" and L.left or L.right)
end
ns.keyName=keyName

-- Recheck on input in case the unit changed before the queued refresh.
local function interactive(unit)
    if not unit or not db.quickActions then return false end
    if unit=="player" then return true end
    local friend=UnitIsFriend("player",unit)
    local attackable=UnitCanAttack("player",unit)
    return readable(friend) and friend and readable(attackable) and not attackable or false
end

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
    if not interactive(unit) then return end
    local guid=UnitGUID(unit)
    if not readable(guid) or not guid or guid~=b.guid then
        return note(L.changed)
    end
    local name=GetUnitName(unit,true)
    if not readable(name) or not name then return end
    if UnitIsUnit(unit,"player") then
        if action=="inspect" then ToggleCharacter("PaperDollFrame") end
        return
    end
    if action=="tell" then return ChatFrame_SendTell(name) end
    if InCombatLockdown() then return note(L.combat) end
    if action=="inspect" then
        if CanInspect(unit) and CheckInteractDistance(unit,1) then return InspectUnit(unit) end
        return note(L.inspectRange)
    end
    if not friendly(unit) then return note(L.friendly) end
    if action=="trade" then
        if not CheckInteractDistance(unit,2) then return note(L.tradeRange) end
        local trade=InitiateTrade or (C_TradeInfo and C_TradeInfo.InitiateTrade)
        if trade then return trade(unit) end
    elseif action=="follow" then
        if FollowUnit then return FollowUnit(unit) end
    elseif action=="invite" or action=="request" then
        if UnitInParty(unit) or UnitInRaid(unit) then return note(L.grouped) end
        if action=="invite" then
            local invite=(C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
            if invite then return invite(name) end
        else
            local request=RequestInviteFromUnit or (C_PartyInfo and C_PartyInfo.RequestInviteFromUnit)
            if request then return request(unit) end
        end
    end
    note(L.menu)
end

local function tooltip(b)
    local unit,class=resolve(b)
    if not interactive(unit) then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    GameTooltip:SetText(classes[class] or L.player)
    local own=UnitIsUnit(unit,"player")
    for _,key in ipairs(ns.keys) do
        local a=db.binds[key]
        if a~="none" and (not own or a=="inspect") then
            GameTooltip:AddDoubleLine(keyName(key),own and a=="inspect" and L.character or ns.text[a],1,.82,.35,1,1,1)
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
    a.start,a.goal,a.time,a.duration=a.scale,down and .95 or 1,0,down and .065 or .12
    self:SetScript("OnUpdate",animate)
    if down then animate(self,.012) end
end

local function release(self)
    if self.motion.goal~=1 then press(self,false) end
end

-- Mirror the finished frame tint, including per-frame theme exceptions.
-- Only the metal rim changes, never the class artwork or button hit area.
local function matchRim(b,container)
    if not b.rim then return end
    local source=container and container.FrameTexture or b.host.FrameTexture or b.host.Texture
    if not source or not source.GetVertexColor or not source.IsDesaturated then return end
    if b.tintSource==source then return end
    b.tintSource=source
    local function repaint()
        if b.tintSource~=source then return end
        local r,g,blue=source:GetVertexColor()
        local gray=source:IsDesaturated()
        if readable(r) and readable(g) and readable(blue) and readable(gray) then
            b.rim:SetDesaturated(gray)
            b.rim:SetVertexColor(r,g,blue)
        end
    end
    repaint()
    hooksecurefunc(source,"SetVertexColor",repaint)
    hooksecurefunc(source,"SetDesaturated",repaint)
end

local function create(host,kind,token)
    local b=CreateFrame("Button",nil,host)
    b.host,b.kind,b.token=host,kind,token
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
    -- Optional ClassicUI Forever ring. Its visible area occupies part of a 64px sheet.
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ClassicUIForever") then
        local ring=art:CreateTexture(nil,"OVERLAY")
        ring:SetAllPoints(art)
        ring:SetTexCoord(3/64,35/64,2/64,34/64)
        if ring:SetTexture("Interface\\AddOns\\ClassicUIForever\\media\\EraMinimapTrackingBorder.blp") then
            gold:Hide()
            b.rim=ring
        else
            ring:Hide()
        end
    end
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnMouseUp",release)
    b:SetScript("OnHide",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        self:SetScript("OnUpdate",nil)
        self.motion.scale,self.motion.goal=1,1
        self.motion:SetScale(1)
        self.guid=nil
    end)
    b:SetScript("OnMouseDown",function(self,button)
        if button~="LeftButton" and button~="RightButton" then return end
        self.guid=nil
        local unit=resolve(self)
        if not interactive(unit) then return end
        local guid=UnitGUID(unit)
        if not readable(guid) or not guid then return end
        self.guid=guid
        press(self,true)
    end)
    b:SetScript("OnClick",function(self,button)
        if not self.guid then return end
        local ok=pcall(click,self,button)
        self.guid=nil
        if not ok then note(L.blocked) end
    end)
    b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function(self) release(self) GameTooltip:Hide() end)
    badges[host]=b
    return b
end

local function portraitOf(host)
    if not host then return end
    local container=host.PlayerFrameContainer or host.TargetFrameContainer
    return host.portrait or host.Portrait or (container and (container.PlayerPortrait or container.Portrait)),container
end

-- Style the existing name strings individually. Never change a shared font.
local originalSizes,baseSizes={},{}
local function resizeName(host,kind)
    if not host then return end
    local content=host.TargetFrameContent or host.PlayerFrameContent
    local main=content and (content.TargetFrameContentMain or content.PlayerFrameContentMain)
    local name=(kind=="player" and PlayerName) or (main and main.Name) or host.Name or host.name
    if not name or type(name)=="string" or not name.GetFont then return end
    local file,height,flags=name:GetFont()
    if not file or not height then return end
    local size=db.nameSizes[kind]
    local original=originalSizes[name]
    baseSizes[kind]=original or height
    if size then
        originalSizes[name]=original or height
        if height~=size then name:SetFont(file,size,flags) end
    elseif original then
        name:SetFont(file,original,flags)
        originalSizes[name]=nil
    end
end

function ns.nameSize(kind)
    return db.nameSizes[kind] or math.floor((baseSizes[kind] or (kind=="party" and 9 or 11))+.5)
end

function ns.setNameSize(kind,value)
    db.nameSizes[kind]=value and math.max(7,math.min(18,math.floor(value))) or nil
    ns.refresh()
end

local function update(host,kind,token)
    local cfg=db[kind]
    local portrait,container=portraitOf(host)
    if not portrait or not db.classButtons or not cfg.enabled then return end
    local width=portrait:GetWidth()
    if width<=0 then return end
    local scale,angle=1,cfg.angle
    if token=="targettarget" then
        -- Mirror below the aura row. Work in the main portrait's coordinates
        -- so the rim, hit area and radial offset scale together.
        local main=portraitOf(TargetFrame)
        local reference=main and main:GetWidth()
        if not reference or reference<=0 then return end
        scale,angle=width/reference,-angle
    end
    local b=badges[host] or create(host,kind,token)
    local unit,class,role=resolve(b,true)
    b.watching=unit and not class and role~="slime" and b.mobGUID or nil
    local coords=class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not coords and tiles[class] then
        local x,y=tiles[class]%4/4,math.floor(tiles[class]/4)/4
        coords={x,x+.25,y,y+.25}
    end
    if not unit or not (coords or role) then b:Hide() return end
    angle=math.rad(angle)
    local radius=width/(2*scale)+cfg.radius
    b:SetScale(scale)
    b:ClearAllPoints()
    b:SetPoint("CENTER",portrait,"CENTER",radius*math.cos(angle),radius*math.sin(angle))
    b:SetSize(cfg.size,cfg.size)
    b.motion:SetSize(cfg.size,cfg.size)
    matchRim(b,container)
    if role then
        b.icon:SetTexture("Interface\\Icons\\"..mobs[role][2])
        b.icon:SetTexCoord(.07,.93,.07,.93)
        b:EnableMouse(false)
    else
        b.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        b.icon:SetTexCoord(unpack(coords))
        b:EnableMouse(interactive(unit))
    end
    b:Show()
end

-- A ranged attack or a magical cast is stronger evidence than a melee swing.
local function observeAttack()
    local _,event,_,source,_,_,_,_,_,_,_,_,_,school=CombatLogGetCurrentEventInfo()
    if not readable(event) or not readable(source) or not source then return end
    local role
    if event=="RANGE_DAMAGE" or event=="RANGE_MISSED" then role="ranged"
    elseif event=="SPELL_CAST_START" and readable(school) and school and school>1 then role="caster"
    elseif event=="SWING_DAMAGE" or event=="SWING_MISSED" then role="melee"
    else return end
    for host,b in pairs(badges) do
        if b.watching==source and (not b.observed or (b.observed=="melee" and role~="melee")) then
            b.observed=role
            update(host,b.kind,b.token)
        end
    end
end

local function refreshToT()
    local host=(TargetFrame and TargetFrame.totFrame) or TargetFrameToT
    if host and badges[host] then
        badges[host].watching=nil
        badges[host]:Hide()
    end
    resizeName(host,"targettarget")
    update(host,"target","targettarget")
end

function ns.refresh()
    queued=false
    for _,b in pairs(badges) do b.watching=nil b:Hide() end
    resizeName(PlayerFrame,"player")
    resizeName(TargetFrame,"target")
    resizeName(FocusFrame,"focus")
    update(PlayerFrame,"player")
    update(TargetFrame,"target")
    refreshToT()
    update(FocusFrame,"focus")
    local pool=PartyFrame and PartyFrame.PartyMemberFramePool
    if pool then
        for f in pool:EnumerateActive() do
            resizeName(f,"party")
            update(f,"party")
        end
    else
        for i=1,4 do resizeName(_G["PartyMemberFrame"..i],"party") end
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
    if event=="COMBAT_LOG_EVENT_UNFILTERED" then
        observeAttack()
    elseif event=="ADDON_LOADED" then
        if arg~=addon then return end
        ClassBadgeDB=ClassBadgeDB or {classButtons=true,quickActions=true}
        db=ClassBadgeDB
        ns.db=db
        db.portraits3D=nil
        db.nameSizes=db.nameSizes or {}
        if not db.binds then ns.resetClicks() end
        for _,key in ipairs(ns.keys) do
            if not ns.text[db.binds[key]] then db.binds[key]="none" end
        end
        for _,k in ipairs(ns.units) do if not db[k] then ns.resetUnit(k) end end
    elseif event=="PLAYER_LOGIN" then
        ns.sync()
    elseif event=="PLAYER_ENTERING_WORLD" or event=="GROUP_ROSTER_UPDATE" or event=="EDIT_MODE_LAYOUTS_UPDATED" then
        queue()
        -- Let the default UI or a replacement skin finish its font layout.
        if db and next(db.nameSizes) then C_Timer.After(.2,queue) end
    elseif event=="UNIT_FACTION" then
        if arg=="target" or arg=="targettarget" or arg=="focus" or arg=="player" then queue() end
    elseif event=="UNIT_TARGET" then
        if arg=="target" and db and not queued then refreshToT() end
    elseif event=="UNIT_PORTRAIT_UPDATE" and arg=="targettarget" then
        if db and not queued then refreshToT() end
    elseif event~="UNIT_PORTRAIT_UPDATE" or arg=="target" or arg=="player" or arg=="focus" or (arg and arg:match("^party")) then
        queue()
    end
end)
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED",
    "PLAYER_FOCUS_CHANGED","UNIT_FACTION","UNIT_TARGET","GROUP_ROSTER_UPDATE","PARTY_MEMBER_ENABLE","UNIT_PORTRAIT_UPDATE","UI_SCALE_CHANGED",
    "PLAYER_REGEN_ENABLED","EDIT_MODE_LAYOUTS_UPDATED"}) do
    pcall(events.RegisterEvent,events,event)
end

if CombatLogGetCurrentEventInfo then
    pcall(events.RegisterEvent,events,"COMBAT_LOG_EVENT_UNFILTERED")
end
