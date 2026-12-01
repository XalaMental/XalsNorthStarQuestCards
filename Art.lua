-- Xal's North Star: Quest Cards: the colors and the pieces the cards are drawn with.
-- Every picture here is our own (Textures\). A color theme is one table in THEMES.

local ADDON_NAME, ns = ...

local PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Textures\\"
local FLAT = "Interface\\Buttons\\WHITE8x8"

-- A theme changes the "Guide" title, the glow on the cards, the button edges and
-- the shadow behind text. The cards themselves, the gold headings, the gray Up
-- next card and the blue While you're here card are the same in all of them.
local function Theme(name, title, shade)
	return {
		name = name,
		title = title,                                    -- "Guide" and its line
		head = { 1.00, 0.82, 0.00 },                      -- the headings
		glow = { title[1], title[2], title[3], 0.80 },    -- the 4 px glow
		card = { 0.090, 0.102, 0.122, 0.82 },
		border = { 0, 0, 0, 0.45 },
		next = { 0.667, 0.682, 0.714, 0.90 },             -- Up next: light gray
		here = { 0.118, 0.220, 0.376, 0.92 },             -- While you're here: blue
		hereGlow = { 0.549, 0.765, 1.00, 0.85 },
		shade = { shade[1], shade[2], shade[3], 0.78 },   -- the feathered shadow behind text
	}
end

ns.THEMES = {
	ember = Theme("Ember", { 0.886, 0.333, 0.247 }, { 0.055, 0.043, 0.063 }),
	crimson = Theme("Crimson", { 0.568, 0.327, 0.336 }, { 0.031, 0.027, 0.059 }),
	bronze = Theme("Bronze ledger", { 1.000, 0.800, 0.298 }, { 0.102, 0.090, 0.078 }),
	midnight = Theme("Midnight", { 0.549, 0.698, 0.949 }, { 0.039, 0.051, 0.078 }),
	indigo = Theme("Indigo slate", { 0.725, 0.725, 0.961 }, { 0.078, 0.078, 0.102 }),
}
ns.THEME_ORDER = { "ember", "crimson", "bronze", "midnight", "indigo" }
ns.themeKey = "ember"
ns.theme = ns.THEMES.ember
-- Everything we draw and every card, so it can all be hidden when the layout is
-- left; and where Polestar had each piece of its own that we moved.
ns.pieces = setmetatable({}, { __mode = "k" })
ns.cards = setmetatable({}, { __mode = "k" })
ns.shades = setmetatable({}, { __mode = "k" })
ns.titles = setmetatable({}, { __mode = "k" }) -- the "Guide" words and their lines
-- While `loose` is set, what is drawn (the color picker's pictures) stays when
-- the layout is left and keeps the colors it was given.
ns.loose = false
local homes = setmetatable({}, { __mode = "k" })

local function Keep(region)
	if not ns.loose then ns.pieces[region] = true end
	return region
end
ns.Keep = Keep

local function Tint(tex, color)
	tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
end

-- Moves one of Polestar's own pieces to a single anchor, remembering where it was.
function ns.Move(region, point, rel, relPoint, x, y)
	if not homes[region] then
		local home = { w = region:GetWidth(), h = region:GetHeight() }
		for i = 1, region:GetNumPoints() do home[i] = { region:GetPoint(i) } end
		homes[region] = home
	end
	region:ClearAllPoints()
	region:SetPoint(point, rel, relPoint, x, y)
end

function ns.SendHome()
	for region, home in pairs(homes) do
		region:ClearAllPoints()
		for _, p in ipairs(home) do region:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
		-- Textures keep the size we gave them unless it is put back too.
		if region.SetTexture and home.w and home.w > 0 then region:SetSize(home.w, home.h) end
		homes[region] = nil
	end
end

-- Makes one of Polestar's frames answer the mouse only over its card: its click
-- area is drawn in by the insets, and its hover light covers `box` alone.
local fitted = setmetatable({}, { __mode = "k" })

local function LightOn(frame, area)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" and (region == frame.Hover or region:GetDrawLayer() == "HIGHLIGHT") then
			region:ClearAllPoints()
			region:SetAllPoints(area)
		end
	end
end

function ns.Fit(frame, box, left, right, top, bottom)
	fitted[frame] = true
	frame:SetHitRectInsets(left, right, top, bottom)
	LightOn(frame, box)
end

function ns.Unfit(frame)
	if not fitted[frame] then return end
	fitted[frame] = nil
	frame:SetHitRectInsets(0, 0, 0, 0)
	LightOn(frame, frame)
end

function ns.UnfitAll()
	for frame in pairs(fitted) do ns.Unfit(frame) end
end

function ns.Solid(host, layer, sub)
	local tex = Keep(host:CreateTexture(nil, layer, nil, sub or 0))
	tex:SetTexture(FLAT)
	return tex
end

-- A soft picture stretched around `region` in nine pieces (four corners, four
-- edges, and the middle when `filled`), drawn on `host`. It reaches 12 px past
-- the region.
local REACH, INNER, A, B = 12, 3, 15 / 32, 17 / 32
function ns.Soft(host, region, file, filled, sub)
	local parts = {}
	local function Piece(l, r, t, b)
		local tex = Keep(host:CreateTexture(nil, "BACKGROUND", nil, sub or -8))
		tex:SetTexture(PATH .. file)
		tex:SetTexCoord(l, r, t, b)
		parts[#parts + 1] = tex
		return tex
	end
	local function Corner(point, dx, dy, l, r, t, b)
		local tex = Piece(l, r, t, b)
		tex:SetSize(REACH + INNER, REACH + INNER)
		tex:SetPoint(point, region, point, dx * REACH, dy * REACH)
		return tex
	end
	local tl = Corner("TOPLEFT", -1, 1, 0, A, 0, A)
	local tr = Corner("TOPRIGHT", 1, 1, B, 1, 0, A)
	local bl = Corner("BOTTOMLEFT", -1, -1, 0, A, B, 1)
	local br = Corner("BOTTOMRIGHT", 1, -1, B, 1, B, 1)
	local function Between(a, aPoint, b, bPoint, ...)
		local tex = Piece(...)
		tex:SetPoint("TOPLEFT", a, aPoint, 0, 0)
		tex:SetPoint("BOTTOMRIGHT", b, bPoint, 0, 0)
	end
	Between(tl, "TOPRIGHT", tr, "BOTTOMLEFT", A, B, 0, A)
	Between(bl, "TOPRIGHT", br, "BOTTOMLEFT", A, B, B, 1)
	Between(tl, "BOTTOMLEFT", bl, "TOPRIGHT", 0, A, A, B)
	Between(tr, "BOTTOMLEFT", br, "TOPRIGHT", B, 1, A, B)
	if filled then Between(tl, "BOTTOMRIGHT", br, "TOPLEFT", A, B, A, B) end

	local soft = {}
	function soft:Paint(color)
		for _, tex in ipairs(parts) do Tint(tex, color) end
	end
	function soft:SetShown(shown)
		for _, tex in ipairs(parts) do tex:SetShown(shown) end
	end
	return soft
end

-- A card on `host`: glow, dark edge and fill. Position it with card.box.
-- `under`: draw the glow on this parent of the host instead, where a scrolling
-- list would otherwise cut its edges off.
function ns.Card(host, under)
	local card = { on = false, host = host }
	card.box = ns.Solid(host, "BACKGROUND", -6) -- the 1 px edge
	card.fill = ns.Solid(host, "BACKGROUND", -5)
	card.fill:SetPoint("TOPLEFT", card.box, "TOPLEFT", 1, -1)
	card.fill:SetPoint("BOTTOMRIGHT", card.box, "BOTTOMRIGHT", -1, 1)
	card.glow = ns.Soft(under or host, card.box, "Glow", false, -8)
	-- kind: "plain" (the step you are on), "next" (Up next), "here" (While you're here)
	function card:Show(kind, theme)
		local c = theme or ns.theme
		self.on = true
		self.kind = kind
		Tint(self.box, c.border)
		Tint(self.fill, kind == "next" and c.next or kind == "here" and c.here or c.card)
		self.glow:Paint(kind == "here" and c.hereGlow or c.glow)
		self.box:Show()
		self.fill:Show()
		self.glow:SetShown(true)
	end
	function card:Hide()
		self.on = false
		self.box:Hide()
		self.fill:Hide()
		self.glow:SetShown(false)
	end
	if under then
		host:HookScript("OnHide", function() card.glow:SetShown(false) end)
		host:HookScript("OnShow", function() card.glow:SetShown(card.on) end)
	end
	if not ns.loose then ns.cards[card] = true end
	return card
end

-- A feathered shadow behind a piece of text (or from `from` across to `to`),
-- drawn on `host` under everything it holds.
function ns.Shade(host, from, to)
	local area = host:CreateTexture(nil, "BACKGROUND", nil, -3) -- never drawn: only a rectangle
	area:SetPoint("TOPLEFT", from, "TOPLEFT", -1, 1)
	area:SetPoint("BOTTOMRIGHT", to or from, "BOTTOMRIGHT", 1, -1)
	local soft = ns.Soft(host, area, "Shade", true, -2)
	soft:Paint(ns.theme.shade)
	if not ns.loose then ns.shades[soft] = true end
	return soft
end

-- Everything already on screen takes the colors of the theme in use.
function ns.Repaint()
	for card in pairs(ns.cards) do
		if card.on then
			local shown = card.box:IsShown()
			card:Show(card.kind)
			if not shown then card.box:Hide(); card.fill:Hide(); card.glow:SetShown(false) end
			-- A row out of sight keeps its glow hidden.
			if not card.host:IsShown() then card.glow:SetShown(false) end
		end
	end
	for soft in pairs(ns.shades) do soft:Paint(ns.theme.shade) end
	local c = ns.theme.title
	for region, isText in pairs(ns.titles) do
		if isText then
			region:SetTextColor(c[1], c[2], c[3])
		else
			region:SetVertexColor(c[1], c[2], c[3], 1)
		end
	end
end

function ns.Text(host, size, color)
	local fs = Keep(host:CreateFontString(nil, "OVERLAY"))
	fs:SetFont(STANDARD_TEXT_FONT, size, "")
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	fs:SetTextColor(color[1], color[2], color[3])
	return fs
end

-- The round ring behind a step's icon.
function ns.Ring(host, icon)
	local ring = Keep(host:CreateTexture(nil, "BORDER"))
	ring:SetTexture(PATH .. "Dot")
	ring:SetSize(22, 22)
	ring:SetPoint("CENTER", icon, "CENTER", 0, 0)
	return ring
end
