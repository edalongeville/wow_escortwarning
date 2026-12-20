-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH", "SetAlpha",
}) do NOOP[name] = true end

local FrameMethods = {}
local function newFrame(kind, name, parent)
  local f = { _kind = kind, _name = name, _parent = parent, _scripts = {}, _shown = true, _points = {} }
  setmetatable(f, {
    __index = function(_, k)
      if FrameMethods[k] then return FrameMethods[k] end
      if NOOP[k] then return M.noop end
    end,
  })
  if name then _G[name] = f end
  return f
end
M.newFrame = newFrame

-- PortraitFrameTemplate: the parts the banner uses (title bar, portrait, close button, background,
-- outline corners), with what they were given recorded on the frame.
local function portraitFrame(f)
  f.SetTitle = function(self, t) self._title = t end
  f.SetPortraitToAsset = function(self, a) self._portrait = a end
  f.CloseButton = newFrame("Button", nil, f)
  f.Bg = newFrame("Texture", nil, f)
  f.NineSlice = newFrame("Frame", nil, f)
  for _, k in ipairs({ "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner" }) do
    local piece = newFrame("Texture", nil, f.NineSlice)
    piece.SetDrawLayer = function(self, layer, sub) self._layer = layer .. sub end
    f.NineSlice[k] = piece
  end
  return f
end

function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.RegisterEvent(self, e) M.events[e] = self end
function FrameMethods.Show(self) self._shown = true end
function FrameMethods.Hide(self) self._shown = false end
function FrameMethods.IsShown(self) return self._shown end
function FrameMethods.SetSize(self, w, h) self._w, self._h = w, h end
function FrameMethods.SetHeight(self, h) self._h = h end
function FrameMethods.SetPoint(self, ...) self._points[#self._points + 1] = { ... } end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.SetText(self, t) self._text = t end
function FrameMethods.GetText(self) return self._text end
function FrameMethods.SetWidth(self, w) self._w = w end
function FrameMethods.SetChecked(self, v) self._checked = v and true or false end
function FrameMethods.GetChecked(self) return self._checked end
function FrameMethods.SetAutoFocus() end
function FrameMethods.SetColorTexture(self, ...) self._color = { ... } end
function FrameMethods.SetRotation(self, r) self._rotation = r end
function FrameMethods.GetStringHeight() return 39 end
function FrameMethods.SetCursorPosition(self, p) self._cursor = p end
function FrameMethods.ClearFocus(self) if self._scripts.OnEditFocusLost then self._scripts.OnEditFocusLost(self) end end
function FrameMethods.HookScript(self, n, fn) self._hooks = self._hooks or {}; self._hooks[n] = fn end
function FrameMethods.CreateTexture(self)
  local t = newFrame("Texture", nil, self)
  self._textures = self._textures or {}
  table.insert(self._textures, t)
  return t
end
-- font strings record their text on their parent, so a test can find a label by its text
function FrameMethods.CreateFontString(self)
  local fs = newFrame("FontString", nil, self)
  self._labels = self._labels or {}
  fs.SetText = function(s, t)
    s._text = t
    if t then self._labels[t] = s end
  end
  return fs
end

-- opts.units: { [unit] = { name, dead, offline, inRange, hp, hpMax, mana, manaMax, powerType } }
-- opts.quest: { title, objectives }
function M.load(opts)
  opts = opts or {}
  M.events, M.printed, M.popups, M.sounds, M.notices, M.accepted = {}, {}, {}, {}, {}, 0
  M.units = opts.units or { player = { name = "Garzak", hp = 100, hpMax = 100, powerType = 1 } }
  M.quest = opts.quest or {}
  M.raid = opts.raid or false

  _G.EscortWarningDB = opts.db
  -- opts.settings: the game's Settings panel (else none, as on a client without it)
  M.settings = { registered = nil, opened = nil }
  if opts.settings then
    _G.Settings = {
      RegisterCanvasLayoutCategory = function(panel, name)
        return { panel = panel, name = name, GetID = function() return name end }
      end,
      RegisterAddOnCategory = function(c) M.settings.registered = c end,
      OpenToCategory = function(id)
        if id == M.settings.registered:GetID() then M.settings.opened = M.settings.registered end
      end,
    }
  else
    _G.Settings = nil
  end
  _G.EscortWarningBanner = nil
  _G.SlashCmdList = {}
  _G.StaticPopupDialogs = {}
  _G.UIParent = newFrame("Frame", "UIParent")
  _G.QuestFrame = newFrame("Frame", "QuestFrame")
  _G.QuestFrameAcceptButton = newFrame("Button", "QuestFrameAcceptButton")
  _G.QuestFrameAcceptButton:SetScript("OnClick", function() _G.AcceptQuest() end)
  _G.SOUNDKIT = { RAID_WARNING = 8959 }
  _G.RaidWarningFrame = {}
  _G.ChatTypeInfo = { RAID_WARNING = {} }

  _G.GetLocale = function() return opts.locale or "enUS" end
  _G.CreateFrame = function(kind, name, parent, template)
    local f = newFrame(kind, name, parent)
    if template == "PortraitFrameTemplate" then portraitFrame(f) end
    -- the options page's widgets, listed on their parent in creation order
    if parent and kind ~= "Frame" then
      local list = ({ CheckButton = "_checks", EditBox = "_boxes", Button = "_buttons" })[kind]
      if list then
        parent[list] = parent[list] or {}
        table.insert(parent[list], f)
      end
    end
    return f
  end
  _G.print = function(...) M.printed[#M.printed + 1] = table.concat({ tostringAll(...) }, " ") end
  _G.PlaySound = function(id) M.sounds[#M.sounds + 1] = id end
  _G.RaidNotice_AddMessage = function(_, msg) M.notices[#M.notices + 1] = msg end
  _G.StaticPopup_Show = function(name, text)
    M.popups[#M.popups + 1] = { name = name, text = text, dialog = _G.StaticPopupDialogs[name] }
  end
  _G.StaticPopup_Hide = M.noop
  M.timers = {}
  _G.C_Timer = { After = function(delay, fn) M.timers[#M.timers + 1] = { delay = delay, fn = fn } end }
  _G.AcceptQuest = function() M.accepted = M.accepted + 1 end
  _G.GetTitleText = function() return M.quest.title end
  _G.GetObjectiveText = function() return M.quest.objectives end
  _G.IsInRaid = function() return M.raid end

  local function u(unit) return M.units[unit] end
  _G.UnitExists = function(unit) return u(unit) ~= nil end
  _G.UnitName = function(unit) return u(unit) and u(unit).name end
  _G.UnitIsConnected = function(unit) return not u(unit).offline end
  _G.UnitIsDeadOrGhost = function(unit) return u(unit).dead or false end
  _G.UnitHealth = function(unit) return u(unit).hp or 100 end
  _G.UnitHealthMax = function(unit) return u(unit).hpMax or 100 end
  _G.UnitPowerType = function(unit) return u(unit).powerType or 1 end
  _G.UnitPower = function(unit) return u(unit).mana or 100 end
  _G.UnitPowerMax = function(unit) return u(unit).manaMax or 100 end
  _G.UnitInRange = function(unit)
    local inRange = u(unit).inRange
    if inRange == nil then inRange = true end
    return inRange, true
  end
  _G.CheckInteractDistance = function() return true end
  -- opts.secret: values the client hides from addons, like Forever does for health and power
  M.SECRET = {}
  _G.issecretvalue = function(v) return v == M.SECRET end
  if opts.secret then
    _G.UnitHealth = function() return M.SECRET end
    _G.UnitPower = function() return M.SECRET end
    _G.UnitInRange = function() return M.SECRET, M.SECRET end
  end

  local ns = {}
  local toc = io.open("EscortWarning/EscortWarning.toc"):read("*a")
  for file in toc:gmatch("\n([%w_]+%.lua)") do
    local chunk = assert(loadfile("EscortWarning/" .. file))
    chunk("EscortWarning", ns)
  end
  M.fire("ADDON_LOADED", "EscortWarning")
  M.fire("PLAYER_LOGIN")
  return ns
end

function _G.tostringAll(...)
  local t = {}
  for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end
  return unpack(t)
end

function M.fire(event, ...)
  local f = M.events[event]
  if f then f._scripts.OnEvent(f, event, ...) end
end

function M.clickAccept()
  local b = _G.QuestFrameAcceptButton
  b._scripts.OnClick(b, "LeftButton")
end

function M.runTimers()
  local t = M.timers
  M.timers = {}
  for _, timer in ipairs(t) do timer.fn() end
end

function M.slash(msg) _G.SlashCmdList.ESCORTWARNING(msg) end

return M
