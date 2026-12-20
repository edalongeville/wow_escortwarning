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
  -- the sign gets its own frame above every part of the template (v0.1.10: drawn in the portrait's
  -- own frame, it was hidden under the portrait)
  local top = Try(f.GetFrameLevel, f) or 1
  for _, key in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer" }) do
    local part = f[key]
    if type(part) == "table" and part.GetFrameLevel then top = math.max(top, Try(part.GetFrameLevel, part) or 0) end
  end
  local layer = CreateFrame("Frame", nil, holder == f and f or holder)
  layer:SetAllPoints(portrait)
  layer:SetFrameLevel(top + 5)
  local sign = layer:CreateTexture(nil, "OVERLAY", nil, 7)
  sign:SetTexture(ALERT)
  sign:SetSize(SIGN_SIZE, SIGN_SIZE)
  sign:SetPoint("CENTER", portrait, "CENTER", 0, 1)
  f.sign, f.signLayer = sign, layer
end

-- With the bag window's outline, the portrait (and its ring) ended up under the outline: the left
-- border crossed the circle. The portrait goes above the outline (v0.1.11).
function Warning.RaisePortrait(f)
  local pc, ns9 = f.PortraitContainer, f.NineSlice
  if type(pc) ~= "table" or type(ns9) ~= "table" or not pc.SetFrameLevel or not ns9.GetFrameLevel then return end
  local outline = Try(ns9.GetFrameLevel, ns9)
  if outline then Try(pc.SetFrameLevel, pc, outline + 1) end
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
    if type(f.Bg) == "table" and f.Bg.SetAlpha then f.Bg:SetAlpha(0.9) end
    f.look = Warning.CopyDefaultLook(f)
    Warning.RaisePortrait(f)
    Warning.DressPortrait(f)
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

-- /escort look: the geometry of the banner and of the game's bag window, side by side, saved in
-- EscortWarningDB.lookDump (to compare them outside the game).
local function nameOf(o, f)
  if o == nil then return "nil" end
  if o == UIParent then return "UIParent" end
  for k, v in pairs(f) do if v == o then return "." .. tostring(k) end end
  if type(f.NineSlice) == "table" then
    for k, v in pairs(f.NineSlice) do if v == o then return ".NineSlice." .. tostring(k) end end
  end
  return tostring(Try(o.GetDebugName, o) or Try(o.GetName, o) or "?")
end

local function describe(o, f)
  local parts = {}
  local w, h = Try(o.GetSize, o)
  parts[#parts + 1] = ("size %s x %s"):format(tostring(w and math.floor(w + 0.5)), tostring(h and math.floor(h + 0.5)))
  local level = Try(o.GetFrameLevel, o)
  if level then parts[#parts + 1] = "level " .. level end
  local layer, sub = Try(o.GetDrawLayer, o)
  if layer then parts[#parts + 1] = ("layer %s %s"):format(layer, tostring(sub)) end
  local atlas = Try(o.GetAtlas, o)
  local tex = not atlas and Try(o.GetTexture, o)
  if atlas or tex then parts[#parts + 1] = "img " .. tostring(atlas or tex) end
  if Try(o.IsShown, o) == false then parts[#parts + 1] = "hidden" end
  for i = 1, (Try(o.GetNumPoints, o) or 0) do
    local p, rel, rp, x, y = Try(o.GetPoint, o, i)
    parts[#parts + 1] = ("%s>%s %s %s,%s"):format(tostring(p), nameOf(rel, f), tostring(rp),
      tostring(x and math.floor(x + 0.5)), tostring(y and math.floor(y + 0.5)))
  end
  return table.concat(parts, " | ")
end

function Warning.DumpFrame(f)
  local lines = { "frame: " .. describe(f, f) }
  for _, key in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer", "CloseButton", "Bg", "TopTileStreaks" }) do
    local part = f[key]
    if type(part) == "table" then lines[#lines + 1] = key .. ": " .. describe(part, f) end
  end
  if type(f.NineSlice) == "table" then
    lines[#lines + 1] = "NineSlice layout: " .. tostring(f.NineSlice.layoutType)
    for k, v in pairs(f.NineSlice) do
      if type(v) == "table" and v.GetObjectType and Try(v.GetObjectType, v) == "Texture" then
        lines[#lines + 1] = "  " .. tostring(k) .. ": " .. describe(v, f)
      end
    end
  end
  local pc = f.PortraitContainer
  if type(pc) == "table" and pc.portrait then lines[#lines + 1] = "portrait: " .. describe(pc.portrait, f) end
  if f.signLayer then lines[#lines + 1] = "sign layer: " .. describe(f.signLayer, f) end
  if f.sign then lines[#lines + 1] = "sign: " .. describe(f.sign, f) end
  table.sort(lines, function(a, b) return a < b end)
  return lines
end

function Warning.DumpLook()
  local dump = {}
  if banner then dump.banner = Warning.DumpFrame(banner) end
  local bag = _G.ContainerFrameCombinedBags or _G.ContainerFrame1
  if type(bag) == "table" then dump.bag = Warning.DumpFrame(bag) end
  return dump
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
