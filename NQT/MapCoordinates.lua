local _, AT = ...
local label, driver

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok then
        if issecretvalue and (issecretvalue(a) or issecretvalue(b)) then return end
        return a, b
    end
end

local function fraction(n)
    return type(n) == "number" and n >= 0 and n <= 1
end

local function update()
    local map = WorldMapFrame
    local view = map and map.ScrollContainer
    local stitch = OpenMapAPI
    if not (AT.db and AT.db.enabled ~= false and view and read(map.IsVisible, map)
        and read(view.IsMouseOver, view)) or (stitch and read(stitch.IsStitched) == true)
        or read(AT.IsOpenMapPadSurfaceActive) == true then
        if label then label:Hide() end
        return
    end
    local x, y = read(view.GetNormalizedCursorPosition, view)
    if not fraction(x) or not fraction(y) or (x == 0 and y == 0) then
        if label then label:Hide() end
        return
    end
    if not label then
        label = CreateFrame("Frame", nil, view)
        label:SetSize(112, 19)
        label:EnableMouse(false)
        label:SetPoint("BOTTOM", view, "BOTTOM", 0, 5)
        label:SetFrameLevel(view:GetFrameLevel()+35)
        local bg = label:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.08, .056, .036, .88)
        label.text = label:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label.text:SetPoint("CENTER")
    end
    label.text:SetText(("Cursor: %.1f, %.1f"):format(x*100, y*100))
    label:Show()
end

function AT.InitMapCoordinates()
    if driver or not CreateFrame then return end
    driver = CreateFrame("Frame")
    local elapsed = 0
    driver:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < .35 then return end
        elapsed = 0
        update()
    end)
end