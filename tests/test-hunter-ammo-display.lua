-- Exercise the public initializer and frame callbacks just as the client calls them.
local db = {enabled=true, hunterAmmoAlertEnabled=true, hunterAmmoAlertThreshold=200}
local AT = {db=db}
local created, frames = {}, {}
local class, ammoID, weaponID, equipped, stock = "HUNTER", 2512, 100, 200, 200
local bagCounterCalls = 0
local items = {[2512]={"Rough Arrow",1001,2}, [2516]={"Light Shot",2002,3}}
local secret = {}
function issecretvalue(value) return value == secret end
function UnitClass() return class, class end
local function slotInfo(key) return key == "AmmoSlot" and 0 or 18 end
C_PaperDollInfo = {GetInventorySlotInfo=slotInfo}
function GetInventoryItemID(_, slot) return slot == 18 and weaponID or (slot == 0 and ammoID or nil) end
function GetInventoryItemLink(_, slot)
    local v = slot == 0 and items[ammoID]
    if v then return ("|Hitem:%d|h[%s]|h"):format(ammoID, v[1]) end
end
function GetInventoryItemTexture(_, slot)
    local v = slot == 0 and items[ammoID]
    if v then return v[2] end
end
function GetInventoryItemCount(_, slot)
    assert(slot == 0)
    if ammoID == nil then return 1 end
    return equipped
end
C_Item = {
    GetItemCount=function(id, bank, charges)
        bagCounterCalls = bagCounterCalls + 1
        assert(items[id] and bank == false and charges == false)
        return stock
    end,
    GetItemInfoInstant=function(id)
        local v = items[id]
        return id,nil,nil,nil,v[2],6,v[3]
    end,
}
UIParent = {
    GetWidth=function() return 1200 end, GetHeight=function() return 800 end,
    GetLeft=function() return 0 end, GetBottom=function() return 0 end,
}
local function object(kind)
    local obj = {kind=kind,scripts={},shown=true,events={}}
    for _, name in ipairs({"SetAllPoints","SetColorTexture","SetClampedToScreen","SetMovable","EnableMouse",
        "RegisterForDrag","RegisterForClicks","ClearAllPoints","SetTexCoord"}) do obj[name]=function() end end
    function obj:CreateTexture(_, layer)
        local tex = object(layer)
        self[layer] = tex
        return tex
    end
    function obj:CreateFontString() self.number = object("Font"); return self.number end
    function obj:SetSize(w, h) self.width,self.height=w,h end
    function obj:SetHeight(h) self.height=h end
    function obj:SetPoint(...) self.point={...} end
    function obj:GetCenter() return self.centerX or self.point[4], self.centerY or self.point[5] end
    function obj:GetFont() return "Fonts/FRIZQT__.TTF" end
    function obj:SetFont(_, size) self.fontSize = size end
    function obj:SetTexture(icon) self.icon=icon end
    function obj:SetText(content) self.text=content end
    function obj:SetFrameStrata(strata) self.strata=strata end
    function obj:SetScript(name, fn) self.scripts[name]=fn end
    function obj:RegisterEvent(name) self.events[name]=true end
    function obj:StartMoving() self.moving=true end
    function obj:StopMovingOrSizing() self.moving=false end
    function obj:Show() self.shown=true end
    function obj:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
    return obj
end
function CreateFrame(kind)
    local frame = object(kind)
    frames[kind] = frame
    created[#created + 1] = frame
    return frame
end
assert(loadfile("NQT/HunterAmmo.lua"))("NQT", AT)
local ammo=AT.HunterAmmo
ammo.Init()
local watcher, hud=frames.Frame, frames.Button
local function event(name,arg)
    assert(watcher.events[name], "Missing event: "..name)
    watcher.scripts.OnEvent(watcher,name,arg)
end
assert(hud.shown and hud.ARTWORK.icon == 1001 and hud.number.text == "200", "show the exact ammo icon at threshold")
local current = assert(ammo.GetState())
assert(current.itemID == 2512 and current.kind == "arrow" and current.name == "Rough Arrow" and current.count == 200)
equipped,stock = 20,185
event("BAG_UPDATE_DELAYED")
assert(hud.number.text == "185", "inventory stock must cover additional stacks without double-counting")
equipped,stock = 185,3
event("UNIT_INVENTORY_CHANGED","player")
assert(hud.number.text == "185", "never underrun authoritative slot stock if bag API excludes equipped ammo")

db.hunterAmmoAlertScale = 150
ammo.Refresh()
assert(hud.width == 69 and hud.number.fontSize == 18)
hud.scripts.OnDragStart(hud)
hud.centerX,hud.centerY=930,390
event("BAG_UPDATE_DELAYED")
assert(hud.moving and hud.point[4] ~= 930, "events must not reanchor during drag")
hud.scripts.OnDragStop(hud)
assert(db.hunterAmmoAlertPosition.x == 930 / 1200 and db.hunterAmmoAlertPosition.y == 390 / 800)
assert(hud.point[4] == 930 and hud.point[5] == 390, "drag position must persist through repaints")

hud.scripts.OnClick(hud,"RightButton")
assert(not hud.shown)
equipped,stock=17,17
event("UNIT_INVENTORY_CHANGED","player")
assert(not hud.shown, "dismissal must survive further consumption")
equipped,stock=500,500
event("BAG_UPDATE_DELAYED")
assert(not hud.shown)
equipped,stock=200,200
event("BAG_UPDATE_DELAYED")
assert(hud.shown, "restocking above the threshold should rearm")
hud.scripts.OnClick(hud,"RightButton")
ammoID,equipped,stock=2516,25,25
event("PLAYER_EQUIPMENT_CHANGED",0)
assert(hud.shown and hud.ARTWORK.icon == 2002 and ammo.GetState().kind == "bullet")
db.hunterAmmoAlertThreshold=0
equipped,stock=1,1
event("UNIT_INVENTORY_CHANGED","player")
assert(not hud.shown, "empty-only setting should not fire for one or more shots")
ammoID,stock=nil,0
event("BAG_UPDATE_DELAYED")
assert(hud.shown and hud.ARTWORK.icon == 2002 and hud.number.text == "0", "last identity at verified exhaustion")
ammoID=secret
event("PLAYER_EQUIPMENT_CHANGED",0)
assert(not hud.shown, "secret ammo ID may not be treated as an empty slot")
ammoID,weaponID=nil,101
event("PLAYER_EQUIPMENT_CHANGED",18)
assert(not hud.shown and ammo.GetState() == nil, "stale ammo must not follow a different weapon")
ammoID,equipped,stock=2512,secret,secret
event("BAG_UPDATE_DELAYED")
assert(not hud.shown, "unreadable quantity must not trigger low-ammo UI")
db.hunterAmmoAlertThreshold=200
stock=179
event("BAG_UPDATE_DELAYED")
assert(hud.shown and hud.number.text == "179", "usable stock survives an unreadable equipped count")
equipped,stock=178,secret
event("BAG_UPDATE_DELAYED")
assert(hud.shown and hud.number.text == "178", "usable equipped count survives an unreadable stock count")
C_PaperDollInfo=nil
event("PLAYER_EQUIPMENT_CHANGED",0)
assert(not hud.shown and ammo.GetState()==nil, "never guess the ammo slot")
GetInventorySlotInfo=slotInfo
event("PLAYER_EQUIPMENT_CHANGED",0)
assert(hud.shown and hud.number.text == "178", "legacy global is a compatibility fallback")
ammoID,equipped,stock=2512,179,179
local before=bagCounterCalls
event("UNIT_INVENTORY_CHANGED","party1")
assert(bagCounterCalls == before, "party inventory churn should not run ammo reads")
db.enabled=false
ammo.Refresh()
assert(not hud.shown)
class="PALADIN"
local changes={}
AT.OnHunterAmmoPreviewChanged=function() changes[#changes + 1]=ammo.IsPreview() end
ammo.SetPreview(true)
assert(ammo.IsPreview() and hud.shown and hud.ARTWORK.icon == "Interface\\Icons\\INV_Ammo_Arrow_02"
    and hud.strata == "TOOLTIP")
hud.scripts.OnClick(hud,"RightButton")
assert(not ammo.IsPreview() and not hud.shown)
assert(#changes == 2 and changes[1] and changes[2] == false, "settings button callback follows both preview transitions")
ammo.Init()
assert(#created == 2, "initializer must not add a duplicate watcher")
print("Hunter ammo display: exact icon/count, scale and drag, dismissal, exhaustion, protected values, and non-Hunter preview passed")
