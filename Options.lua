local _,ns=...
local L=ns.L
local function panel(id,title,w,h)
    local p=CreateFrame("Frame",id,UIParent,"BasicFrameTemplateWithInset")
    p:SetSize(w,h)
    p:SetPoint("CENTER")
    p:SetFrameStrata("DIALOG")
    p.TitleText:SetText(title)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",p.StartMoving)
    p:SetScript("OnDragStop",p.StopMovingOrSizing)
    tinsert(UISpecialFrames,id)
    return p
end

local options,refreshOptions
local function build()
    local db=ns.db
    local p=panel("ClassBadgeOptions",L.title,344,340)
    local unit,tabName="player","clicks"
    local readers={}
    local function refresh()
        for _,fn in ipairs(readers) do fn() end
    end
    refreshOptions=refresh
    local function watch(fn) readers[#readers+1]=fn end
    local function label(parent,x,y,text)
        local l=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        l:SetPoint("TOPLEFT",x,-y)
        l:SetText(text)
        return l
    end
    local function button(parent,x,y,w,fn)
        local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
        b:SetSize(w,25)
        b:SetPoint("TOPLEFT",x,-y)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnClick",function(_,key)
            fn(key)
            refresh()
        end)
        return b
    end
    local function page()
        local f=CreateFrame("Frame",nil,p)
        f:SetAllPoints(p)
        return f
    end
    local look,actions,frames=page(),page(),page()
    local clickTab=button(p,18,36,100,function() tabName="clicks" end)
    local lookTab=button(p,122,36,100,function() tabName="look" end)
    local frameTab=button(p,226,36,100,function() tabName="frames" end)
    local function title(text,active)
        return (active and "|cffffd477" or "|cffb5b5b5")..text.."|r"
    end
    watch(function()
        clickTab:SetText(title(L.clicks,tabName=="clicks"))
        lookTab:SetText(title(L.look,tabName=="look"))
        frameTab:SetText(title(L.names,tabName=="frames"))
        look:SetShown(tabName=="look")
        actions:SetShown(tabName=="clicks")
        frames:SetShown(tabName=="frames")
    end)
    local function check(parent,x,y,text,get,set)
        local c=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate")
        c:SetSize(25,25)
        c:SetPoint("TOPLEFT",x,-y)
        label(parent,x+27,y+6,text)
        c:SetScript("OnClick",function()
            set(not get())
            ns.sync()
            refresh()
        end)
        watch(function() c:SetChecked(get()) end)
    end
    check(look,18,73,L.enable,function() return db.classButtons end,function(v) db.classButtons=v end)
    check(look,179,73,L.show,function() return db[unit].enabled end,function(v) db[unit].enabled=v end)
    local function tab(k,i)
        local btn=button(look,18+(i-1)*78,108,74,function() unit=k end)
        watch(function() btn:SetText(title(ns.labels[k],unit==k)) end)
    end
    for i,k in ipairs(ns.units) do tab(k,i) end
    label(look,27,160,L.size)
    local number=label(look,177,160,"")
    number:SetWidth(70)
    number:SetJustifyH("CENTER")
    local function adjustSize(delta)
        local value=db[unit].size+delta*(IsShiftKeyDown() and 5 or 1)
        db[unit].size=math.max(14,math.min(40,value))
        ns.refresh()
    end
    button(look,131,154,36,function() adjustSize(-1) end):SetText("-")
    button(look,258,154,36,function() adjustSize(1) end):SetText("+")
    watch(function() number:SetText(db[unit].size) end)
    label(look,21,197,"|cffbcbcbc"..L.sizeHelp.."|r")
    local function nameRow(i,k)
        local y=78+36*(i-1)
        label(frames,24,y+6,ns.labels[k])
        local function adjust(delta)
            ns.setNameSize(k,ns.nameSize(k)+delta)
        end
        button(frames,140,y,36,function() adjust(-1) end):SetText("-")
        local value=button(frames,181,y,74,function() ns.setNameSize(k,nil) end)
        button(frames,260,y,36,function() adjust(1) end):SetText("+")
        watch(function() value:SetText(db.nameSizes[k] or L.default) end)
    end
    nameRow(1,"player")
    nameRow(2,"target")
    nameRow(3,"targettarget")
    nameRow(4,"party")
    nameRow(5,"focus")
    label(frames,21,262,"|cffbcbcbc"..L.nameHelp.."|r")
    check(actions,18,73,L.quick,function() return db.quickActions end,function(v) db.quickActions=v end)
    label(actions,110,109,L.left)
    label(actions,232,109,L.right)
    local function bind(key,x,y)
        local menu=CreateFrame("DropdownButton",nil,actions,"WowStyle1DropdownTemplate")
        menu:SetWidth(114)
        menu:SetPoint("TOPLEFT",x,-y)
        menu:SetupMenu(function(_,root)
            for _,action in ipairs(ns.actions) do
                root:CreateRadio(ns.text[action],
                    function() return db.binds[key]==action end,
                    function() db.binds[key]=action end)
            end
        end)
        watch(function() if tabName=="clicks" then menu:GenerateMenu() end end)
    end
    for i,mod in ipairs({"","Shift","Ctrl","Alt"}) do
        local y=128+31*(i-1)
        label(actions,24,y+6,mod=="" and L.plain or mod)
        bind(mod.."Left",87,y)
        bind(mod.."Right",209,y)
    end
    label(actions,21,262,"|cffbcbcbc"..L.clickHelp.."|r")
    local reset=button(p,18,295,150,function()
        if tabName=="frames" then
            db.nameSizes={}
        elseif tabName=="clicks" then ns.resetClicks()
        else ns.resetUnit(unit) end
        ns.refresh()
    end)
    watch(function() reset:SetText(tabName=="frames" and L.resetNames or tabName=="clicks" and L.resetClicks or L.resetBadge:format(ns.labels[unit])) end)
    button(p,207,295,116,function() p:Hide() end):SetText(L.done)
    p:SetScript("OnShow",function()
        tabName="clicks"
        refresh()
    end)
    refresh()
    return p
end

SLASH_CLASSBADGE1="/badge"
SLASH_CLASSBADGE2="/classbadge"
SlashCmdList.CLASSBADGE=function()
    if not ns.db then return end
    if not options then options=build() else options:SetShown(not options:IsShown()) end
end

SLASH_CLASSBADGEPARTYSIZE1="/cbname"
SlashCmdList.CLASSBADGEPARTYSIZE=function(msg)
    if not ns.db then return end
    local size=tonumber(msg)
    if size or msg=="reset" then ns.setNameSize("party",size) end
    if refreshOptions then refreshOptions() end
    print(L.partySize,ns.db.nameSizes.party or L.default)
end
