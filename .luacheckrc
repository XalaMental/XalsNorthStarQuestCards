-- .luacheckrc
-- Xal's North Star: Quest Cards
std = "lua51"

globals = {
    "SlashCmdList",
    "SLASH_XALSNSQUESTCARDS1",
    "XalsNorthStarQuestCardsDB",
}

read_globals = {
    "Polestar",
    "CreateFrame",
    "STANDARD_TEXT_FONT",
    "LibStub",
    "UIParent",
    "UISpecialFrames",
    "tinsert",
}

exclude_files = { "libs/**" }

max_line_length = false
unused_args = false
