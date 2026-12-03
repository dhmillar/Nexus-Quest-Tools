-- Test the released route lifecycle with production atlas and search modules.
local AT={db={enabled=true,showQuestRoute=false}}
local function nop()end
local frame={SetAllPoints=nop,EnableMouse=nop,SetFrameLevel=nop,SetSize=nop,SetPoint=nop,
    SetFrameStrata=nop,RegisterEvent=nop,UnregisterEvent=nop,SetScript=nop,HookScript=nop,
    SetAlpha=nop,Show=nop,Hide=nop}
function frame:CreateLine()return {} end
function frame:CreateFontString()return {} end
function CreateFrame() return setmetatable({},{__index=frame}) end
Minimap={GetFrameLevel=function()return 1 end}
function AT.GetWalkingNavigationID() return nil end
for _,f in ipairs({"NQTDB","NQTDBWalking","Route"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local db=AT.NQTDB
local function mem() collectgarbage("collect"); collectgarbage("collect"); return collectgarbage("count")/1024 end
local function empty()
    return rawget(db,"NativeSurveyLegs")==nil and rawget(db,"HordeNativeSurveyLegs")==nil
end
assert(empty() and db.NativeSurveyLegs==nil and db.HordeNativeSurveyLegs==nil,"routing off must not build the atlas")
AT.InitQuestRoute()
assert(empty())
local cold=mem()
local function warm()
    AT.db.enabled=true
    AT.db.showQuestRoute=true
    AT.RefreshQuestRoute()
    assert(empty(),"no target should not build the atlas")
    local a,h=db.NativeSurveyLegs,db.HordeNativeSurveyLegs
    assert(a[2548].side==1 and h[2548].side==2 and #a[2548].legs>0 and #h[2548].legs>0)
    return setmetatable({a,h},{__mode="v"})
end
local old=warm()
local hot=mem()
AT.db.showQuestRoute=false
AT.RefreshQuestRoute()
assert(empty() and db.NativeSurveyLegs==nil and db.HordeNativeSurveyLegs==nil,"routing off releases the atlas")
local off=mem()
assert(old[1]==nil and old[2]==nil and hot-off>45,"retained atlas must be garbage-collectible")
old=warm()
AT.db.enabled=false
AT.RefreshQuestRoute()
assert(empty() and db.NativeSurveyLegs==nil,"master off releases even when routing is checked")
local master=mem()
assert(old[1]==nil and old[2]==nil and math.abs(master-off)<3)
print(("PASS native survey lifecycle: cold %.2f MiB, warm %.2f MiB, route off %.2f MiB, master off %.2f MiB"):format(cold,hot,off,master))
