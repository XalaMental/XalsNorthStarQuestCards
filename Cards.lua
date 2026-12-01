-- Xal's North Star: Quest Cards: "North Star Cards", a layout for Polestar's guide
-- window, added through Polestar's public Skin API (Theme.RegisterLayout). It
-- runs under whichever Polestar skin the player uses. Polestar still fills and
-- sizes the window; these hooks put our cards behind what it shows.
--
-- From the top: "Guide", the step buttons, the zone heading with the guide's
-- percent, the quest card (a step with several goals gets one stepped-in card
-- for each), one "Up next" card, then "While you're here".

local ADDON_NAME, ns = ...

local Theme = Polestar and Polestar.Theme
if not (Theme and Theme.RegisterLayout) then return end

local ID = "xnscards"
local PREFIX = "|cff33ff99Xal's North Star: Quest Cards|r - "
local SIDE = 12     -- room left and right of every card, for its glow
local STEP = 20     -- how far a stepped-in card starts to the right
local ICON_AT = 21  -- the icon's middle, from the card's left edge
local TEXT_AT = 40  -- the text, from the card's left edge
local HEAD = 22     -- a heading's height

local floor, max = math.floor, math.max
local Move = ns.Move

local windows = setmetatable({}, { __mode = "k" }) -- a guide window -> what we know of it
local dressed = setmetatable({}, { __mode = "k" }) -- Polestar frames we changed

local function WindowOf(frame)
	while frame and not frame.psGuideWindow do frame = frame:GetParent() end
	return frame
end

local function State(window)
	local s = windows[window]
	if not s then
		s = { pct = "" }
		windows[window] = s
	end
	return s
end

local function Color(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
end

local function Gold(icon)
	local c = ns.theme.head
	icon:SetVertexColor(c[1], c[2], c[3], 1)
end

-- The card and icon ring on `host`, made once.
local function CardOn(host, icon, under)
	local card = host.xnsCard
	if not card then
		card = ns.Card(host, under)
		host.xnsCard = card
		host.xnsRing = ns.Ring(host, icon)
	end
	return card
end

-- A heading of ours with its shadow, made once on `host`.
local function Heading(host, key, size, color)
	local h = host[key]
	if not h then
		h = ns.Text(host, size, color)
		host[key] = h
		host[key .. "Shade"] = ns.Shade(host, h)
	end
	Color(h, color)
	h:Show()
	host[key .. "Shade"]:SetShown(true)
	return h
end

---------------------------------------------------------------------------
-- A goal row: a card, stepped in when the step has more than one
---------------------------------------------------------------------------

-- The step's card frame over the scrolling list a row or line sits in.
local function CardFrameOf(item)
	local child = item and item:GetParent()
	local scroll = child and child:GetParent()
	if scroll and scroll:GetObjectType() == "ScrollFrame" then return scroll:GetParent() end
end

local function DressRow(r, stepped)
	local under = CardFrameOf(r)
	if not under then return end
	dressed[r] = "row"
	local left = SIDE + (stepped and STEP or 0)
	local card = CardOn(r, r.Icon, under)
	card.box:ClearAllPoints()
	card.box:SetPoint("TOPLEFT", r, "TOPLEFT", left, -5)
	card.box:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -SIDE, 5)
	card:Show("plain")
	ns.Fit(r, card.box, left, SIDE, 5, 5)
	r.psBarStrip = 0 -- Polestar leaves the click area as set while this matches
	r.xnsRing:Show()
	Move(r.Icon, "CENTER", r, "TOPLEFT", left + ICON_AT, -22)
	r.Icon:SetSize(12, 12)
	if r.psStatus ~= "done" and r.psStatus ~= "skipped" then Gold(r.Icon) end
	Move(r.Text, "TOPLEFT", r, "TOPLEFT", left + TEXT_AT, -14)
	if r.Check then Move(r.Check, "TOPRIGHT", r, "TOPRIGHT", -(SIDE + 8), -13) end
	if r.Mark then r.Mark:SetAlpha(0) end
end

---------------------------------------------------------------------------
-- The step's header: the zone heading, and the quest card over several goals
---------------------------------------------------------------------------

local function GoalsOf(card)
	for _, child in ipairs({ card:GetChildren() }) do
		if child:GetObjectType() == "ScrollFrame" then return child:GetScrollChild() end
	end
end

-- The shown goal rows, and Polestar's summary lines for what is still to come
-- ("Then: ...", "+ 2 more people"), each in order.
local function Listed(goals)
	local rows, lines, all = {}, {}, {}
	for _, child in ipairs({ goals:GetChildren() }) do
		if child.psLine then
			all[#all + 1] = child
			if child:IsShown() then
				local text = child.Text:GetText() or ""
				-- A person already done reads as a name in its colour: not "up next".
				if child.psKey == "more" or (type(child.psKey) == "number" and text:sub(1, 2) ~= "|c") then
					lines[#lines + 1] = child
				end
			end
		elseif child.psGoal and child:IsShown() then
			rows[#rows + 1] = child
		end
	end
	table.sort(lines, function(a, b) return (a.psAt or 0) < (b.psAt or 0) end)
	return rows, lines, all
end

local function OnPerson(person, cardWidth)
	local window = WindowOf(person)
	local goals = GoalsOf(person:GetParent())
	if not (window and goals) then return nil end
	local s = State(window)
	dressed[person] = "person"

	-- Polestar has just placed these: where its text and glyph columns are.
	local function LeftOf(region, fallback)
		for i = 1, region:GetNumPoints() do
			local point, _, _, x = region:GetPoint(i)
			if point == "TOPLEFT" then return x end
		end
		return fallback
	end
	local textX = LeftOf(person.Name, 39)
	local pad = LeftOf(person.Icon, 13) + 1
	local width = cardWidth + pad * 2

	local rows, lines = Listed(goals)
	local several = #rows >= 2
	for _, r in ipairs(rows) do
		DressRow(r, several)
		-- The room Polestar keeps clear at the right, so the text fits the card.
		local left = SIDE + (several and STEP or 0)
		r.psRightMin = max(0, left + TEXT_AT - textX) + SIDE + 30
	end

	-- Up next: the first of those lines only; the others are folded away.
	s.thenLine = lines[1]
	for i, line in ipairs(lines) do
		dressed[line] = "line"
		line:EnableMouse(i == 1)
		line:SetAlpha(i == 1 and 1 or 0)
		if i > 1 then
			line.psK = 0.001
		else
			-- Polestar is about to size this line; ask for the room our heading
			-- and card need instead.
			local fs = line.Text
			fs:SetWidth(max(40, width - textX - pad - 18))
			local lineH = fs:GetLineHeight()
			local theirs = max(24, floor(fs:GetStringHeight() + max(0, (24 - lineH) / 2) * 2 + 0.5))
			fs:SetWidth(max(40, width - SIDE * 2 - STEP - TEXT_AT - 22))
			line.psK = (HEAD + fs:GetStringHeight() + 20) / theirs
		end
	end

	-- The zone heading, with the guide's percent at the right.
	local theme = ns.theme
	local zone = person.Where:IsShown() and person.Where:GetText() or nil
	local head = Heading(person, "xnsZone", 13, theme.head)
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", person, "TOPLEFT", SIDE + 2, -4)
	head:SetText(zone or "Current step")
	local pct = Heading(person, "xnsPct", 12, theme.head)
	pct:ClearAllPoints()
	pct:SetPoint("TOPRIGHT", person, "TOPRIGHT", -(SIDE + 2), -4)
	pct:SetText(s.pct)
	s.person = person
	person.Where:SetAlpha(0)

	local quest = CardOn(person, person.Icon)
	-- One goal: its own card says it all, so only the heading stays.
	if #rows == 1 then
		quest:Hide()
		person.xnsRing:Hide()
		-- Only the heading here: nothing to click, and no name-target button
		-- over it (Polestar puts one where the name shows).
		person.Name:Hide()
		person.Icon:SetAlpha(0)
		person.Why:SetAlpha(0)
		person:EnableMouse(false)
		return HEAD
	end

	person.Name:Show()
	person.Icon:SetAlpha(1)
	person.Why:SetAlpha(1)
	person:EnableMouse(true)
	local nameW = width - SIDE * 2 - TEXT_AT - 8
	person.Name:SetWidth(nameW)
	person.Why:SetWidth(nameW)
	Move(person.Name, "TOPLEFT", person, "TOPLEFT", SIDE + TEXT_AT, -(HEAD + 13))
	Move(person.Icon, "CENTER", person, "TOPLEFT", SIDE + ICON_AT, -(HEAD + 21))
	person.Icon:SetSize(12, 12)
	Gold(person.Icon)
	local h = person.Name:GetStringHeight()
	if person.Why:IsShown() then
		person.Why:ClearAllPoints()
		person.Why:SetPoint("TOPLEFT", person.Name, "BOTTOMLEFT", 0, -3)
		h = h + 3 + person.Why:GetStringHeight()
	end
	h = max(30, floor(h + 18.5))
	quest.box:ClearAllPoints()
	quest.box:SetPoint("TOPLEFT", person, "TOPLEFT", SIDE, -(HEAD + 4))
	quest.box:SetPoint("TOPRIGHT", person, "TOPRIGHT", -SIDE, -(HEAD + 4))
	quest.box:SetHeight(h)
	quest:Show("plain")
	-- Hover, tooltip and click over the quest card, not the zone heading.
	ns.Fit(person, quest.box, SIDE, SIDE, HEAD + 4, 4)
	person.xnsRing:Show()
	return HEAD + 4 + h + 4
end

---------------------------------------------------------------------------
-- After Polestar's layout: the Then card, Up next, While you're here, "Guide"
---------------------------------------------------------------------------

-- Text on the gray card: bright, with the shadow on the letters themselves.
local function OnGray(fs)
	local file, size = fs:GetFont()
	if file then fs:SetFont(file, size, "OUTLINE") end
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	fs:SetTextColor(1, 1, 1)
end

local function DressThen(line)
	local left = SIDE + STEP
	local head = Heading(line, "xnsHead", 13, ns.theme.head)
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", line, "TOPLEFT", SIDE + 2, -4)
	head:SetText("Up next")
	local card = CardOn(line, line.Icon, CardFrameOf(line))
	card.box:ClearAllPoints()
	card.box:SetPoint("TOPLEFT", line, "TOPLEFT", left, -(HEAD + 2))
	card.box:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT", -SIDE, 3)
	card:Show("next")
	ns.Fit(line, card.box, left, SIDE, HEAD + 2, 3)
	line.psBarStrip = 0
	line.xnsRing:Show()
	local mid = -(HEAD + (line:GetHeight() - HEAD) / 2)
	Move(line.Icon, "CENTER", line, "TOPLEFT", left + ICON_AT, mid)
	Gold(line.Icon)
	line.Text:SetWidth(max(40, line:GetWidth() - left - TEXT_AT - SIDE - 22))
	Move(line.Text, "LEFT", line, "TOPLEFT", left + TEXT_AT, mid)
	OnGray(line.Text)
	Move(line.Chevron, "CENTER", line, "TOPRIGHT", -(SIDE + 12), mid)
end

-- A line that is not the Up next card: whatever we put on it earlier goes.
local function PlainLine(line)
	ns.Unfit(line)
	if line.xnsHead then
		line.xnsHead:Hide()
		line.xnsHeadShade:SetShown(false)
	end
	if line.xnsCard then
		line.xnsCard:Hide()
		line.xnsRing:Hide()
	end
end

-- Polestar's own Up next row, used when the step has no "Then:" line.
local function DressUpNext(upnext, width)
	local toggle = upnext.Toggle
	if toggle and toggle:IsShown() then
		dressed[toggle] = "toggle"
		toggle.Label:SetText("Up next")
		toggle.Label:SetFont(STANDARD_TEXT_FONT, 13, "")
		Color(toggle.Label, ns.theme.head)
		Move(toggle.Label, "LEFT", toggle, "LEFT", SIDE + 2, 0)
		toggle.Icon:SetAlpha(0)
		if not toggle.xnsShade then toggle.xnsShade = ns.Shade(toggle, toggle.Label) end
		toggle.xnsShade:SetShown(true)
		local reach = SIDE + 2 + toggle.Label:GetStringWidth() + 6
		ns.Fit(toggle, toggle.Label, SIDE, max(0, width - reach), 4, 4)
	end
	for _, r in ipairs({ upnext:GetChildren() }) do
		if r.Num and r:IsShown() then
			dressed[r] = "up"
			local left = SIDE + STEP
			local card = CardOn(r, r.Icon)
			card.box:ClearAllPoints()
			card.box:SetPoint("TOPLEFT", r, "TOPLEFT", left, -4)
			card.box:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -SIDE, 4)
			card:Show("next")
			ns.Fit(r, card.box, left, SIDE, 4, 4)
			r.xnsRing:Show()
			r.Num:SetAlpha(0)
			local mid = -r:GetHeight() / 2
			Move(r.Icon, "CENTER", r, "TOPLEFT", left + ICON_AT, mid)
			Gold(r.Icon)
			r.Text:SetWidth(max(40, width - left - TEXT_AT - SIDE - 8))
			Move(r.Text, "LEFT", r, "TOPLEFT", left + TEXT_AT, mid)
			OnGray(r.Text)
		end
	end
end

local function DressHere(here)
	local body = here.Body
	if not body then return end
	dressed[here] = "here"
	if here.Panel then here.Panel:Hide() end
	if here.Edge then here.Edge:Hide() end
	if here.psHairline then here.psHairline:Hide() end
	local label = here.Label
	label:SetFont(STANDARD_TEXT_FONT, 13, "")
	Color(label, ns.theme.head)
	Move(label, "TOPLEFT", body, "TOPLEFT", SIDE + 2, -6)
	if not body.xnsShade then body.xnsShade = ns.Shade(body, label) end
	body.xnsShade:SetShown(true)
	for _, r in ipairs({ body:GetChildren() }) do
		if r.Dist and r.Close and r:IsShown() then
			local card = CardOn(r, r.Icon)
			card.box:ClearAllPoints()
			card.box:SetPoint("TOPLEFT", r, "TOPLEFT", SIDE, -3)
			card.box:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -SIDE, 2)
			card:Show("here")
			ns.Fit(r, card.box, SIDE, SIDE, 3, 2)
			r.xnsRing:Show()
			Move(r.Icon, "CENTER", r, "TOPLEFT", SIDE + ICON_AT, -16)
			r.Icon:SetSize(12, 12)
			Gold(r.Icon)
			local right = SIDE + 12 + r.Close:GetWidth() + r.Dist:GetStringWidth()
			r.Text:SetWidth(max(40, r:GetWidth() - SIDE - TEXT_AT - right))
			Move(r.Text, "TOPLEFT", r, "TOPLEFT", SIDE + TEXT_AT, -8)
			Move(r.Close, "CENTER", r, "TOPRIGHT", -(SIDE + 4 + r.Close:GetWidth() / 2), -16)
		end
	end
end

-- "Guide" over the window, and the shadow behind the step buttons.
local function DressTop(parts)
	local window, nav = parts.window, parts.nav
	local top = window.xnsTop
	if not top then
		top = ns.Keep(CreateFrame("Frame", nil, window))
		top:SetHeight(24)
		window.xnsTop = top
		top.title = ns.Text(top, 16, ns.theme.title)
		top.title:SetPoint("LEFT", top, "LEFT", SIDE + 2, 2)
		top.title:SetText("Guide")
		top.shade = ns.Shade(top, top.title)
		top.line = ns.Solid(top, "ARTWORK")
		top.line:SetHeight(2)
		top.line:SetPoint("BOTTOMLEFT", top, "BOTTOMLEFT", SIDE, 0)
		top.line:SetPoint("BOTTOMRIGHT", top, "BOTTOMRIGHT", -SIDE, 0)
		ns.titles[top.title] = true
		ns.titles[top.line] = false
	end
	local c = ns.theme.title
	Color(top.title, c)
	top.line:SetVertexColor(c[1], c[2], c[3], 1)
	top.line:Show()
	top.title:Show()
	top.shade:SetShown(true)
	top:ClearAllPoints()
	top:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 0, 0)
	top:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", 0, 0)
	top:Show()

	if nav.Steps then
		if not nav.xnsLeft then nav.xnsLeft = ns.Shade(nav, nav.Steps) end
		nav.xnsLeft:SetShown(nav.Steps:IsShown())
	end
	if nav.Skip and nav.Menu then
		if not nav.xnsRight then nav.xnsRight = ns.Shade(nav, nav.Skip, nav.Menu) end
		nav.xnsRight:SetShown(nav.Skip:IsShown())
	end
end

-- Polestar's "Then:" / "Next step:" line as the Up next card, for when its own
-- Up next isn't showing (the compact window, or the setting off). Placed at y;
-- returns its height.
local function DressAfter(after, body, y)
	dressed[after] = "after"
	after:SetHeight(60)
	after:ClearAllPoints()
	after:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y)
	after:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -y)
	after:SetAlpha(1)
	local head = Heading(after, "xnsHead", 13, ns.theme.head)
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", after, "TOPLEFT", SIDE + 2, -4)
	head:SetText("Up next")
	local left = SIDE + STEP
	local card = after.xnsCard
	if not card then
		card = ns.Card(after)
		after.xnsCard = card
	end
	card.box:ClearAllPoints()
	card.box:SetPoint("TOPLEFT", after, "TOPLEFT", left, -(HEAD + 2))
	card.box:SetPoint("BOTTOMRIGHT", after, "BOTTOMRIGHT", -SIDE, 4)
	card:Show("next")
	local mid = -(HEAD + (60 - HEAD) / 2)
	after.Text:SetWidth(max(40, after:GetWidth() - left - SIDE - 20))
	Move(after.Text, "LEFT", after, "TOPLEFT", left + 12, mid)
	OnGray(after.Text)
	if after.Count then after.Count:SetAlpha(0) end
	return 60
end

local function OnLayout(parts, width, y)
	local window = parts and parts.window
	if not window then return nil end
	local s = State(window)
	DressTop(parts)

	local person = parts.person
	local goals = person and person:GetParent():IsShown() and GoalsOf(person:GetParent())
	local thenLine
	if goals then
		local rows, lines, all = Listed(goals)
		-- A step without a header (Polestar folded it into the row).
		if not person:IsShown() then
			for _, r in ipairs(rows) do DressRow(r, false) end
		elseif lines[1] and lines[1] == s.thenLine then
			thenLine = lines[1]
		end
		for _, line in ipairs(all) do
			if line ~= thenLine then PlainLine(line) end
		end
		if thenLine then DressThen(thenLine) end
	end

	local upnextOn = parts.upnext and parts.upnext:IsShown()
	if upnextOn and not thenLine then
		DressUpNext(parts.upnext, parts.upnext:GetWidth())
	end

	-- What we place ourselves under Polestar's stack, from y down.
	local extra = 0
	local after = parts.after
	if goals and not thenLine and not upnextOn and after and after:IsShown() and (after.Text:GetText() or "") ~= "" then
		extra = DressAfter(after, parts.body, y)
	end

	-- "While you're here" goes last: we kept it out of Polestar's stack (OnPlace).
	local here = parts.here
	if here and here:IsShown() and s.hereHeld then
		here:ClearAllPoints()
		here:SetPoint("TOPLEFT", parts.body, "TOPLEFT", 0, -(y + extra))
		here:SetPoint("TOPRIGHT", parts.body, "TOPRIGHT", 0, -(y + extra))
		DressHere(here)
		extra = extra + here:GetHeight()
	end
	return extra + 8
end

local function OnPlace(name, frame)
	local window = WindowOf(frame)
	if not window then return nil end
	local s = State(window)
	if name == "here" then
		s.hereHeld = true
		return true
	end
	-- Polestar's "Then:" line under the card, and its Up next while the step's
	-- own "Then:" line already is the one Up next card.
	local taken = s.thenLine and s.thenLine:IsShown() and s.person and s.person:IsShown()
	if name == "after" or (name == "upnext" and taken) then
		dressed[frame] = "claimed"
		frame:SetAlpha(0)
		frame:EnableMouse(false)
		for _, child in ipairs({ frame:GetChildren() }) do child:EnableMouse(false) end
		frame:ClearAllPoints()
		return true
	end
	if name == "upnext" then
		frame:SetAlpha(1)
		for _, child in ipairs({ frame:GetChildren() }) do child:EnableMouse(true) end
	end
	return nil
end

local function OnRow(r)
	if CardFrameOf(r) then
		DressRow(r, false)
		r.psRightMin = SIDE * 2 + 32
	end
end

local function OnProgress(foot, frac)
	local window = WindowOf(foot)
	if not window then return end
	local s = State(window)
	s.pct = floor((frac or 0) * 100 + 0.5) .. "%"
	local pct = s.person and s.person.xnsPct
	if pct then pct:SetText(s.pct) end
end

local function OnShows(name)
	-- Our heading carries the percent; the window grows with the step instead of
	-- scrolling, so the cards under it stay in place.
	if name == "progressFoot" or name == "goalScroll" or name == "kitHeader" then return false end
	-- The compact window is off for these cards (it drops Up next), so what it
	-- also left out is kept out here, and the window stays small.
	if name == "tip" or name == "along" or name == "journey" or name == "xp" then return false end
	return nil
end

local function OnSpace(name)
	if name == "upRow" then return 40 end
	if name == "upnextFoot" then return 4 end
	return nil
end

-- Leaving the layout: our pieces go, and Polestar's own come back.
local function OnLeave()
	for card in pairs(ns.cards) do card:Hide() end
	for piece in pairs(ns.pieces) do piece:Hide() end
	for frame, kind in pairs(dressed) do
		if kind == "row" then
			frame.psRightMin = nil
			if frame.Mark then frame.Mark:SetAlpha(1) end
		elseif kind == "person" then
			frame.Name:Show()
			frame:EnableMouse(true)
			frame.Icon:SetAlpha(1)
			frame.Why:SetAlpha(1)
			frame.Where:SetAlpha(1)
		elseif kind == "line" then
			frame.psK = nil
			frame:SetAlpha(1)
			frame:EnableMouse(true)
		elseif kind == "claimed" then
			frame:SetAlpha(1)
			frame:EnableMouse(true)
			for _, child in ipairs({ frame:GetChildren() }) do child:EnableMouse(true) end
		elseif kind == "after" then
			frame:SetAlpha(1)
			frame:EnableMouse(true)
			if frame.Count then frame.Count:SetAlpha(1) end
		elseif kind == "toggle" then
			frame.Icon:SetAlpha(1)
		elseif kind == "up" then
			frame.Num:SetAlpha(1)
		elseif kind == "here" then
			if frame.Panel then frame.Panel:Show() end
		end
		dressed[frame] = nil
	end
	ns.UnfitAll()
	ns.SendHome()
end

-- What the layout's card writes: the see-through window, our text shadows in
-- place of Polestar's, the step buttons kept on screen and one step of Up next.
local SETTINGS = {
	["ui.style"] = "transparent",
	["ui.backing"] = "none",
	["ui.barShown"] = true,
	-- Polestar's compact window shows no Up next (nor a "Next step:" line),
	-- whatever the Up next setting says.
	["ui.compact"] = false,
	["ui.upcoming"] = 1,
	["ui.upcomingOpen"] = true,
	["guideWindow.rowSpacing"] = 9,
	-- No guide tabs over the step buttons, no guide name squeezed in beside
	-- them, and no accent bar at the left of what the arrow points to.
	["guideWindow.tabs"] = false,
	["guideWindow.guideTitle"] = false,
	["guideWindow.targetBar"] = false,
	-- Polestar's on-screen buttons (the target buttons among them): the cards'
	-- dark ground and an ember edge. Polestar still draws the green edge on a
	-- target close enough.
	["buttons.backing"] = "panel",
	["buttons.backingColor"] = { 0.090, 0.102, 0.122, 0.90 },
	["buttons.border"] = true,
	["buttons.borderColor"] = { 0.886, 0.333, 0.247, 1 },
	["buttons.borderSize"] = 1,
}

local ok, why = Theme.RegisterLayout(ID, {
	api = 2,
	name = "North Star Cards",
	addon = ADDON_NAME,
	author = "Xal",
	desc = "Glowing quest cards over the game, one Up next, and While you're here in blue.",
	hooks = {
		guideRow = OnRow,
		guidePerson = OnPerson,
		guideLayout = OnLayout,
		guidePlace = OnPlace,
		guideProgress = OnProgress,
		guideShows = OnShows,
		guideSpace = OnSpace,
	},
	defaults = SETTINGS,
	preset = {
		label = "North Star Cards",
		help = "Glowing quest cards over the game, with one Up next card.",
		set = SETTINGS,
	},
	onLeave = OnLeave,
})
if not ok then
	print(PREFIX .. "Polestar couldn't add the cards: " .. tostring(why))
end

local function ButtonEdge()
	local c = ns.theme.title
	return { c[1], c[2], c[3], 1 }
end

-- Takes a color theme: remembered, drawn at once, and (with the cards on) given
-- to Polestar's buttons as their edge.
function ns.SetTheme(key)
	if not ns.THEMES[key] then return end
	ns.themeKey, ns.theme = key, ns.THEMES[key]
	XalsNorthStarQuestCardsDB = XalsNorthStarQuestCardsDB or {}
	XalsNorthStarQuestCardsDB.theme = key
	ns.Repaint()
	if ns.CardsOn() and Polestar.Set then Polestar.Set("buttons.borderColor", ButtonEdge()) end
end

-- The theme picked before, once the saved settings are in.
local loaded = CreateFrame("Frame")
loaded:RegisterEvent("ADDON_LOADED")
loaded:SetScript("OnEvent", function(self, _, name)
	if name ~= ADDON_NAME then return end
	self:UnregisterEvent("ADDON_LOADED")
	local key = XalsNorthStarQuestCardsDB and XalsNorthStarQuestCardsDB.theme
	if key and ns.THEMES[key] then ns.themeKey, ns.theme = key, ns.THEMES[key] end
end)

function ns.CardsOn()
	return Theme.LayoutId and Theme.LayoutId() == ID or false
end

-- Turns the cards on or off without going through Polestar's settings: the
-- minimap button (MinimapButton.lua) and /xns.
function ns.ToggleCards()
	if not (Theme.SetLayout and Theme.LayoutId) then return end
	XalsNorthStarQuestCardsDB = XalsNorthStarQuestCardsDB or {}
	local db = XalsNorthStarQuestCardsDB
	if Theme.LayoutId() == ID then
		Theme.SetLayout()
		-- The settings as they were before /xns turned the cards on.
		if Polestar.Set and db.before then
			for path, value in pairs(db.before) do Polestar.Set(path, value) end
			db.before = nil
		end
		print(PREFIX .. "cards off.")
		return
	end
	local before
	if Polestar.Get and Polestar.Set then
		before = {}
		for path in pairs(SETTINGS) do before[path] = Polestar.Get(path) end
	end
	local set, reason = Theme.SetLayout(ID)
	if not set then
		print(PREFIX .. tostring(reason))
		return
	end
	if before then
		db.before = before
		for path, value in pairs(SETTINGS) do Polestar.Set(path, value) end
		Polestar.Set("buttons.borderColor", ButtonEdge())
	end
	print(PREFIX .. "cards on.")
end

SLASH_XALSNSQUESTCARDS1 = "/xns"
SlashCmdList.XALSNSQUESTCARDS = function() ns.ToggleCards() end
