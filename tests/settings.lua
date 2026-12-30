local events={}
function events:SetScript(_,fn) self.fire=fn end
function events:RegisterEvent() end
function CreateFrame() return events end
ClassBadgeDB={binds={Left="inspect",Right="copy",AltLeft="follow",CtrlLeft="copy"},
    target={angle=210,radius=-2,size=33,enabled=false}}
local ns={}
assert(loadfile(arg[1] or "Badges.lua"))("ClassBadge",ns)
events:fire("ADDON_LOADED","ClassBadge")
local db=ns.db
assert(db.binds.Right=="none" and db.binds.CtrlLeft=="none")
assert(db.binds.Left=="inspect" and db.binds.AltLeft=="follow")
for _,action in ipairs(ns.actions) do assert(action~="copy") end
ns.resetClicks()
assert(db.binds.AltLeft=="none")
ns.resetUnit("target")
assert(db.target.angle==210 and db.target.radius==-2)
assert(db.target.enabled and db.target.size==26)
print("Binding migration and hidden position preservation OK")
