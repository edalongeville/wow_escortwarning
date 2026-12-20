-- luacheck configuration for the EscortWarning addon (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "EscortWarningDB", -- SavedVariables
  "SlashCmdList",
  "SLASH_ESCORTWARNING1",
  "SLASH_ESCORTWARNING2",
  "StaticPopupDialogs", -- the "start the escort now?" confirmation
}

-- WoW API used (read only).
read_globals = {
  "AcceptQuest", "BackdropTemplateMixin", "C_Timer", "CheckInteractDistance", "CreateFrame", "GetLocale",
  "GetObjectiveText", "issecretvalue", "GetQuestID", "GetTitleText", "IsInRaid", "PlaySound", "RaidNotice_AddMessage",
  "SOUNDKIT", "SetPortraitToTexture", "NineSliceUtil", "C_AddOns", "GetAddOnMetadata", "StaticPopup_Hide", "StaticPopup_Show", "UIParent", "UnitExists", "UnitHealth",
  "UnitHealthMax", "UnitInRange", "UnitIsConnected", "UnitIsDeadOrGhost", "UnitName", "UnitPower",
  "UnitPowerMax", "UnitPowerType",
}

files["spec/"] = { std = "+busted", globals = { "_G", "tostringAll" } }
files["EscortWarning/Locales.lua"] = { max_line_length = false }
files["spec/escortwarning_spec.lua"] = { max_line_length = 150 }
