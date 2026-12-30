-- Run with Lua 5.1. Simulate client language changes with the same character DB.
local log=print
local function noop() end
local expected={
    enUS={"ClassBadge","Shortcuts","Shift + Left click","Mage","Party name size"},
    zhCN={"职业徽章","点击操作","Shift + 左键","法师","小队名字字号"},
    zhTW={"職業徽章","點擊操作","Shift + 左鍵","法師","隊伍名稱字級"},
}
ClassBadgeDB={classButtons=true,quickActions=true,binds={ShiftLeft="follow"},nameSizes={party=13}}
for _,locale in ipairs({"enUS","zhCN","zhTW","enGB","deDE"}) do
    local want=expected[locale] or expected.enUS
    local function check(s)
        if type(s)=="number" then return end
        assert(type(s)=="string" and s~="",locale)
        s=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        if want==expected.enUS then
            assert(not s:find("[\228-\233][\128-\191][\128-\191]"),s)
        else
            s=s:gsub("Shift",""):gsub("Ctrl",""):gsub("Alt",""):gsub("%%s","")
            assert(not s:find("[A-Za-z]"),s)
        end
    end
    local frames,menus={},{}
    function GetLocale() return locale end
    UISpecialFrames,SlashCmdList,tinsert={},{},table.insert
    function CreateFrame(kind)
        local f={TitleText={SetText=function(_,s) assert(s==want[1]) end}}
        for _,k in ipairs({"SetSize","SetPoint","SetFrameStrata","SetMovable","EnableMouse","RegisterForDrag",
             "SetAllPoints","RegisterForClicks","SetChecked","SetShown","SetWidth","SetJustifyH","RegisterEvent",
             "SetFrameLevel","SetColorTexture","SetTexture","AddMaskTexture","SetScale","ClearAllPoints","SetTexCoord","Show","Hide"}) do f[k]=noop end
        f.CreateFontString,f.CreateTexture,f.CreateMaskTexture=CreateFrame,CreateFrame,CreateFrame
        function f:SetScript(k,fn) self[k]=fn end
        function f:SetText(s) if s~="" then check(s) end self.text=s end
        function f:SetupMenu(fn) self.generate=fn end
        function f:GenerateMenu()
            local count=0
            self.generate(self,{CreateRadio=function(_,s) check(s) count=count+1 end})
            assert(count==7)
        end
        if kind=="DropdownButton" then menus[#menus+1]=f end
        frames[#frames+1]=f
        return f
    end
    local ns={}
    assert(loadfile(arg[1] or "Badges.lua"))("ClassBadge",ns)
    frames[1]:OnEvent("ADDON_LOADED","ClassBadge")
    for _,dict in ipairs({ns.L,ns.labels,ns.text}) do for _,s in pairs(dict) do check(s) end end
    for _,key in ipairs(ns.keys) do check(ns.keyName(key)) end
    assert(ns.keyName("ShiftLeft")==want[3] and ns.L.clicks==want[2])
    assert(loadfile("Options.lua"))("ClassBadge",ns)
    SlashCmdList.CLASSBADGE()
    assert(#menus==8)
    for _,s in ipairs({ns.L.look,ns.L.names,ns.L.clicks}) do
        local found=false
        for _,f in ipairs(frames) do
            if type(f.text)=="string" and f.text:find(s,1,true) and f.OnClick then
                f:OnClick("LeftButton")
                found=true
                break
            end
        end
        assert(found,s)
    end
    print=function(s,v) assert(s==want[5] and v==13) end
    SlashCmdList.CLASSBADGEPARTYSIZE("")
    print=log
    assert(ns.db.binds.ShiftLeft=="follow")
    PlayerFrame={Portrait={GetWidth=function() return 64 end},GetFrameLevel=function() return 1 end}
    UnitExists,UnitIsPlayer,UnitIsUnit=function() return true end,function() return true end,function() return true end
    UnitClass=function() return "ignored","MAGE" end
    GameTooltip={SetOwner=noop,Show=noop,SetText=function(_,s) assert(s==want[4]) end,
        AddDoubleLine=function(_,key,value) check(key) check(value) end}
    ns.db.binds.Left="inspect"
    ns.refresh()
    local seen=false
    for _,f in ipairs(frames) do if f.OnEnter then f:OnEnter() seen=true end end
    assert(seen)
    PlayerFrame=nil
    log(locale,"OK")
end
