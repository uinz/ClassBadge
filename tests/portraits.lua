local events={}
function events:SetScript(_,fn) self.fire=fn end
function events:RegisterEvent() end
function CreateFrame(kind)
    assert(kind=="Frame")
    return events
end
local function name(height)
    return {size=height,GetFont=function(self) return "font",self.size,"OUTLINE" end,
        SetFont=function(self,file,h,flags) assert(file=="font" and flags=="OUTLINE") self.size=h end}
end
local function host()
    return {}
end
PlayerName=name(12)
PlayerFrame,TargetFrame,FocusFrame=host(),host(),host()
local target,focus=name(12),name(11)
TargetFrame.TargetFrameContent={TargetFrameContentMain={Name=target}}
FocusFrame.TargetFrameContent={TargetFrameContentMain={Name=focus}}
local tot,party=host(),host()
TargetFrame.totFrame=tot
tot.Name,party.Name,party.unit=name(10),name(9),"party1"
local active={[party]=true}
PartyFrame={PartyMemberFramePool={EnumerateActive=function() return pairs(active) end}}
local ns={}
ClassBadgeDB={classButtons=false,nameSizes={},portraits3D=true}
assert(loadfile(arg[1] or "Badges.lua"))("ClassBadge",ns)
events:fire("ADDON_LOADED","ClassBadge")
events:fire("PLAYER_LOGIN")
assert(ns.db.portraits3D==nil)
for k,v in pairs({player=14,target=15,focus=13,party=6,targettarget=19}) do ns.setNameSize(k,v) end
assert(PlayerName.size==14 and target.size==15 and focus.size==13 and party.Name.size==7 and tot.Name.size==18)
ns.setNameSize("target",nil)
assert(target.size==12 and PlayerName.size==14)
ns.db.nameSizes={}
ns.refresh()
assert(PlayerName.size==12 and target.size==12 and focus.size==11 and party.Name.size==9 and tot.Name.size==10)
print("Name sizes and legacy setting cleanup OK")
