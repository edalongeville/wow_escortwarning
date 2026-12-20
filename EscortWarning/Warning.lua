-- What the player sees: the warning banner at the top of the screen, the "start the escort now?"
-- confirmation, and the alert when a group member starts an escort.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Warning = {}
ns.Warning = Warning

local REFRESH = 1 -- seconds between two readiness updates while the banner is shown
-- Fixed sizes: Forever protects the quest window, and measuring text in a frame tied to it (or
-- anchoring to it at all) is a blocked action. The banner stands alone, sized by line count.
local WIDTH, BASE_HEIGHT, LINE_HEIGHT = 420, 80, 13
local POPUP = "ESCORTWARNING_CONFIRM"
local ALERT = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew"
local TEX = {
  BG = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
  BORDER = "Interface\\DialogFrame\\UI-DialogBox-Border", -- the gold border of the game's popups
  RING = "Interface\\Minimap\\MiniMap-TrackingBorder",    -- the round frame of minimap buttons
  DISC = "Interface\\Minimap\\UI-Minimap-Background",     -- the dark disc inside it
}
local TITLE_COLOR = "|cffff4a30"

local banner

-- Look (v0.1.8): drawn by the addon, no frame template (PortraitFrameTemplate put its title bar
-- below the portrait ring): a dark box with the gold border of the game's popups, and at its top
-- left corner a round badge like a minimap button (ring + dark disc) holding the whole warning
-- sign. Built like LibDBIcon's minimap buttons at twice the size: the ring texture twice as big as
-- the button, anchored at its top left, the disc centred on the button.
local BADGE = 62
function Warning.CreateBadge(f)
  local badge = CreateFrame("Frame", nil, f)
  badge:SetSize(BADGE, BADGE)
  badge:SetPoint("TOPLEFT", f, "TOPLEFT", -16, 16)
  badge:SetFrameLevel(f:GetFrameLevel() + 5)
  local disc = badge:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture(TEX.DISC)
  disc:SetSize(44, 44)
  disc:SetPoint("CENTER", badge, "CENTER", 0, 2)
  local sign = badge:CreateTexture(nil, "ARTWORK")
  sign:SetTexture(ALERT)
  sign:SetSize(30, 30)
  sign:SetPoint("CENTER", disc, "CENTER", 0, 1)
  local ring = badge:CreateTexture(nil, "OVERLAY")
  ring:SetTexture(TEX.RING)
  ring:SetSize(106, 106)
  ring:SetPoint("TOPLEFT", 0, 0)
  f.badge, f.sign = badge, sign
  return badge
end

local function createBanner()
  local f = CreateFrame("Frame", "EscortWarningBanner", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  f:SetSize(WIDTH, BASE_HEIGHT + LINE_HEIGHT)
  f:SetFrameStrata("HIGH")
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = TEX.BG, edgeFile = TEX.BORDER,
      tile = true, tileSize = 32, edgeSize = 24,
      insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
  end
  Warning.CreateBadge(f)

  local left = 58 -- right of the badge
  f.titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  f.titleText:SetPoint("TOPLEFT", left, -16)
  f.titleText:SetPoint("RIGHT", -34, 0) -- room for the close button
  f.titleText:SetJustifyH("LEFT")

  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.text:SetPoint("TOPLEFT", f.titleText, "BOTTOMLEFT", 0, -6)
  f.text:SetPoint("RIGHT", -16, 0)
  f.text:SetJustifyH("LEFT")

  f.group = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.group:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -6)
  f.group:SetPoint("RIGHT", -16, 0)
  f.group:SetJustifyH("LEFT")

  -- close button: the banner never traps the player
  f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  f.close:SetPoint("TOPRIGHT", -4, -4)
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
  local heading = TITLE_COLOR .. L.BANNER_TITLE .. (title and (" : " .. title) or "") .. "|r"
  banner.titleText:SetText(heading)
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
