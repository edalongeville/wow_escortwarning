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
local WIDTH, BASE_HEIGHT, LINE_HEIGHT = 400, 72, 13
-- The template's portrait corner is tall: below this the left border and bottom corner overlap it.
-- ForeverBags' window, which looks right on Forever, is never under 160 px.
local MIN_HEIGHT = 120
local POPUP = "ESCORTWARNING_CONFIRM"
local ALERT = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew"
local TITLE_COLOR = "|cffff4a30"

local banner

-- The round portrait (v0.1.7): the game stretches a portrait image to fill the circle, which
-- crops the warning sign. So the circle gets a plain dark disc, and the whole sign is drawn on
-- top of it, smaller, in its centre.
local SIGN_SIZE = 34
local function portraitTexture(f)
  local pc = f.PortraitContainer
  if type(pc) == "table" and pc.portrait then return pc.portrait, pc end
  if f.portrait then return f.portrait, f end
  if f.GetPortrait then return Try(f.GetPortrait, f), f end
end

function Warning.DressPortrait(f)
  local portrait, holder = portraitTexture(f)
  if not portrait then return end
  -- dark disc: a plain white texture, masked round by the game, tinted near black
  local plain = "Interface\\Buttons\\WHITE8X8"
  if f.SetPortraitToAsset then
    Try(f.SetPortraitToAsset, f, plain)
  elseif SetPortraitToTexture then
    Try(SetPortraitToTexture, portrait, plain)
  end
  Try(portrait.SetVertexColor, portrait, 0.08, 0.04, 0.02)
  local sign = holder:CreateTexture(nil, "OVERLAY")
  sign:SetTexture(ALERT)
  sign:SetSize(SIGN_SIZE, SIGN_SIZE)
  sign:SetPoint("CENTER", portrait, "CENTER", 0, 1)
  f.sign = sign
end

-- Copies a texture's image and colour (atlas or file).
local function copyTexture(from, to)
  if type(from) ~= "table" or type(to) ~= "table" or not from.GetObjectType then return false end
  local atlas = from.GetAtlas and from:GetAtlas()
  if atlas and to.SetAtlas then
    to:SetAtlas(atlas)
  elseif from.GetTexture and from:GetTexture() then
    to:SetTexture(from:GetTexture())
  else
    return false
  end
  if from.GetVertexColor then to:SetVertexColor(from:GetVertexColor()) end
  if from.GetAlpha then to:SetAlpha(from:GetAlpha()) end
  return true
end

-- As ForeverBags does (v0.1.9): the template's own outline does not match Forever's windows, so
-- the outline layout (NineSlice) and background (Bg) of the game's bag window are copied onto it.
function Warning.CopyDefaultLook(f)
  local look = {}
  local src = _G.ContainerFrameCombinedBags or _G.ContainerFrame1
  if type(src) ~= "table" then return look end
  local layout = type(src.NineSlice) == "table" and src.NineSlice.layoutType
  if layout and type(f.NineSlice) == "table" and NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
    if Try(function() NineSliceUtil.ApplyLayoutByName(f.NineSlice, layout) return true end) then
      look.layout = layout
    end
  end
  for _, key in ipairs({ "Bg", "Background" }) do
    if copyTexture(src[key], f.Bg) then
      look.background = key
      break
    end
  end
  return look
end

-- Look: the game's portrait frame (PortraitFrameTemplate) dressed like the bag window, exactly as
-- ForeverBags does on Forever: its border, title bar and close button, the warning sign in the
-- round portrait. Falls back to a plain dark red box with the sign at the top left.
local function newFrame()
  local ok, f = pcall(CreateFrame, "Frame", "EscortWarningBanner", UIParent, "PortraitFrameTemplate")
  if ok and f then
    Warning.DressPortrait(f)
    if type(f.Bg) == "table" and f.Bg.SetAlpha then f.Bg:SetAlpha(0.9) end
    f.look = Warning.CopyDefaultLook(f)
    f.look.template = "PortraitFrameTemplate"
    return f, 62, -30
  end
  f = CreateFrame("Frame", "EscortWarningBanner", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
  local icon = f:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(ALERT)
  icon:SetSize(32, 32)
  icon:SetPoint("TOPLEFT", 10, -10)
  f.look = { template = "backdrop" }
  return f, 50, -34
end

local function createBanner()
  local f, left, top = newFrame()
  f:SetSize(WIDTH, math.max(MIN_HEIGHT, BASE_HEIGHT + LINE_HEIGHT))
  f:SetFrameStrata("HIGH")

  -- title: in the template's title bar, else our own line
  if not f.SetTitle then
    f.titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.titleText:SetPoint("TOPLEFT", left, -12)
    f.titleText:SetPoint("RIGHT", -30, 0)
    f.titleText:SetJustifyH("LEFT")
  end

  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.text:SetPoint("TOPLEFT", left, top)
  f.text:SetPoint("RIGHT", -12, 0)
  f.text:SetJustifyH("LEFT")

  f.group = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.group:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -6)
  f.group:SetPoint("RIGHT", -12, 0)
  f.group:SetJustifyH("LEFT")

  -- close button (the template's, else ours): the banner never traps the player
  f.close = f.CloseButton or CreateFrame("Button", nil, f, "UIPanelCloseButton")
  if not f.CloseButton then f.close:SetPoint("TOPRIGHT", 0, 0) end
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
  banner:SetHeight(math.max(MIN_HEIGHT, BASE_HEIGHT + LINE_HEIGHT * count))
end

function Warning.ShowBanner(title)
  banner = banner or createBanner()
  banner:ClearAllPoints()
  -- top centre of the screen, under the raid warnings; never anchored to the quest window
  banner:SetPoint("TOP", UIParent, "TOP", 0, -110)
  local heading = TITLE_COLOR .. L.BANNER_TITLE .. (title and (" : " .. title) or "") .. "|r"
  if banner.SetTitle then Try(banner.SetTitle, banner, heading) else banner.titleText:SetText(heading) end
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

function Warning.Look()
  return banner and banner.look or {}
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
