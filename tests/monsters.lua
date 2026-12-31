local noop=function() end
local function obj()
 local o={GetFrameLevel=function() return 1 end,GetWidth=function(self) return self.w end}
 function o:SetScript(k,f) self[k]=f end
 function o:Hide() self.visible=false if self.OnHide then self:OnHide() end end
 function o:Show() self.visible=true end
 function o:SetScale(n) self.scale=n end
 function o:SetSize(w,h) self.w=w self.h=h end
 function o:SetPoint(_,p,anchor,x,y) self.x,self.y=x,y end
 function o:SetTexCoord(x) self.u=x end
 function o:SetTexture(t) self.texture=t end
 function o:EnableMouse(v) self.mouse=v end
 function o:SetMouseMotionEnabled(v) self.hover=v end
 o.CreateTexture,o.CreateMaskTexture=obj,obj
 for _,k in ipairs({'SetFrameLevel','SetColorTexture','SetAllPoints','AddMaskTexture','RegisterForClicks','ClearAllPoints','RegisterEvent'}) do o[k]=noop end
 return o
end
local events
function CreateFrame(t,_,parent)
 local o=obj()
 events=events or o
 if t=='Button' then parent.b=o end
 return o
end
local main,small=obj(),obj()
main.w,small.w=64,35
TargetFrame=obj()
TargetFrame.TargetFrameContainer={Portrait=main}
local tot=obj()
tot.Portrait=small
TargetFrame.totFrame=tot
FocusFrame=obj()
FocusFrame.Portrait=main
local units={
 target={name="森林狼",type="野兽"},
 targettarget={name="火枪手"},
 focus={name="黑暗法师"},
}
function UnitExists(u) return units[u]~=nil end
function UnitIsPlayer(u) return units[u].player==true end
function UnitIsFriend(_,u) return units[u].friendly end
function UnitCanAttack(_,u) return not units[u].friendly end
function UnitPlayerControlled(u) return units[u].pet end
function UnitGUID(u) return units[u].name end
function UnitName(u) return units[u].name end
function UnitCreatureType(u) return units[u].type,units[u].typeID end
function UnitClass(u) return "",units[u].class or "WARRIOR" end
local function attack(event,school)
 function CombatLogGetCurrentEventInfo()
    return 0,event,false,UnitGUID("target"),nil,nil,nil,nil,nil,nil,nil,nil,nil,school
 end
 events:OnEvent("COMBAT_LOG_EVENT_UNFILTERED")
end
local ns={}
assert(loadfile(arg[1] or "Badges.lua"))("ClassBadge",ns)
events:OnEvent("ADDON_LOADED","ClassBadge")
events:OnEvent("PLAYER_LOGIN")
local b=TargetFrame.b
assert(b.visible and b.icon.texture:find("Ability_Druid_Maul") and not b.mouse and not b.hover)
assert(tot.b.icon.texture:find("INV_Weapon_Bow_02") and tot.b.scale==35/64)
assert(FocusFrame.b.icon.texture:find("INV_Misc_Book_09"))
GameTooltip={
 SetOwner=function(self,b) self.owner=b end,IsOwned=function(self,b) return self.owner==b end,
 Hide=function(self) self.owner=nil end,SetText=noop,Show=noop,AddDoubleLine=noop,
}
LOCALIZED_CLASS_NAMES_MALE={}
UnitIsUnit=function(a,b) return a==b end
b:OnEnter()
assert(not GameTooltip.owner)
for _,name in ipairs({"软泥怪","克隆软泥怪","吞噬软浆怪","安戈洛泥浆怪","Green Slime","Forest Ooze"}) do
 units.target={name=name,type="未指定"}
 ns.refresh()
 assert(b.visible and b.icon.texture:find("INV_Misc_Slime_01") and not b.mouse)
 b:OnEnter()
 assert(not GameTooltip.owner)
 attack("SWING_DAMAGE")
 attack("SPELL_CAST_START",8)
 assert(b.icon.texture:find("INV_Misc_Slime_01"))
end
for id,info in pairs({
 [1]={"野兽","Maul"},[2]={"龙类","Head_Dragon"},[3]={"恶魔","SummonFelHunter"},
 [4]={"元素生物","ElementalAbsorption"},[5]={"巨人","Avatar"},[6]={"亡灵","RaiseDead"},
 [7]={"人型生物","Helmet"},[9]={"机械","Gear"},[11]={"图腾","StoneClawTotem"},
}) do
 for _,u in ipairs({"target","targettarget","focus"}) do
    units[u]={name="测试"..id,type=info[1]}
 end
 ns.refresh()
 for _,button in ipairs({b,tot.b,FocusFrame.b}) do
    assert(button.visible and button.icon.texture:find(info[2]) and not button.mouse)
 end
 units.target={name="测试"..id,typeID=id}
 ns.refresh()
 assert(b.visible and b.icon.texture:find(info[2]))
end
for _,name in ipairs({"泼毒者","泼读者","喷胆者","吞咽者拉姆斯登","Venom Belcher","Bile Spewer","Ramstein the Gorger"}) do
 units.target={name=name,type="未指定"}
 units.targettarget={name=name,type="亡灵",typeID=6}
 units.focus={name=name}
 ns.refresh()
 for _,button in ipairs({b,tot.b,FocusFrame.b}) do
    assert(button.visible and button.icon.texture:find("Ability_DualWield"),name)
 end
end
units.target={name="腐烂的食尸鬼",type="Undead"}
ns.refresh()
attack("SWING_DAMAGE")
assert(b.icon.texture:find("RaiseDead"))
attack("SPELL_CAST_START",32)
assert(b.icon.texture:find("INV_Misc_Book_09"))
units.target={name="骷髅射手",type="亡灵"}
ns.refresh()
assert(b.icon.texture:find("INV_Weapon_Bow_02"))
units.target={name="甲",type="未指定"}
ns.refresh()
assert(not b.visible)
attack("SWING_DAMAGE")
assert(b.visible and b.icon.texture:find("Ability_DualWield"))
attack("SPELL_CAST_START",1)
assert(b.icon.texture:find("Ability_DualWield"))
attack("SPELL_CAST_START",4)
assert(b.icon.texture:find("INV_Misc_Book_09"))
units.target={name="乙"}
ns.refresh()
assert(not b.visible)
attack("RANGE_MISSED",1)
assert(b.icon.texture:find("INV_Weapon_Bow_02"))
units.target={name="战士",friendly=true}
ns.refresh()
assert(not b.visible)
units.target={name="狼",type="野兽",pet=true}
ns.refresh()
assert(not b.visible)
for _,npc in ipairs({
 {name="恐怖编织者",class="MAGE"}, {name="暗影术士",class="WARLOCK"},
 {name="部族治疗师"}, {name="祭坛守护者",class="PRIEST"},
}) do
 units.target=npc
 ns.refresh()
 assert(b.visible and not b.mouse and b.icon.texture:find("INV_Misc_Book_09"))
end
units.target={name="玩家",player=true,class="MAGE"}
ns.refresh()
assert(b.visible and not b.mouse and b.icon.u==.25 and b.icon.texture:find("CLASSES"))
b:OnEnter()
b:OnMouseDown("LeftButton")
b:OnClick("LeftButton")
assert(not GameTooltip.owner and not b.guid and b.motion.scale==1)
C_Timer={After=function(_,fn) fn() end}
units.target.friendly=true
events:OnEvent("UNIT_FACTION","target")
assert(b.mouse)
b:OnEnter()
b:OnMouseDown("LeftButton")
assert(GameTooltip.owner==b and b.guid and b.motion.scale<1)
units.target.friendly=false
events:OnEvent("UNIT_FACTION","target")
assert(not b.mouse and not GameTooltip.owner and not b.guid and b.motion.scale==1)
print("Monster badges OK")
