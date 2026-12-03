-- Duo Plan: checklist questov a gearu pre dvoch hracov (shaman + druid)
-- /duo            otvori/zatvori okno
-- /duo dalej      male okno "co je na rade" (tracker)
-- /duo kod        ukaze kod postupu (ten isty ako na webe)
-- /duo import     vlozit kod od kamosa
-- /duo sync       posle postup do party
-- /duo rola s/d   ak hras inu postavu nez shamana/druida
-- /duo mierka 0.9 velkost okna
-- /duo minimap    skryt/ukazat tlacidlo pri minimape

local ADDON, ns = ...
local D = ns.D
local PREFIX = "DuoPlan1"
local AL = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local C_S, C_D = "|cff4fc6c0", "|cff7cc47c"

local role -- "s" alebo "d"
local ROWS, PAIRS, ROWSEC = {}, {}, {}
local f, scroll, child, header, tracker, mmb
local rowPool, txtPool = {}, {}
local curSec = 1
local refreshTracker -- forward

local function say(msg) print("|cff4fc6c0Duo plan:|r " .. msg) end

-- ---------------------------------------------------------------- data
local function owners(r)
  if r.k == "q" then return { "s", "d" } end
  return { r.o }
end

for si, s in ipairs(D.sections) do
  for _, gr in ipairs(s.groups) do
    for _, r in ipairs(gr.rows) do
      ROWS[#ROWS + 1] = r
      ROWSEC[r] = si
      r.gh = gr.h
      for _, p in ipairs(owners(r)) do PAIRS[#PAIRS + 1] = { r.id, p } end
    end
  end
end

local function other(p) if p == "s" then return "d" end return "s" end
local function minLevel(r) return r.lv and tonumber(r.lv:match("%d+")) end
local function norm(s) return ((s or ""):lower():gsub("[^%w]", "")) end
local function myLevel() return (UnitLevel and UnitLevel("player")) or 60 end

local function isOn(id, p)
  if p == role then return DuoPlanChar.done[id] and true or false end
  return DuoPlanDB.partner[id] and true or false
end

local function setOn(id, p, v)
  if p == role then DuoPlanChar.done[id] = v or nil
  else DuoPlanDB.partner[id] = v or nil end
end

local function isMine(r) return r.k == "q" or r.o == role end

-- ---------------------------------------------------------------- kod (rovnaky ako web)
function ns.toBase36(n)
  local digits, s = "0123456789abcdefghijklmnopqrstuvwxyz", ""
  if n == 0 then return "0" end
  while n > 0 do
    local d = n % 36
    s = digits:sub(d + 1, d + 1) .. s
    n = math.floor(n / 36)
  end
  return s
end

-- verzia zoznamu = hash z poradia riadkov; ked sa zoznam zmeni, stary kod sa odmietne
local VER
do
  local h = 0
  for _, pr in ipairs(PAIRS) do
    local str = pr[1] .. pr[2] .. ","
    for i = 1, #str do h = (h * 31 + str:byte(i)) % 2147483647 end
  end
  VER = ns.toBase36(h)
end
local COUNT36 = ns.toBase36(#PAIRS)

local function encode(bits)
  local out = {}
  for i = 1, #bits, 6 do
    local v = 0
    for j = 0, 5 do v = v * 2 + (bits[i + j] or 0) end
    out[#out + 1] = AL:sub(v + 1, v + 1)
  end
  return table.concat(out)
end

local function decode(str)
  local bits = {}
  for i = 1, #str do
    local v = AL:find(str:sub(i, i), 1, true)
    if not v then return nil end
    v = v - 1
    for j = 5, 0, -1 do bits[#bits + 1] = math.floor(v / (2 ^ j)) % 2 end
  end
  return bits
end

local function makeCode()
  local bits = {}
  for i, pr in ipairs(PAIRS) do bits[i] = isOn(pr[1], pr[2]) and 1 or 0 end
  return "DUO2." .. VER .. "." .. encode(bits)
end

local function readCode(code)
  code = (code or ""):gsub("%s", "")
  local v, n, body = code:match("^DUO([12])%.([0-9a-z]+)%.([A-Za-z0-9_%-]+)$")
  if not v then return nil, "Neplatny kod (ma zacinat DUO2. alebo DUO1.)" end
  if (v == "2" and n ~= VER) or (v == "1" and n ~= COUNT36) then
    return nil, "Kod je z inej verzie zoznamu - treba rovnaku verziu webu aj addonu"
  end
  local bits = decode(body)
  if not bits then return nil, "Neplatny kod" end
  return bits
end

local function applyCode(code, all)
  local bits, err = readCode(code)
  if not bits then return false, err end
  for i, pr in ipairs(PAIRS) do
    if all or pr[2] ~= role then setOn(pr[1], pr[2], bits[i] == 1) end
  end
  return true
end
ns.makeCode, ns.applyCode, ns.encode, ns.decode, ns.VER = makeCode, applyCode, encode, decode, VER

-- ---------------------------------------------------------------- party sync
local function myBits()
  local bits = {}
  for _, pr in ipairs(PAIRS) do
    if pr[2] == role then bits[#bits + 1] = DuoPlanChar.done[pr[1]] and 1 or 0 end
  end
  return bits
end

local function channel()
  if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
  if IsInRaid and IsInRaid() then return "RAID" end
  if IsInGroup and IsInGroup() then return "PARTY" end
  return nil
end

local function sendRaw(msg)
  local ch = channel()
  if not ch or not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
  pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, ch)
end

local sendPending = false
local function sendState()
  if sendPending or not role then return end
  sendPending = true
  local function go()
    sendPending = false
    sendRaw("S:" .. role .. ":" .. VER .. ":" .. encode(myBits()))
  end
  if C_Timer and C_Timer.After then C_Timer.After(1.5, go) else go() end
end

local function onAddonMsg(prefix, text, _, sender)
  if prefix ~= PREFIX or not text then return end
  local me = UnitName("player")
  local who = sender and (Ambiguate and Ambiguate(sender, "none") or sender)
  if who == me then return end
  if text == "R" then sendState() return end
  local p, n, body = text:match("^S:([sd]):([0-9a-z]+):(.*)$")
  if not p or p == role then return end
  if n ~= VER and n ~= COUNT36 then
    if not ns.warnedVer then
      ns.warnedVer = true
      say("kamos ma inu verziu addonu - postup sa nesynchronizuje, kym nemate rovnaku.")
    end
    return
  end
  local bits = decode(body)
  if not bits then return end
  local k = 0
  for _, pr in ipairs(PAIRS) do
    if pr[2] == p then
      k = k + 1
      DuoPlanDB.partner[pr[1]] = (bits[k] == 1) or nil
    end
  end
  DuoPlanDB.partnerName = who
  ns.refresh()
end

-- ---------------------------------------------------------------- automaticke odskrtavanie
local function markAuto(r, why)
  if isOn(r.id, role) then return false end
  setOn(r.id, role, true)
  say("odskrtnute " .. (r.k == "q" and "quest " or "") .. "|cffffd100" .. r.n .. "|r (" .. why .. ")")
  return true
end

local function checkQuests()
  local turned, any = DuoPlanChar.turned, false
  for _, r in ipairs(ROWS) do
    if r.qn then
      local all = true
      for _, t in ipairs(r.qn) do if not turned[norm(t)] then all = false break end end
      if all and markAuto(r, "odovzdany") then any = true end
    end
  end
  return any
end

local function checkGear()
  if not GetInventoryItemLink then return false end
  local have = {}
  for slot = 1, 19 do
    local link = GetInventoryItemLink("player", slot)
    local name = link and link:match("%[(.-)%]")
    if name then have[norm(name)] = true end
  end
  local any = false
  for _, r in ipairs(ROWS) do
    if r.gn and r.o == role then
      for _, n in ipairs(r.gn) do
        if have[norm(n)] then
          if markAuto(r, "nasadene") then any = true end
          break
        end
      end
    end
  end
  return any
end

local function afterAuto(changed)
  if changed then sendState() ns.refresh() end
end

-- ---------------------------------------------------------------- UI helpers
local BT = BackdropTemplateMixin and "BackdropTemplate" or nil

local function backdrop(fr, bg, border)
  if fr.SetBackdrop then
    fr:SetBackdrop({
      bgFile = bg or "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = border or "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
  end
end

local function button(parent, text, w, h)
  local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
  if not ok or not b then
    b = CreateFrame("Button", nil, parent, BT)
    backdrop(b, "Interface\\ChatFrame\\ChatFrameBackground")
    if b.SetBackdropColor then b:SetBackdropColor(0.25, 0.08, 0.08, 0.9) end
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER")
    b:SetFontString(fs)
  end
  b:SetSize(w, h or 22)
  b:SetText(text)
  return b
end

local function names()
  return DuoPlanDB.names or { s = "Deveol", d = "Dreamer" }
end

local function progress(p, si)
  local tot, dn = 0, 0
  for _, r in ipairs(ROWS) do
    if (not si or ROWSEC[r] == si) then
      for _, o in ipairs(owners(r)) do
        if o == p then
          tot = tot + 1
          if isOn(r.id, p) then dn = dn + 1 end
        end
      end
    end
  end
  return dn, tot
end

local function makeBar(parent, r, g, b)
  local bar = CreateFrame("StatusBar", nil, parent)
  bar:SetSize(250, 14)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetStatusBarColor(r, g, b)
  bar:SetMinMaxValues(0, 1)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.5)
  bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.text:SetPoint("CENTER")
  return bar
end

-- ---------------------------------------------------------------- rows
local ROW_H, WIDTH = 38, 580

local function getText(i)
  local t = txtPool[i]
  if not t then
    t = child:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetJustifyH("LEFT")
    t:SetWidth(WIDTH - 24)
    if t.SetWordWrap then t:SetWordWrap(true) end
    txtPool[i] = t
  end
  t:Show()
  return t
end

local function showTip(row)
  local r = row.data
  if not r then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  GameTooltip:AddLine(r.n, 1, 0.82, 0, true)
  if r.k == "q" then
    local ml = minLevel(r)
    if r.lv and r.lv ~= "-" then
      local low = ml and ml > myLevel()
      GameTooltip:AddLine("Level " .. r.lv .. (r.e and "  ELITE" or "") .. (low and "  (zatial nizky level)" or ""),
        1, low and 0.2 or 0.6, low and 0.2 or 0.4)
    end
    GameTooltip:AddLine(r.w, 0.7, 0.7, 0.7, true)
    if r.t and r.t ~= "" then GameTooltip:AddLine(r.t, 1, 1, 1, true) end
    if r.r and r.r ~= "" then GameTooltip:AddLine("Odmena: " .. r.r, 0.3, 1, 0.3, true) end
  else
    GameTooltip:AddLine(r.sp .. " - " .. r.sl, 0.6, 0.8, 1)
    GameTooltip:AddLine(r.src, 1, 1, 1, true)
    if r.alt and r.alt ~= "" then GameTooltip:AddLine(r.alt, 0.7, 0.7, 0.7, true) end
  end
  local n = names()
  local ps = {}
  for _, p in ipairs(owners(r)) do
    ps[#ps + 1] = n[p] .. ": " .. (isOn(r.id, p) and "hotovo" or "nie")
  end
  GameTooltip:AddLine(table.concat(ps, "   "), 0.6, 0.6, 1)
  if r.qn then GameTooltip:AddLine("Odskrtne sa samo po odovzdani questu.", 0.5, 0.5, 0.5, true) end
  if r.gn and r.o == role then GameTooltip:AddLine("Odskrtne sa samo, ked si to nasadis.", 0.5, 0.5, 0.5, true) end
  GameTooltip:AddLine("Klik na stvorcek = hotovo   Shift+klik = nazov do chatu", 0.5, 0.5, 0.5, true)
  GameTooltip:Show()
end

local function toChat(text)
  if ChatEdit_InsertLink and ChatEdit_InsertLink(text) then return end
  if ChatFrame_OpenChat then ChatFrame_OpenChat(text) end
end

local function getRow(i)
  local row = rowPool[i]
  if not row then
    row = CreateFrame("Button", nil, child)
    row:SetSize(WIDTH - 20, ROW_H)
    local hl = row:CreateTexture(nil, "BACKGROUND")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.06)
    hl:Hide()
    row.hl = hl

    local box = CreateFrame("Button", nil, row, BT)
    box:SetSize(22, 22)
    box:SetPoint("LEFT", 2, 0)
    backdrop(box, "Interface\\ChatFrame\\ChatFrameBackground")
    if box.SetBackdropColor then box:SetBackdropColor(0, 0, 0, 0.6) end
    local chk = box:CreateTexture(nil, "OVERLAY")
    chk:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    chk:SetSize(26, 26)
    chk:SetPoint("CENTER")
    box.chk = chk
    row.box = box

    local mate = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    mate:SetPoint("LEFT", box, "RIGHT", 4, 0)
    mate:SetWidth(18)
    row.mate = mate

    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("TOPLEFT", 50, -3)
    t:SetPoint("RIGHT", -4, 0)
    t:SetJustifyH("LEFT")
    t:SetWordWrap(false)
    row.title = t

    local sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -2)
    sub:SetPoint("RIGHT", -4, 0)
    sub:SetJustifyH("LEFT")
    sub:SetWordWrap(false)
    row.sub = sub

    box:SetScript("OnClick", function()
      local r = row.data
      if not r or not row.canTick then return end
      setOn(r.id, role, not isOn(r.id, role))
      ns.refresh()
      sendState()
    end)
    -- klik na riadok uz neodskrtava (iba stvorcek), Shift+klik vlozi nazov do chatu
    row:SetScript("OnClick", function()
      if row.data and IsShiftKeyDown and IsShiftKeyDown() then toChat(row.data.n) end
    end)
    row:SetScript("OnEnter", function() hl:Show() showTip(row) end)
    row:SetScript("OnLeave", function() hl:Hide() GameTooltip:Hide() end)
    box:SetScript("OnEnter", function() hl:Show() showTip(row) end)
    box:SetScript("OnLeave", function() hl:Hide() GameTooltip:Hide() end)
    rowPool[i] = row
  end
  row:Show()
  return row
end

function ns.refresh()
  if refreshTracker then refreshTracker() end
  if not f or not f:IsShown() then return end
  for _, r in ipairs(rowPool) do r:Hide() end
  for _, h in ipairs(txtPool) do h:Hide() end
  local n = names()
  local sec = D.sections[curSec]
  local onlyMine, hideDone = DuoPlanDB.onlyMine, DuoPlanDB.hideDone
  local lvl = myLevel()
  local y, ri, ti = -4, 0, 0

  local function text(str, font, r, g, b, gap)
    ti = ti + 1
    local t = getText(ti)
    t:SetFontObject(font)
    t:SetTextColor(r, g, b)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", 8, y - (gap or 4))
    t:SetText(str)
    y = y - (gap or 4) - (t:GetStringHeight() or 14) - 2
  end

  -- uvod sekcie: popis a poznamky (na webe boli, v addone chybali)
  if sec.lead and sec.lead ~= "" then text(sec.lead, GameFontHighlightSmall, 0.75, 0.75, 0.75) end
  for _, note in ipairs(sec.notes or {}) do text("> " .. note, GameFontHighlightSmall, 1, 0.82, 0.3) end

  for _, gr in ipairs(sec.groups) do
    local first = true
    for _, r in ipairs(gr.rows) do
      local mine = isMine(r)
      local done = isOn(r.id, role) or (r.k == "g" and r.o ~= role and isOn(r.id, r.o))
      if (mine or not onlyMine) and not (hideDone and done) then
        if first then
          text(gr.h, GameFontNormal, 1, 0.82, 0, 10)
          y = y - 2
          first = false
        end
        ri = ri + 1
        local row = getRow(ri)
        row.data = r
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 6, y)
        row.canTick = mine
        local myDone = row.canTick and isOn(r.id, role) or (not row.canTick and isOn(r.id, r.o))
        row.box.chk:SetShown(myDone)
        row.box:SetAlpha(row.canTick and 1 or 0.4)
        local mateTxt = ""
        if r.k == "q" and isOn(r.id, other(role)) then
          mateTxt = (other(role) == "s" and C_S or C_D) .. n[other(role)]:sub(1, 1) .. "|r"
        end
        row.mate:SetText(mateTxt)
        local tag = ""
        if r.k == "g" then tag = ((r.o == "s") and C_S or C_D) .. "[" .. r.sp .. "]|r " end
        local lv = ""
        if r.k == "q" and r.lv and r.lv ~= "-" then
          local ml = minLevel(r)
          lv = ((ml and ml > lvl) and "  |cffff4040" or "  |cff999999") .. r.lv .. "|r"
        end
        local el = r.e and "  |cffff5555ELITE|r" or ""
        local name = r.n
        if myDone then name = "|cff808080" .. name .. "|r" end
        row.title:SetText(tag .. name .. lv .. el)
        row.sub:SetText(r.k == "q" and r.w or (r.sl .. " - " .. r.src))
        y = y - ROW_H
      end
    end
  end
  if ri == 0 then text("Vsetko hotove v tomto filtri.", GameFontNormal, 0.6, 1, 0.6, 12) end
  child:SetHeight(-y + 8)
  local maxV = math.max(0, child:GetHeight() - scroll:GetHeight())
  if scroll:GetVerticalScroll() > maxV then scroll:SetVerticalScroll(maxV) end
  if scroll.ScrollBar and scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end

  for _, p in ipairs({ "s", "d" }) do
    local dn, tot = progress(p)
    local bar = f.bars[p]
    bar:SetValue(tot > 0 and dn / tot or 0)
    bar.text:SetText(string.format("%s  %d/%d", n[p], dn, tot))
  end
  header:SetText(DuoPlanDB.partnerName and ("sync: " .. DuoPlanDB.partnerName) or "")
  for i, b in ipairs(f.tabs) do
    local dn, tot = progress(role, i)
    b:SetText(D.sections[i].tab .. " |cffaaaaaa" .. dn .. "/" .. tot .. "|r")
    local fs = b:GetFontString()
    if i == curSec then
      b:LockHighlight()
      if fs then fs:SetTextColor(1, 1, 1) end
    else
      b:UnlockHighlight()
      if fs then fs:SetTextColor(1, 0.82, 0) end
    end
    if b.sel then b.sel:SetShown(i == curSec) end
  end
  f.mineBtn:SetText(onlyMine and "Len moje: ANO" or "Len moje: NIE")
  f.doneBtn:SetText(hideDone and "Hotove: skryte" or "Hotove: vidno")
end

-- ---------------------------------------------------------------- code dialog
local dlg
local function codeDialog(mode)
  if not dlg then
    dlg = CreateFrame("Frame", "DuoPlanCodeFrame", UIParent, BT)
    dlg:SetSize(520, 130)
    dlg:SetPoint("CENTER", 0, 120)
    dlg:SetFrameStrata("DIALOG")
    backdrop(dlg)
    dlg:EnableMouse(true)
    tinsert(UISpecialFrames, "DuoPlanCodeFrame")
    dlg.title = dlg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dlg.title:SetPoint("TOP", 0, -12)
    local ok, eb = pcall(CreateFrame, "EditBox", nil, dlg, "InputBoxTemplate")
    if not ok or not eb then
      eb = CreateFrame("EditBox", nil, dlg, BT)
      backdrop(eb, "Interface\\ChatFrame\\ChatFrameBackground")
      eb:SetFontObject(ChatFontNormal)
      eb:SetTextInsets(6, 6, 0, 0)
    end
    eb:SetSize(470, 24)
    eb:SetPoint("TOP", 0, -40)
    eb:SetAutoFocus(true)
    eb:SetScript("OnEscapePressed", function() dlg:Hide() end)
    dlg.eb = eb
    dlg.msg = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.msg:SetPoint("TOP", eb, "BOTTOM", 0, -6)
    dlg.b1 = button(dlg, "", 150)
    dlg.b1:SetPoint("BOTTOMLEFT", 20, 12)
    dlg.b2 = button(dlg, "", 150)
    dlg.b2:SetPoint("BOTTOM", 0, 12)
    dlg.b3 = button(dlg, "Zavriet", 110)
    dlg.b3:SetPoint("BOTTOMRIGHT", -20, 12)
    dlg.b3:SetScript("OnClick", function() dlg:Hide() end)
  end
  if mode == "export" then
    dlg.title:SetText("Kod postupu - Ctrl+C a posli kamosovi")
    dlg.eb:SetText(makeCode())
    dlg.eb:HighlightText()
    dlg.msg:SetText("Rovnaky kod sa da vlozit aj na webovu stranku.")
    dlg.b1:Hide() dlg.b2:Hide()
  else
    dlg.title:SetText("Vloz kod od kamosa (Ctrl+V)")
    dlg.eb:SetText("")
    dlg.msg:SetText("Nacitat jeho = zmeni len stlpec druhej postavy.")
    dlg.b1:SetText("Nacitat jeho") dlg.b1:Show()
    dlg.b2:SetText("Prepisat vsetko") dlg.b2:Show()
    local function imp(all)
      local ok, err = applyCode(dlg.eb:GetText(), all)
      if ok then
        dlg.msg:SetText("Nacitane.")
        ns.refresh()
        if all then sendState() end
      else
        dlg.msg:SetText("|cffff5555" .. (err or "Chyba") .. "|r")
      end
    end
    dlg.b1:SetScript("OnClick", function() imp(false) end)
    dlg.b2:SetScript("OnClick", function() imp(true) end)
  end
  dlg:Show()
  dlg.eb:SetFocus()
end
ns.codeDialog = codeDialog

-- ---------------------------------------------------------------- tracker "co je na rade"
local TRACK_N = 6

local function zoneKeys()
  local keys = {}
  for _, fn in ipairs({ GetRealZoneText, GetZoneText, GetSubZoneText }) do
    local z = fn and fn()
    if z and z ~= "" then
      z = z:lower():gsub("^the ", "")
      keys[#keys + 1] = z
    end
  end
  return keys
end

local function nextItems()
  local keys, lvl = zoneKeys(), myLevel()
  local here, later = {}, {}
  for _, r in ipairs(ROWS) do
    local ml = minLevel(r)
    if isMine(r) and not isOn(r.id, role) and not (ml and ml > lvl) then
      local hay = (r.n .. " " .. (r.w or "") .. " " .. (r.src or "") .. " " .. r.gh .. " " .. D.sections[ROWSEC[r]].h .. " " .. (D.sections[ROWSEC[r]].lead or "")):lower()
      local inZone = false
      for _, k in ipairs(keys) do
        if hay:find(k, 1, true) then inZone = true break end
      end
      if inZone then here[#here + 1] = r
      elseif r.k == "q" then later[#later + 1] = r end
    end
  end
  local out = {}
  for _, r in ipairs(here) do if #out < TRACK_N then out[#out + 1] = { r, true } end end
  for _, r in ipairs(later) do if #out < TRACK_N then out[#out + 1] = { r, false } end end
  return out
end

local function buildTracker()
  tracker = CreateFrame("Frame", "DuoPlanTracker", UIParent, BT)
  tracker:SetSize(270, 40)
  local pos = DuoPlanDB.trackerPos
  if pos then tracker:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  else tracker:SetPoint("RIGHT", -60, 120) end
  backdrop(tracker)
  if tracker.SetBackdropColor then tracker:SetBackdropColor(0, 0, 0, 0.55) end
  tracker:SetMovable(true)
  tracker:EnableMouse(true)
  tracker:SetClampedToScreen(true)
  tracker:RegisterForDrag("LeftButton")
  tracker:SetScript("OnDragStart", tracker.StartMoving)
  tracker:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    DuoPlanDB.trackerPos = { p, rp, x, y }
  end)
  tracker.title = tracker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  tracker.title:SetPoint("TOPLEFT", 10, -8)
  tracker.title:SetText("Duo plan - na rade")
  tracker.lines = {}
  for i = 1, TRACK_N do
    local b = CreateFrame("Button", nil, tracker)
    b:SetSize(250, 16)
    b:SetPoint("TOPLEFT", 10, -10 - i * 17)
    b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.t:SetAllPoints()
    b.t:SetJustifyH("LEFT")
    if b.t.SetWordWrap then b.t:SetWordWrap(false) end
    b:SetScript("OnClick", function()
      if not b.data then return end
      if IsShiftKeyDown and IsShiftKeyDown() then toChat(b.data.n) return end
      curSec = ROWSEC[b.data]
      if not f then ns.build() end
      f:Show()
      scroll:SetVerticalScroll(0)
      ns.refresh()
    end)
    b:SetScript("OnEnter", function(self) if self.data then showTip(self) end end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tracker.lines[i] = b
  end
  tracker:Hide()
end

refreshTracker = function()
  if not tracker or not tracker:IsShown() then return end
  local items = nextItems()
  for i, b in ipairs(tracker.lines) do
    local it = items[i]
    if it then
      local r = it[1]
      local mark = it[2] and "|cff40ff40>|r " or "|cff999999-|r "
      local lv = (r.k == "q" and r.lv and r.lv ~= "-") and (" |cff999999" .. r.lv .. "|r") or ""
      local tag = r.k == "g" and (((r.o == "s") and C_S or C_D) .. "[" .. r.sl .. "]|r ") or ""
      b.t:SetText(mark .. tag .. r.n .. lv)
      b.data = r
      b:Show()
    else
      b.data = nil
      b:Hide()
    end
  end
  if #items == 0 then
    tracker.lines[1].t:SetText("Nic otvorene pre tvoj level.")
    tracker.lines[1]:Show()
  end
  tracker:SetHeight(30 + math.max(1, #items) * 17)
end

local function toggleTracker()
  if not tracker then buildTracker() end
  if tracker:IsShown() then tracker:Hide() DuoPlanDB.trackerShown = false
  else tracker:Show() DuoPlanDB.trackerShown = true refreshTracker() end
end

-- ---------------------------------------------------------------- main frame
local function build()
  f = CreateFrame("Frame", "DuoPlanFrame", UIParent, BT)
  f:SetSize(WIDTH + 40, DuoPlanDB.h or 540)
  local pos = DuoPlanDB.pos
  if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
  f:SetScale(DuoPlanDB.scale or 1)
  backdrop(f)
  f:SetFrameStrata("HIGH")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetResizable(true)
  if f.SetResizeBounds then f:SetResizeBounds(WIDTH + 40, 320, WIDTH + 40, 1100)
  elseif f.SetMinResize then f:SetMinResize(WIDTH + 40, 320) f:SetMaxResize(WIDTH + 40, 1100) end
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    DuoPlanDB.pos = { p, rp, x, y }
  end)
  tinsert(UISpecialFrames, "DuoPlanFrame")

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 14, -12)
  title:SetText("Duo plan 48-60")
  header = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  header:SetPoint("LEFT", title, "RIGHT", 12, 0)

  local ok, close = pcall(CreateFrame, "Button", nil, f, "UIPanelCloseButton")
  if ok and close then
    close:SetPoint("TOPRIGHT", -4, -4)
  else
    close = button(f, "X", 24, 22)
    close:SetPoint("TOPRIGHT", -8, -8)
    close:SetScript("OnClick", function() f:Hide() end)
  end

  -- progres oboch ako party bary
  f.bars = { s = makeBar(f, 0.31, 0.78, 0.75), d = makeBar(f, 0.49, 0.77, 0.49) }
  f.bars.s:SetSize(290, 14)
  f.bars.d:SetSize(290, 14)
  f.bars.s:SetPoint("TOPLEFT", 14, -38)
  f.bars.d:SetPoint("LEFT", f.bars.s, "RIGHT", 8, 0)

  f.tabs = {}
  local x = 12
  for i, s in ipairs(D.sections) do
    local b = button(f, s.tab, 98, 22)
    b:SetPoint("TOPLEFT", x, -58)
    local fs = b:GetFontString()
    if fs and GameFontNormalSmall then fs:SetFontObject(GameFontNormalSmall) end
    local sel = b:CreateTexture(nil, "OVERLAY")
    sel:SetColorTexture(1, 0.82, 0, 0.9)
    sel:SetHeight(2)
    sel:SetPoint("BOTTOMLEFT", 4, 2)
    sel:SetPoint("BOTTOMRIGHT", -4, 2)
    b.sel = sel
    b:SetScript("OnClick", function() curSec = i scroll:SetVerticalScroll(0) ns.refresh() end)
    f.tabs[i] = b
    x = x + 100
  end

  f.mineBtn = button(f, "", 110)
  f.mineBtn:SetPoint("TOPLEFT", 12, -84)
  f.mineBtn:SetScript("OnClick", function() DuoPlanDB.onlyMine = not DuoPlanDB.onlyMine ns.refresh() end)
  f.doneBtn = button(f, "", 110)
  f.doneBtn:SetPoint("LEFT", f.mineBtn, "RIGHT", 4, 0)
  f.doneBtn:SetScript("OnClick", function() DuoPlanDB.hideDone = not DuoPlanDB.hideDone ns.refresh() end)
  local nextB = button(f, "Na rade", 80)
  nextB:SetPoint("LEFT", f.doneBtn, "RIGHT", 4, 0)
  nextB:SetScript("OnClick", toggleTracker)
  local codeB = button(f, "Kod", 60)
  codeB:SetPoint("LEFT", nextB, "RIGHT", 4, 0)
  codeB:SetScript("OnClick", function() codeDialog("export") end)
  local impB = button(f, "Import", 70)
  impB:SetPoint("LEFT", codeB, "RIGHT", 4, 0)
  impB:SetScript("OnClick", function() codeDialog("import") end)
  local syncB = button(f, "Sync", 60)
  syncB:SetPoint("LEFT", impB, "RIGHT", 4, 0)
  syncB:SetScript("OnClick", function()
    if not channel() then say("nie si v party - posli kamosovi kod (tlacidlo Kod).") return end
    sendRaw("R") sendState() say("postup poslany do party.")
  end)

  -- zoznam s posuvnikom (predtym sa dalo posuvat len kolieskom)
  local okS, sf = pcall(CreateFrame, "ScrollFrame", "DuoPlanScroll", f, "UIPanelScrollFrameTemplate")
  scroll = (okS and sf) or CreateFrame("ScrollFrame", "DuoPlanScroll", f)
  scroll:SetPoint("TOPLEFT", 8, -112)
  scroll:SetPoint("BOTTOMRIGHT", -30, 14)
  child = CreateFrame("Frame", nil, scroll)
  child:SetSize(WIDTH, 10)
  scroll:SetScrollChild(child)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    local maxV = math.max(0, child:GetHeight() - self:GetHeight())
    local v = math.min(maxV, math.max(0, self:GetVerticalScroll() - delta * ROW_H * 2))
    self:SetVerticalScroll(v)
  end)

  -- tahadlo na zmenu vysky
  local grip = CreateFrame("Button", nil, f)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -4, 4)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    f:StopMovingOrSizing()
    DuoPlanDB.h = math.floor(f:GetHeight() + 0.5)
    local p, _, rp, x2, y2 = f:GetPoint()
    DuoPlanDB.pos = { p, rp, x2, y2 }
    ns.refresh()
  end)

  f:SetScript("OnShow", function() ns.refresh() end)
  f:Hide()
end
ns.build = build

local function toggleUI()
  if not f then build() end
  if f:IsShown() then f:Hide() else f:Show() end
end

-- ---------------------------------------------------------------- minimap tlacidlo
local function placeMM()
  local a = math.rad(DuoPlanDB.mm or 200)
  mmb:ClearAllPoints()
  mmb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
end

local function buildMinimap()
  if not Minimap then return end
  mmb = CreateFrame("Button", "DuoPlanMinimapButton", Minimap)
  mmb:SetSize(31, 31)
  mmb:SetFrameStrata("MEDIUM")
  mmb:SetFrameLevel(8)
  mmb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  mmb:RegisterForDrag("LeftButton")
  local icon = mmb:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", 0, 1)
  local border = mmb:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  mmb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  mmb:SetScript("OnClick", function(_, btn)
    if btn == "RightButton" then toggleTracker() else toggleUI() end
  end)
  mmb:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local sc = Minimap:GetEffectiveScale()
      DuoPlanDB.mm = math.deg(math.atan2(cy / sc - my, cx / sc - mx))
      placeMM()
    end)
  end)
  mmb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  mmb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Duo plan")
    GameTooltip:AddLine("Klik: zoznam   Pravy klik: co je na rade", 1, 1, 1)
    GameTooltip:Show()
  end)
  mmb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  placeMM()
  mmb:SetShown(not DuoPlanDB.mmHide)
end

-- ---------------------------------------------------------------- slash + events
SLASH_DUOPLAN1 = "/duo"
SLASH_DUOPLAN2 = "/duoplan"
SlashCmdList.DUOPLAN = function(msg)
  msg = (msg or ""):lower()
  local cmd, arg = msg:match("^(%S*)%s*(.-)$")
  if not f then build() end
  if cmd == "kod" or cmd == "code" then codeDialog("export")
  elseif cmd == "import" then codeDialog("import")
  elseif cmd == "sync" then
    if not channel() then say("nie si v party - posli kamosovi kod (/duo kod).") return end
    sendRaw("R") sendState() say("postup poslany do party.")
  elseif cmd == "dalej" or cmd == "next" or cmd == "tracker" then toggleTracker()
  elseif cmd == "rola" or cmd == "role" then
    if arg == "s" or arg == "d" then
      DuoPlanChar.role = arg
      role = arg
      say("rola nastavena na " .. (arg == "s" and "shaman" or "druid"))
      ns.refresh()
    else
      say("/duo rola s  alebo  /duo rola d")
    end
  elseif cmd == "mierka" or cmd == "scale" then
    local v = tonumber(arg)
    if v and v >= 0.5 and v <= 1.5 then
      DuoPlanDB.scale = v
      f:SetScale(v)
      say("mierka " .. v)
    else
      say("/duo mierka 0.8  (0.5 - 1.5)")
    end
  elseif cmd == "minimap" then
    DuoPlanDB.mmHide = not DuoPlanDB.mmHide
    if mmb then mmb:SetShown(not DuoPlanDB.mmHide) end
  elseif cmd == "help" or cmd == "pomoc" then
    say("/duo  |  /duo dalej  |  /duo kod  |  /duo import  |  /duo sync  |  /duo rola s/d  |  /duo mierka 0.9  |  /duo minimap")
  else toggleUI() end
end

local lastQuestTitle
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:RegisterEvent("QUEST_COMPLETE")
ev:RegisterEvent("QUEST_TURNED_IN")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
  if event == "ADDON_LOADED" and a1 == ADDON then
    DuoPlanDB = DuoPlanDB or {}
    DuoPlanDB.partner = DuoPlanDB.partner or {}
    DuoPlanDB.names = DuoPlanDB.names or { s = "Deveol", d = "Dreamer" }
    if DuoPlanDB.onlyMine == nil then DuoPlanDB.onlyMine = true end
    DuoPlanChar = DuoPlanChar or {}
    DuoPlanChar.done = DuoPlanChar.done or {}
    DuoPlanChar.turned = DuoPlanChar.turned or {}
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
      pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
    end
  elseif event == "PLAYER_LOGIN" then
    local _, cls = UnitClass("player")
    role = DuoPlanChar.role or ((cls == "DRUID") and "d" or "s")
    if cls == "DRUID" then DuoPlanDB.names.d = UnitName("player") or DuoPlanDB.names.d
    elseif cls == "SHAMAN" then DuoPlanDB.names.s = UnitName("player") or DuoPlanDB.names.s end
    buildMinimap()
    if DuoPlanDB.trackerShown then toggleTracker() end
    say("nacitany - /duo zoznam, /duo dalej co je na rade, /duo help.")
    if channel() then sendRaw("R") sendState() end
    local function scan() afterAuto(checkGear()) end
    if C_Timer and C_Timer.After then C_Timer.After(3, scan) else scan() end
  elseif not role then
    return
  elseif event == "GROUP_ROSTER_UPDATE" then
    if channel() then sendState() end
  elseif event == "CHAT_MSG_ADDON" then
    onAddonMsg(a1, a2, a3, a4)
  elseif event == "QUEST_COMPLETE" then
    lastQuestTitle = GetTitleText and GetTitleText()
  elseif event == "QUEST_TURNED_IN" then
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(a1)
    title = title or lastQuestTitle
    lastQuestTitle = nil
    if title and title ~= "" then
      DuoPlanChar.turned[norm(title)] = true
      afterAuto(checkQuests())
    end
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    afterAuto(checkGear())
  elseif event == "PLAYER_LEVEL_UP" or event == "ZONE_CHANGED_NEW_AREA" then
    if C_Timer and C_Timer.After then C_Timer.After(0.5, ns.refresh) else ns.refresh() end
  end
end)
