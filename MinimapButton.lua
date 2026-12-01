-- Xal's North Star: Quest Cards: the minimap button (LibDataBroker and LibDBIcon).
-- Click: the cards on or off. Right-click: the color picker.

local ADDON_NAME, ns = ...

if not ns.ToggleCards then return end -- Polestar's layout system wasn't there

local NAME = ADDON_NAME
local TITLE = "Xal's North Star: Quest Cards"
local ART = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Textures\\MinimapIcon_v1"
local SIZE = 34

local function Register()
	local icons = LibStub("LibDBIcon-1.0")
	local ldb = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
		type = "launcher",
		text = TITLE,
		icon = ART,
		OnClick = function(_, mouse)
			if mouse == "RightButton" and ns.TogglePicker then
				ns.TogglePicker()
			else
				ns.ToggleCards()
			end
		end,
		OnTooltipShow = function(tooltip)
			tooltip:AddLine(TITLE)
			tooltip:AddLine("Cards are " .. (ns.CardsOn() and "on" or "off"), 1, 0.82, 0)
			tooltip:AddLine("|cff999999Click|r to turn them " .. (ns.CardsOn() and "off" or "on"), 1, 1, 1)
			tooltip:AddLine("|cff999999Right-click|r to pick a color", 1, 1, 1)
		end,
	})
	XalsNorthStarQuestCardsDB = XalsNorthStarQuestCardsDB or {}
	XalsNorthStarQuestCardsDB.minimap = XalsNorthStarQuestCardsDB.minimap or { hide = false }
	icons:Register(NAME, ldb, XalsNorthStarQuestCardsDB.minimap)
	-- The picture is the whole button: no border or backing of its own.
	if icons.SetButtonSize then
		icons:SetButtonSize(NAME, SIZE)
		icons:RemoveButtonBorder(NAME)
		icons:RemoveButtonBackground(NAME)
		icons:SetButtonIcon(NAME, ART, SIZE, "CENTER", 0, 0)
	end
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", Register)
