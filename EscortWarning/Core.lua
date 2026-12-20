-- Events, saved settings, the guard on the quest window's Accept button, and /escort.
local ADDON, ns = ...
local L = ns.L
local Try = ns.Try

local TEST_DELAY = 3 -- seconds between the test banner and its popup

local DEFAULTS = {
  confirm = true, -- ask before accepting; off = the banner only
}

local state = {
  current = nil, -- { id, title, escort } of the quest whose text is open
  confirmed = false,
}
ns.state = state

local function db() return EscortWarningDB end

local function initDB()
  EscortWarningDB = EscortWarningDB or {}
  -- dropped: learned escort titles (0.1.0-0.1.4), /escort mark | unmark choices (0.1.0-0.1.5)
  EscortWarningDB.learned, EscortWarningDB.marked = nil, nil
  for k, v in pairs(DEFAULTS) do
    if EscortWarningDB[k] == nil then
      EscortWarningDB[k] = type(v) == "table" and {} or v
    end
  end
end

local function readQuest()
  local q = {
    title = Try(GetTitleText),
    objectives = Try(GetObjectiveText),
  }
  q.escort = ns.Detect.IsEscort(q.title, q.objectives)
  return q
end

local function showFor(q)
  state.current, state.confirmed = q, false
  if q.escort then ns.Warning.ShowBanner(q.title) else ns.Warning.HideBanner() end
end

-- Accept button: while an escort's text is open and the confirmation is on, the first click
-- asks; "Start" then runs the button's own click (the game's AcceptQuest).
local originalAccept
local function acceptNow(button)
  state.confirmed = true
  ns.Warning.HideBanner()
  if originalAccept then originalAccept(button) else Try(AcceptQuest) end
end
ns.AcceptNow = acceptNow

local function guardAcceptButton()
  local button = _G.QuestFrameAcceptButton
  if not button or button.escortWarningGuard then return end
  button.escortWarningGuard = true
  originalAccept = button:GetScript("OnClick")
  button:SetScript("OnClick", function(self, ...)
    local q = state.current
    if q and q.escort and not q.test and db().confirm and not state.confirmed then
      ns.Warning.Confirm(q.title, function() acceptNow(self) end)
      return
    end
    if originalAccept then return originalAccept(self, ...) end
    Try(AcceptQuest)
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

function events.QUEST_DETAIL()
  showFor(readQuest())
end

function events.QUEST_FINISHED()
  state.current = nil
  ns.Warning.HideBanner()
end

function events.QUEST_ACCEPT_CONFIRM(who, title)
  ns.Warning.PartyStarted(who, title)
end

local frame = CreateFrame("Frame")
ns.frame = frame
for event in pairs(events) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
ns.events = events

-- /escort
local commands = {
  look = function()
    if not ns.Warning.BannerShown() then ns.Warning.ShowBanner(L.TEST_TITLE) end
    db().lookDump = ns.Warning.DumpLook()
    ns.Print(L.LOOK_SAVED)
  end,
  confirm = function()
    db().confirm = not db().confirm
    ns.Print(L.CONFIRM_STATE:format(db().confirm and L.ON or L.OFF))
  end,
  test = function()
    -- which version is loaded, and how the banner is drawn (to check a new build in game)
    local version = Try(C_AddOns and C_AddOns.GetAddOnMetadata, ADDON, "Version")
      or Try(GetAddOnMetadata, ADDON, "Version") or "?"
    state.current, state.confirmed = { title = L.TEST_TITLE, escort = true, test = true }, false
    ns.Warning.ShowBanner(L.TEST_TITLE)
    local look = ns.Warning.Look()
    ns.Print(("v%s, %s, layout %s, background %s"):format(version, tostring(look.template),
      tostring(look.layout), tostring(look.background)))
    -- no quest window to close in a test: either answer ends it
    local done = function()
      state.current = nil
      ns.Warning.HideBanner()
    end
    -- like a real escort: the banner first, then the popup a moment later (as when clicking Accept)
    local ask = function()
      if state.current and state.current.test then ns.Warning.Confirm(L.TEST_TITLE, done, done) end
    end
    if not Try(function() C_Timer.After(TEST_DELAY, ask) return true end) then ask() end
  end,
}

SLASH_ESCORTWARNING1 = "/escort"
SLASH_ESCORTWARNING2 = "/escortwarning"
SlashCmdList.ESCORTWARNING = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  local fn = commands[cmd]
  if fn then fn() else ns.Print("\n" .. L.HELP) end
end
