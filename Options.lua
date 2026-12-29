local _,ns=...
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

local copy
function ns.copyName(name)
    if not copy then
        copy=panel("ClassBadgeNameCopy","按 Ctrl+C 复制姓名",300,86)
        local box=CreateFrame("EditBox",nil,copy,"InputBoxTemplate")
        box:SetSize(256,26)
        box:SetPoint("CENTER",0,-10)
        box:SetScript("OnEscapePressed",function() copy:Hide() end)
        copy.box=box
    end
    copy:Show()
    copy.box:SetText(name)
    copy.box:SetFocus()
    copy.box:HighlightText()
end

local options
local function build()
    local db=ns.db
    local p=panel("ClassBadgeOptions","职业徽章  ·  ClassBadge",344,340)
    local unit,clicks="player",false
    local readers={}
    local function refresh()
        for _,fn in ipairs(readers) do fn() end
    end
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
    local look,actions=page(),page()
    local a=button(p,18,36,150,function() clicks=false end)
    local b=button(p,176,36,150,function() clicks=true end)
    local function title(text,active)
        return (active and "|cffffd477" or "|cffb5b5b5")..text.."|r"
    end
    watch(function()
        a:SetText(title("徽章外观",not clicks))
        b:SetText(title("点击操作",clicks))
        look:SetShown(not clicks)
        actions:SetShown(clicks)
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
    check(look,18,73,"启用职业徽章",function() return db.classButtons end,function(v) db.classButtons=v end)
    check(look,179,73,"显示所选徽章",function() return db[unit].enabled end,function(v) db[unit].enabled=v end)
    local function tab(k,i)
        local btn=button(look,18+(i-1)*78,108,74,function() unit=k end)
        watch(function() btn:SetText(title(ns.labels[k],unit==k)) end)
    end
    for i,k in ipairs(ns.units) do tab(k,i) end
    local function step(y,key,text,lo,hi)
        label(look,27,y+6,text)
        local number=label(look,177,y+6,"")
        number:SetWidth(70)
        number:SetJustifyH("CENTER")
        local function adjust(delta)
            local value=db[unit][key]+delta*(IsShiftKeyDown() and 5 or 1)
            db[unit][key]=key=="angle" and value%360 or math.max(lo,math.min(hi,value))
            ns.refresh()
        end
        button(look,131,y,36,function() adjust(-1) end):SetText("-")
        button(look,258,y,36,function() adjust(1) end):SetText("+")
        watch(function()
            local v=db[unit][key]
            number:SetText(key=="angle" and v.."°" or key=="radius" and string.format("%+d",v) or v)
        end)
    end
    step(150,"angle","角度",0,359)
    step(185,"radius","半径偏移",-15,25)
    step(220,"size","图标大小",14,40)
    label(look,21,262,"|cffbcbcbc按住 Shift 每次调 5 格，半径为正时向外移。|r")
    check(actions,18,73,"启用徽章快捷操作",function() return db.quickActions end,function(v) db.quickActions=v end)
    label(actions,126,109,"左键")
    label(actions,246,109,"右键")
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
        watch(function() if clicks then menu:GenerateMenu() end end)
    end
    for i,mod in ipairs({"","Shift","Ctrl","Alt"}) do
        local y=128+31*(i-1)
        label(actions,24,y+6,mod=="" and "普通" or mod)
        bind(mod.."Left",87,y)
        bind(mod.."Right",209,y)
    end
    label(actions,21,262,"|cffbcbcbc从下拉菜单选择动作，选「无操作」解绑。|r")
    local reset=button(p,18,295,150,function()
        if clicks then ns.resetClicks() else ns.resetUnit(unit) end
        ns.refresh()
    end)
    watch(function() reset:SetText(clicks and "重置点击操作" or "重置"..ns.labels[unit].."徽章") end)
    button(p,207,295,116,function() p:Hide() end):SetText("完成")
    p:SetScript("OnShow",refresh)
    refresh()
    return p
end

SLASH_CLASSBADGE1="/badge"
SLASH_CLASSBADGE2="/classbadge"
SlashCmdList.CLASSBADGE=function()
    if not ns.db then return end
    if not options then options=build() else options:SetShown(not options:IsShown()) end
end
