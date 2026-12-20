-- Options page in the game's Settings panel (Options -> AddOns -> EscortWarning), also opened by
-- /escort. Built like WhoRolled's: a canvas category with plain widgets.
--   EscortWarning <version>
--   ----------------- <> -----------------
--   What the addon does (in the client's language)
--   ----------------- <> -----------------
--   [x] Ask for confirmation after clicking Accept
--   Escort quest detection
--     French:  <escort, accompagn, protég>  [Default]
--     English: <escort, accompan, protect>  [Default]
local ADDON, ns = ...
local L = ns.L
local Try = ns.Try
local Detect = ns.Detect

local Options = {}
ns.Options = Options

local category
local refreshers = {} -- fill the widgets from the saved settings, each time the page shows

local function db() return EscortWarningDB end

function Options.Version()
  return Try(C_AddOns and C_AddOns.GetAddOnMetadata, ADDON, "Version")
    or Try(GetAddOnMetadata, ADDON, "Version") or "?"
end

-- Saves a language's words from the text typed. An empty box, or the default words, saves
-- nothing: the language follows its defaults (and any later change to them).
function Options.SetWords(language, text)
  local words = Detect.ParseWords(text)
  local isDefault = Detect.FormatWords(words) == Detect.FormatWords(Detect.DEFAULTS[language])
  db().words = db().words or {}
  db().words[language] = (#words > 0 and not isDefault) and words or nil
end

local function refresh()
  for _, fn in ipairs(refreshers) do fn() end
end

local function build()
  local panel = CreateFrame("Frame")
  panel.name = ADDON
  panel:SetScript("OnShow", refresh)

  local y = -16
  local function label(text, x, template)
    local fs = panel:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
  end

  -- a thin gold line fading out at both ends, with a small diamond in its middle
  local WIDTH, GOLD = 560, { 0.85, 0.7, 0.4 }
  -- gold, from one alpha to the other left to right; a plain line where gradients are missing
  local function fade(tex, fromAlpha, toAlpha)
    local r, g, b = GOLD[1], GOLD[2], GOLD[3]
    tex:SetColorTexture(1, 1, 1, 1)
    local done = CreateColor and Try(function()
      tex:SetGradient("HORIZONTAL", CreateColor(r, g, b, fromAlpha), CreateColor(r, g, b, toAlpha))
      return true
    end)
    if not done then tex:SetColorTexture(r, g, b, 0.6) end
  end
  local function separator()
    y = y - 10
    local half = WIDTH / 2 - 8
    local left = panel:CreateTexture(nil, "ARTWORK")
    left:SetSize(half, 1)
    left:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
    fade(left, 0, 0.8)
    local right = panel:CreateTexture(nil, "ARTWORK")
    right:SetSize(half, 1)
    right:SetPoint("TOPLEFT", panel, "TOPLEFT", 16 + WIDTH - half, y)
    fade(right, 0.8, 0)
    local diamond = panel:CreateTexture(nil, "ARTWORK")
    diamond:SetSize(6, 6)
    diamond:SetPoint("CENTER", panel, "TOPLEFT", 16 + WIDTH / 2, y)
    diamond:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    Try(diamond.SetRotation, diamond, math.pi / 4)
    y = y - 14
  end

  label(ADDON .. " " .. Options.Version(), 16, "GameFontNormalLarge")
  y = y - 20
  separator()
  local intro = label(L.OPT_INTRO, 16)
  intro:SetWidth(WIDTH)
  -- its real height (two or three lines with the wrap): this page is not the protected quest window
  y = y - math.max(28, Try(intro.GetStringHeight, intro) or 42)
  separator()

  local confirm = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  confirm:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  confirm:SetScript("OnClick", function(self) db().confirm = self:GetChecked() and true or false end)
  y = y - 6
  label(L.OPT_CONFIRM, 48)
  refreshers[#refreshers + 1] = function() confirm:SetChecked(db().confirm) end
  y = y - 40

  label(L.OPT_DETECTION, 16, "GameFontNormal")
  y = y - 20
  local hint = label(L.OPT_DETECTION_HINT, 16, "GameFontDisableSmall")
  hint:SetWidth(WIDTH)
  y = y - 48 -- the explanation takes three lines

  for _, language in ipairs(Detect.LANGUAGES) do
    label(L["LANG_" .. language], 16)
    local box = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", panel, "TOPLEFT", 110, y + 5)
    box:SetSize(360, 20)
    box:SetAutoFocus(false)
    -- the text is set again each time the box shows, with the cursor at its start: filled while
    -- the page was hidden, the box showed empty (its text scrolled out of view) (v0.2.1)
    local function show()
      box:SetText(Detect.FormatWords(Detect.Words(db().words, language)))
      Try(box.SetCursorPosition, box, 0)
    end
    box:SetScript("OnShow", show)
    local function save()
      Options.SetWords(language, box:GetText())
      show() -- as saved: cleaned up, or the defaults back for an empty box
    end
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self)
      show()
      self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", save)
    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(90, 22)
    reset:SetPoint("LEFT", box, "RIGHT", 10, 0)
    reset:SetText(L.OPT_DEFAULT)
    reset:SetScript("OnClick", function()
      Options.SetWords(language, "")
      show()
    end)
    refreshers[#refreshers + 1] = show
    y = y - 32
  end

  category = Settings.RegisterCanvasLayoutCategory(panel, ADDON)
  Settings.RegisterAddOnCategory(category)
  refresh()
  -- a page shown for the first time gets no OnShow: refresh when the Settings panel opens too
  local settingsPanel = _G.SettingsPanel
  if settingsPanel and settingsPanel.HookScript then settingsPanel:HookScript("OnShow", refresh) end
  Options.panel = panel
end

function Options.Build()
  if category or type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function" then
    return
  end
  local ok, err = pcall(build)
  if not ok then ns.Print(L.OPT_UNAVAILABLE, err) end
end

function Options.Open()
  local id = category and category.GetID and category:GetID()
  if not id or not Try(function() Settings.OpenToCategory(id) return true end) then
    ns.Print(L.OPT_UNAVAILABLE)
  end
end
