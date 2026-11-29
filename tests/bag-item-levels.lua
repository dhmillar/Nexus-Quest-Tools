local AT = { db = { enabled = true, bagItemLevels = true } }
local frames, timers, slots, requests = {}, {}, {}, {}
local detailCalls, inCombat, cold = 0, false, true
NUM_CONTAINER_FRAMES = 2
NUM_BAG_SLOTS = 4
ITEM_QUALITY_COLORS = { [2]={r=.1,g=1,b=0}, [3]={r=0,g=.45,b=1} }
C_Timer = { After = function(_, f) timers[#timers+1] = f end }
function InCombatLockdown() return inCombat end
function hooksecurefunc(o, k, cb)
    local old = o[k]
    o[k] = function(...) old(...); cb(...) end
end
function CreateFrame()
    local f = {events={}}
    function f:RegisterEvent(e) self.events[e] = true end
    function f:SetScript(k, h) self[k] = h end
    frames[#frames+1] = f
    return f
end
local function dispatch(event, ...)
    for _, f in ipairs(frames) do if f.events[event] then f:OnEvent(event, ...) end end
    local scheduled = timers
    timers = {}
    for _, f in ipairs(scheduled) do f() end
end
local links = {
    staff = "|cff1eff00|Hitem:123:0:1|h[Staff]|h|r",
    staff2 = "|cff1eff00|Hitem:123:0:2|h[Staff]|h|r",
    food = "|cffffffff|Hitem:124:0|h[Food]|h|r",
}
local function set(bag, slot, link, quality, itemID)
    slots[bag .. ":" .. slot] = {hyperlink=link, quality=quality, itemID=itemID or 123}
end
C_Container = {GetContainerItemInfo=function(b, s) return slots[b .. ":" .. s] end}
C_Item = {
    GetItemInfoInstant=function(link)
        if link == links.food then return 124, nil, nil, "" end
        return 123, nil, nil, "INVTYPE_2HWEAPON"
    end,
    GetItemInfo=function() if not cold then return "Staff", links.staff, 2 end end,
    GetDetailedItemLevelInfo=function(link)
        detailCalls = detailCalls + 1
        if cold then return end
        assert(link == links.staff or link == links.staff2)
        return link == links.staff and 45 or 62
    end,
    RequestLoadItemDataByID=function(id) requests[#requests+1] = id end,
}
local function node(name)
    local a = {visible=true, hooks={}}
    function a:IsVisible() return self.visible end
    function a:HookScript(k, fn) self.hooks[k] = fn end
    function a:GetName() return name end
    return a
end
local function button(b, s)
    local a = node()
    a.bag, a.slot = b, s
    function a:GetBagID() return self.bag end
    function a:GetID() return self.slot end
    function a:Update() end
    function a:CreateFontString()
        assert(not self.label)
        local f = {}
        function f:SetPoint(a, _, b, x, y) assert(a == "BOTTOM" and b == "BOTTOM" and x == 0 and y == 2) end
        function f:SetJustifyH(a) assert(a == "CENTER") end
        function f:SetShadowColor() end
        function f:SetShadowOffset() end
        function f:Hide() self.shown = false end
        function f:Show() self.shown = true end
        function f:SetText(t) self.text = t end
        function f:SetTextColor(...) self.color = {...} end
        a.label = f
        return f
    end
    return a
end
local combined = button(0, 1)
ContainerFrameCombinedBags = node("ContainerFrameCombinedBags")
function ContainerFrameCombinedBags:EnumerateValidItems() return ipairs({combined}) end
function ContainerFrameCombinedBags:UpdateItems() end
ContainerFrame1 = node("ContainerFrame1")
ContainerFrame1Item1 = button(1, 1)
local custom = button(2, 1)
local bank = button(6, 1)
EnhanceQoL = {Bags={variables={state={itemButtonsByBag={
    [2]={[1]=custom}, [6]={[1]=bank}
}}}}}
set(0, 1, links.staff, 2)
set(1, 1, links.staff2, 3)
set(2, 1, links.staff, nil)
set(6, 1, links.staff, 2)
assert(loadfile("NQT/BagItemLevels.lua"))("NQT", AT)
AT.InitBagItemLevels()
AT.InitBagItemLevels()
assert(#frames == 1, "init idempotent")
assert(not combined.label and not custom.label and #requests == 1 and requests[1] == 123, "cold cache data requested once")
cold = false
dispatch("ITEM_DATA_LOAD_RESULT", 456)
assert(not combined.label, "unrelated item cache fill ignored")
dispatch("ITEM_DATA_LOAD_RESULT", 123)
assert(combined.label.shown and combined.label.text == 45 and combined.label.color[2] == 1)
assert(ContainerFrame1Item1.label.shown and ContainerFrame1Item1.label.text == 62 and ContainerFrame1Item1.label.color[3] == 1)
assert(custom.label.shown and custom.label.text == 45 and not bank.label)
local prior = detailCalls
dispatch("BAG_UPDATE_DELAYED")
assert(detailCalls == prior, "steady-state does not recalculate exact levels")
set(0, 2, links.food, 1, 124)
combined.slot = 2
combined:Update()
assert(not combined.label.shown and detailCalls == prior, "pooled button clears without item level lookup for non-gear")
combined.slot = 1
ContainerFrameCombinedBags:UpdateItems()
assert(combined.label.shown and combined.label.text == 45)
slots["2:1"] = nil
dispatch("BAG_UPDATE_DELAYED")
assert(not custom.label.shown)
combined.visible = false
combined.hooks.OnHide(combined)
assert(not combined.label.shown)
combined.visible = true
combined.hooks.OnShow(combined)
assert(combined.label.shown)
AT.db.bagItemLevels = false
AT.RefreshBagItemLevels()
assert(not combined.label.shown and not ContainerFrame1Item1.label.shown)
AT.db.bagItemLevels = true
ItemLocation = {CreateFromBagAndSlot=function(_, b, s) return {bag=b,slot=s} end}
C_Item.GetCurrentItemLevel = function(loc) return loc.bag == 0 and loc.slot == 1 and 55 or nil end
dispatch("PLAYER_LEVEL_UP", 50)
assert(combined.label.shown and combined.label.text == 55, "current live item level preferred")
set(2, 1, nil, nil, 123)
dispatch("BAG_UPDATE_DELAYED")
assert(not custom.label.shown)
set(2, 1, links.staff2, 3)
dispatch("GET_ITEM_INFO_RECEIVED", 123)
assert(custom.label.shown and custom.label.text == 62, "repaint when cold link fills")
local late = button(2, 2)
local core = {AssignStableButtonsToLayout=function()
    EnhanceQoL.Bags.variables.state.itemButtonsByBag[2][2]=late
end}
EnhanceQoL.Bags.Core=core
dispatch("ADDON_LOADED", "EnhanceQoLBags")
set(2, 2, links.staff2, 3)
core.AssignStableButtonsToLayout()
assert(not late.label,"painting is queued until layout finishes")
dispatch("TICK")
assert(late.label and late.label.shown and late.label.text==62 and late.label.color[3]==1, "late EnhanceQoL layout gets correct rarity-colored text")
print("bag item level tests passed")
