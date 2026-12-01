-- Xal's North Star: Quest Cards: the color picker. One small picture per theme;
-- clicking a picture takes that theme at once. Opened by right-clicking the
-- minimap button.

local _, ns = ...

if not ns.SetTheme then return end -- Polestar's layout system wasn't there

local NAME = "XalsNorthStarQuestCardsPicker"
local COLUMNS, TILE_W, TILE_H, GAP = 3, 112, 90, 12
local GOLD = { 1.00, 0.82, 0.00 }

local window
local tiles = {}

local function Flat(host, layer, r, g, b, a)
	local tex = host:CreateTexture(nil, layer)
	tex:SetTexture("Interface\\Buttons\\WHITE8x8")
	tex:SetVertexColor(r, g, b, a)
	return tex
end

-- A 1 px frame round `host`; returns its four sides.
local function Edge(host, r, g, b, a)
	local sides = {}
	for i, spec in ipairs({
		{ "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
		{ "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true },
	}) do
		local side = Flat(host, "BORDER", r, g, b, a)
		side:SetPoint(spec[1], host, spec[1], 0, 0)
		side:SetPoint(spec[2], host, spec[2], 0, 0)
		if spec[3] then side:SetWidth(1) else side:SetHeight(1) end
		sides[i] = side
	end
	return sides
end

local function Mark()
	for key, tile in pairs(tiles) do
		for _, side in ipairs(tile.picked) do side:SetShown(key == ns.themeKey) end
	end
end

-- A theme in miniature: "Guide", its line, and a glowing card.
local function Tile(key)
	local theme = ns.THEMES[key]
	local tile = CreateFrame("Button", nil, window)
	tile:SetSize(TILE_W, TILE_H)
	local hover = Flat(tile, "HIGHLIGHT", 1, 1, 1, 0.06)
	hover:SetAllPoints(tile)

	ns.loose = true
	local title = ns.Text(tile, 13, theme.title)
	title:SetPoint("TOPLEFT", tile, "TOPLEFT", 14, -8)
	title:SetText("Guide")
	local line = Flat(tile, "ARTWORK", theme.title[1], theme.title[2], theme.title[3], 1)
	line:SetHeight(2)
	line:SetPoint("TOPLEFT", tile, "TOPLEFT", 14, -26)
	line:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -14, -26)
	local card = ns.Card(tile)
	card.box:SetPoint("TOPLEFT", tile, "TOPLEFT", 14, -36)
	card.box:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -14, -36)
	card.box:SetHeight(26)
	card:Show("plain", theme)
	local dot = Flat(tile, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 1)
	dot:SetSize(8, 8)
	dot:SetPoint("LEFT", card.box, "LEFT", 9, 0)
	local bar = Flat(tile, "ARTWORK", 1, 1, 1, 0.35)
	bar:SetSize(44, 4)
	bar:SetPoint("LEFT", dot, "RIGHT", 8, 0)
	local name = ns.Text(tile, 11, { 0.75, 0.75, 0.78 })
	name:SetPoint("BOTTOM", tile, "BOTTOM", 0, 8)
	name:SetText(theme.name)
	ns.loose = false

	tile.picked = Edge(tile, GOLD[1], GOLD[2], GOLD[3], 1)
	tile:SetScript("OnClick", function()
		ns.SetTheme(key)
		Mark()
	end)
	return tile
end

local function Build()
	local rows = math.ceil(#ns.THEME_ORDER / COLUMNS)
	window = CreateFrame("Frame", NAME, UIParent)
	window:SetSize(GAP + COLUMNS * (TILE_W + GAP), 36 + rows * (TILE_H + GAP))
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetClampedToScreen(true)
	window:SetMovable(true)
	window:EnableMouse(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	local ground = Flat(window, "BACKGROUND", 0.055, 0.058, 0.075, 0.96)
	ground:SetAllPoints(window)
	Edge(window, 0, 0, 0, 1)

	ns.loose = true
	local heading = ns.Text(window, 14, GOLD)
	ns.loose = false
	heading:SetPoint("TOP", window, "TOP", 0, -11)
	heading:SetText("Card colors")
	local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)

	for i, key in ipairs(ns.THEME_ORDER) do
		local tile = Tile(key)
		local column, row = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
		tile:SetPoint("TOPLEFT", window, "TOPLEFT", GAP + column * (TILE_W + GAP), -(36 + row * (TILE_H + GAP)))
		tiles[key] = tile
	end
	tinsert(UISpecialFrames, NAME) -- Escape closes it
	window:Hide()
end

function ns.TogglePicker()
	if not window then Build() end
	window:SetShown(not window:IsShown())
	Mark()
end
