-- minimalna simulacia WoW API pre test addonu (Lua 5.1)
local frames, events = {}, {}
local function newObj(kind, name)
  local o = { _kind = kind, _scripts = {}, _shown = true, _h = 10, _w = 10, _text = "", _v = 0, _name = name }
  return setmetatable(o, { __index = function(t, k)
    if type(k) == "string" and k:sub(1, 1) == "_" then return nil end
    if k == "data" or k == "ScrollBar" or k == "sel" or k == "chk" then return nil end
    local m = rawget(_G, "MOCK_METHODS")[k]
    if m then return m end
    return function() return nil end
  end })
end
MOCK_METHODS = {
  SetScript = function(s, n, fn) s._scripts[n] = fn end,
  GetScript = function(s, n) return s._scripts[n] end,
  Show = function(s) local was = s._shown s._shown = true if not was and s._scripts.OnShow then s._scripts.OnShow(s) end end,
  Hide = function(s) s._shown = false end,
  SetShown = function(s, v) if v then s:Show() else s:Hide() end end,
  IsShown = function(s) return s._shown end,
  SetSize = function(s, w, h) s._w, s._h = w, h end,
  SetHeight = function(s, h) s._h = h end, GetHeight = function(s) return s._h end,
  SetWidth = function(s, w) s._w = w end, GetWidth = function(s) return s._w end,
  SetText = function(s, t) s._text = t end, GetText = function(s) return s._text end,
  GetStringHeight = function(s) return 14 * math.max(1, math.ceil(#(s._text or "") / 90)) end,
  CreateFontString = function(s) return newObj("FontString") end,
  CreateTexture = function(s) return newObj("Texture") end,
  GetFontString = function(s) s._fs = s._fs or newObj("FontString") return s._fs end,
  SetFontString = function(s, fs) s._fs = fs end,
  GetVerticalScroll = function(s) return s._v end, SetVerticalScroll = function(s, v) s._v = v end,
  GetPoint = function() return "CENTER", nil, "CENTER", 0, 0 end,
  GetCenter = function() return 0, 0 end, GetEffectiveScale = function() return 1 end,
  RegisterEvent = function(s, e) events[e] = events[e] or {} table.insert(events[e], s) end,
  SetValue = function(s, v) s._val = v end,
  Click = function(s, btn) if s._scripts.OnClick then s._scripts.OnClick(s, btn or "LeftButton") end end,
}
function CreateFrame(kind, name, parent, template)
  local o = newObj(kind, name)
  o._shown = true
  if name then _G[name] = o end
  if template == "UIPanelScrollFrameTemplate" then o.ScrollBar = newObj("Slider") end
  frames[#frames + 1] = o
  return o
end
function FireEvent(e, ...) for _, fr in ipairs(events[e] or {}) do fr._scripts.OnEvent(fr, e, ...) end end
UIParent = CreateFrame("Frame", "UIParent") Minimap = CreateFrame("Frame", "Minimap")
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
GameFontNormal, GameFontNormalSmall, GameFontHighlightSmall, ChatFontNormal = {}, {}, {}, {}
UISpecialFrames = {} tinsert = table.insert SlashCmdList = {}
BackdropTemplateMixin = {}
C_Timer = { After = function(_, fn) fn() end }
SENT = {}
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end,
  SendAddonMessage = function(p, m, ch) SENT[#SENT + 1] = m end }
MOCK = { class = "SHAMAN", name = "Deveol", level = 49, zone = "Desolace", group = false, title = nil, equip = {} }
function UnitClass() return MOCK.class, MOCK.class end
function UnitName() return MOCK.name end
function UnitLevel() return MOCK.level end
function IsInGroup() return MOCK.group end
function IsInRaid() return false end
function GetRealZoneText() return MOCK.zone end
function GetZoneText() return MOCK.zone end
function GetSubZoneText() return "" end
function GetTitleText() return MOCK.title end
function GetInventoryItemLink(_, slot) local n = MOCK.equip[slot] return n and ("|cff0070dd|Hitem:1::|h[" .. n .. "]|h|r") end
function IsShiftKeyDown() return MOCK.shift end
CHAT = {}
function ChatEdit_InsertLink(t) CHAT[#CHAT + 1] = t return true end
PRINTS = {}
function print(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end PRINTS[#PRINTS + 1] = table.concat(t, " ") end
ALLFRAMES = frames
