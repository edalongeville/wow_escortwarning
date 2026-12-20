-- What the player sees: the warning banner at the top of the screen, the "start the escort now?"
-- confirmation, and the alert when a group member starts an escort.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Warning = {}
ns.Warning = Warning

local REFRESH = 1 -- seconds between two readiness updates while the banner is shown
-- Forever protects the quest window: anchoring to it, or measuring text in a frame tied to it, is
-- a blocked action. So the banner stands alone at the top of the screen, sized by line count.
local WIDTH, BASE_HEIGHT, LINE_HEIGHT = 400, 72, 13
-- Below 171 px the outline's top left corner (the portrait ring, 95 px from 16 above the top) and
-- bottom left corner (100 px from 8 below the bottom) overlap: see LayerCorners().
local MIN_HEIGHT = 120
local TEXT_LEFT, TEXT_TOP = 62, -30 -- right of the portrait, under the title bar
local POPUP = "ESCORTWARNING_CONFIRM"
local ALERT = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew"
local TITLE_COLOR = "|cffff4a30"

local banner

local function alertSound()
  Try(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
end

-- The outline's corners share one draw layer; where they overlap, the bottom left corner was drawn
-- over the portrait ring. Top corners above bottom ones keeps the ring whole at any height.
function Warning.LayerCorners(f)
  local outline = f.NineSlice
  if type(outline) ~= "table" then return end
  for key, sub in pairs({ TopLeftCorner = 2, TopRightCorner = 2, BottomLeftCorner = 1, BottomRightCorner = 1 }) do
    local piece = outline[key]
    if type(piece) == "table" and piece.SetDrawLayer then Try(piece.SetDrawLayer, piece, "OVERLAY", sub) end
  end
end

-- The game's portrait frame, as ForeverBags' window: border, title bar, close button, and the
-- warning sign as the portrait image (the game stretches it to fill the circle).
local function createBanner()
  local f = CreateFrame("Frame", "EscortWarningBanner", UIParent, "PortraitFrameTemplate")
  f:SetSize(WIDTH, math.max(MIN_HEIGHT, BASE_HEIGHT + LINE_HEIGHT))
  f:SetFrameStrata("HIGH")
  if type(f.Bg) == "table" and f.Bg.SetAlpha then f.Bg:SetAlpha(0.9) end
  Warning.LayerCorners(f)
  Try(f.SetPortraitToAsset, f, ALERT)

  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.text:SetPoint("TOPLEFT", TEXT_LEFT, TEXT_TOP)
  f.text:SetPoint("RIGHT", -12, 0)
  f.text:SetJustifyH("LEFT")

  f.group = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.group:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -6)
  f.group:SetPoint("RIGHT", -12, 0)
  f.group:SetJustifyH("LEFT")

  -- the template's close button: the banner never traps the player
  f.CloseButton:SetScript("OnClick", function() Warning.HideBanner() end)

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
  if not Warning.BannerShown() then return end
  local text, count = groupText()
  banner.group:SetText(text)
  banner:SetHeight(math.max(MIN_HEIGHT, BASE_HEIGHT + LINE_HEIGHT * count))
end

function Warning.ShowBanner(title)
  banner = banner or createBanner()
  banner:ClearAllPoints()
  banner:SetPoint("TOP", UIParent, "TOP", 0, -110) -- under the raid warnings
  Try(banner.SetTitle, banner, TITLE_COLOR .. L.BANNER_TITLE .. " : " .. (title or "?") .. "|r")
  banner.text:SetText(L.BANNER_TEXT)
  banner:Show()
  banner.elapsed = 0
  Warning.RefreshGroup()
  alertSound()
end

-- keepPopup: hide only the banner (the confirmation takes its place)
function Warning.HideBanner(keepPopup)
  if banner then banner:Hide() end
  if not keepPopup then Try(StaticPopup_Hide, POPUP) end
end

function Warning.BannerShown()
  return banner ~= nil and banner:IsShown()
end

-- onAccept runs on Start, onCancel on Not yet or Escape. The banner gives way to the popup, which
-- repeats its warning and the group check, and does not come back whatever the answer.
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
  StaticPopup_Show(POPUP, L.CONFIRM:format("|cffffd200" .. (title or "?") .. "|r", (groupText())))
end

-- A group member started an escort (QUEST_ACCEPT_CONFIRM): the game shows its own popup to join,
-- this makes it hard to miss.
function Warning.PartyStarted(who, title)
  local msg = L.PARTY_STARTED:format(who or "?", title or "?")
  Try(RaidNotice_AddMessage, _G.RaidWarningFrame, msg, _G.ChatTypeInfo and _G.ChatTypeInfo.RAID_WARNING)
  alertSound()
  ns.Print(msg)
end
