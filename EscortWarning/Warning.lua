-- What the player sees: a red banner on top of the quest window, the "start the escort now?"
-- confirmation, and the alert when a group member starts an escort.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Warning = {}
ns.Warning = Warning

local REFRESH = 1 -- seconds between two readiness updates while the banner is shown
-- Fixed sizes: Forever protects the quest window, and measuring text in a frame tied to it (or
-- anchoring to it at all) is a blocked action. The banner stands alone, sized by line count.
local WIDTH, BASE_HEIGHT, LINE_HEIGHT = 380, 84, 13
local POPUP = "ESCORTWARNING_CONFIRM"

local banner

local function createBanner()
  local f = CreateFrame("Frame", "EscortWarningBanner", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  f:SetSize(WIDTH, BASE_HEIGHT + LINE_HEIGHT)
  f:SetFrameStrata("HIGH")
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0.35, 0, 0, 0.92)
    f:SetBackdropBorderColor(1, 0.2, 0.1)
  end

  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
  f.icon:SetSize(32, 32)
  f.icon:SetPoint("TOPLEFT", 10, -10)

  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  f.title:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, 0)
  f.title:SetPoint("RIGHT", -30, 0) -- room for the close button
  f.title:SetJustifyH("LEFT")
  f.title:SetTextColor(1, 0.3, 0.2)

  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4)
  f.text:SetPoint("RIGHT", -10, 0)
  f.text:SetJustifyH("LEFT")

  f.group = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.group:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -6)
  f.group:SetPoint("RIGHT", -10, 0)
  f.group:SetJustifyH("LEFT")

  -- close button: the banner never traps the player, whatever happened to the quest window
  f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  f.close:SetPoint("TOPRIGHT", 0, 0)
  f.close:SetScript("OnClick", function() Warning.HideBanner() end)

  f.elapsed = 0
  f:SetScript("OnUpdate", function(self, dt)
    self.elapsed = self.elapsed + (dt or 0)
    if self.elapsed >= REFRESH then
      self.elapsed = 0
      Warning.RefreshGroup()
    end
  end)
  f:Hide()
  return f
end

local function groupText()
  local lines, ready = ns.Readiness.Summarize(ns.Readiness.Collect())
  local color = ready and "|cff40ff40" or "|cffffd200"
  return color .. table.concat(lines, "\n") .. "|r", #lines
end

function Warning.RefreshGroup()
  if not banner or not banner:IsShown() then return end
  local text, count = groupText()
  banner.group:SetText(text)
  banner:SetHeight(BASE_HEIGHT + LINE_HEIGHT * count)
end

function Warning.ShowBanner(title)
  banner = banner or createBanner()
  banner:ClearAllPoints()
  -- top centre of the screen, under the raid warnings; never anchored to the quest window
  banner:SetPoint("TOP", UIParent, "TOP", 0, -110)
  banner.title:SetText(L.BANNER_TITLE .. (title and (" : " .. title) or ""))
  banner.text:SetText(L.BANNER_TEXT)
  banner:Show()
  banner.elapsed = 0
  Warning.RefreshGroup()
  Try(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
end

-- keepPopup: hide only the banner (the confirmation takes its place)
function Warning.HideBanner(keepPopup)
  if banner then banner:Hide() end
  if not keepPopup then Try(StaticPopup_Hide, POPUP) end
end

function Warning.BannerShown()
  return banner ~= nil and banner:IsShown()
end

-- onAccept runs when the player clicks Start, onCancel on Not yet or Escape.
-- The banner gives way to the popup, which repeats its warning and the group check; whatever
-- the answer, the banner does not come back for this quest.
function Warning.Confirm(title, onAccept, onCancel)
  Warning.HideBanner(true)
  StaticPopupDialogs[POPUP] = {
    text = "%s",
    button1 = L.START,
    button2 = L.NOT_YET,
    OnAccept = onAccept,
    OnCancel = onCancel,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    showAlert = true,
    preferredIndex = 3,
  }
  local text = L.CONFIRM:format("|cffffd200" .. (title or "?") .. "|r", groupText())
  StaticPopup_Show(POPUP, text)
end

-- A group member started an escort (QUEST_ACCEPT_CONFIRM): the game shows its own popup to join,
-- this makes it hard to miss.
function Warning.PartyStarted(who, title)
  local msg = L.PARTY_STARTED:format(who or "?", title or "?")
  Try(RaidNotice_AddMessage, _G.RaidWarningFrame, msg, _G.ChatTypeInfo and _G.ChatTypeInfo.RAID_WARNING)
  Try(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
  ns.Print(msg)
end
