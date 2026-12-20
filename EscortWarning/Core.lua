-- Events, saved settings, the guard on the quest window's Accept button, and /escort.
local ADDON, ns = ...
local L = ns.L
local Try = ns.Try

local TEST_DELAY = 3 -- seconds between the test banner and its popup

local current -- the quest whose text is open: { title, escort } (test = true for /escort test)

local function db() return EscortWarningDB end

local function initDB()
  EscortWarningDB = EscortWarningDB or {}
  if EscortWarningDB.confirm == nil then EscortWarningDB.confirm = true end -- off: banner only
end

local function questOpened()
  local title = Try(GetTitleText)
  current = { title = title, escort = ns.Detect.IsEscort(title, Try(GetObjectiveText)) }
  if current.escort then ns.Warning.ShowBanner(title) else ns.Warning.HideBanner() end
end

-- Accept button: while an escort's text is open and the confirmation is on, a click asks first;
-- Start then runs the button's own click (the game's AcceptQuest).
local function guardAcceptButton()
  local button = _G.QuestFrameAcceptButton
  if not button or button.escortWarningGuard then return end
  button.escortWarningGuard = true
  local original = button:GetScript("OnClick") or function() Try(AcceptQuest) end
  button:SetScript("OnClick", function(self, ...)
    if current and current.escort and not current.test and db().confirm then
      ns.Warning.Confirm(current.title, function() original(self) end)
      return
    end
    return original(self, ...)
  end)
end

local events = {}

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  guardAcceptButton()
end

function events.PLAYER_LOGIN()
  guardAcceptButton() -- in case the quest window was created after us
end

events.QUEST_DETAIL = questOpened

function events.QUEST_FINISHED()
  current = nil
  ns.Warning.HideBanner()
end

function events.QUEST_ACCEPT_CONFIRM(who, title)
  ns.Warning.PartyStarted(who, title)
end

local frame = CreateFrame("Frame")
for event in pairs(events) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)

-- /escort
local commands = {
  confirm = function()
    db().confirm = not db().confirm
    ns.Print(L.CONFIRM_STATE:format(db().confirm and L.ON or L.OFF))
  end,
  -- like a real escort, nothing accepted: the banner, then the popup as if Accept was clicked
  test = function()
    local version = Try(C_AddOns and C_AddOns.GetAddOnMetadata, ADDON, "Version")
      or Try(GetAddOnMetadata, ADDON, "Version") or "?"
    ns.Print("v" .. version) -- which build is loaded
    current = { title = L.TEST_TITLE, escort = true, test = true }
    ns.Warning.ShowBanner(L.TEST_TITLE)
    local done = function()
      current = nil
      ns.Warning.HideBanner()
    end
    local ask = function()
      if current and current.test then ns.Warning.Confirm(L.TEST_TITLE, done, done) end
    end
    if not Try(function() C_Timer.After(TEST_DELAY, ask) return true end) then ask() end
  end,
}

SLASH_ESCORTWARNING1 = "/escort"
SLASH_ESCORTWARNING2 = "/escortwarning"
SlashCmdList.ESCORTWARNING = function(msg)
  local fn = commands[(msg or ""):lower():match("^%s*(%S*)")]
  if fn then fn() else ns.Print("\n" .. L.HELP) end
end
