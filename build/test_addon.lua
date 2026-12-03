local dir = arg[1]
dofile(arg[2]) -- mock
local ns = {}
assert(loadfile(dir .. "/Data.lua"))("DuoPlan", ns)
assert(loadfile(dir .. "/DuoPlan.lua"))("DuoPlan", ns)
local function ok(c, m) if not c then error("FAIL: " .. m, 2) end io.write("ok  ", m, "\n") end
FireEvent("ADDON_LOADED", "DuoPlan")
FireEvent("PLAYER_LOGIN")
ok(DuoPlanMinimapButton ~= nil, "minimap tlacidlo vytvorene")
SlashCmdList.DUOPLAN("")
ok(DuoPlanFrame:IsShown(), "/duo otvori okno")
ok(DuoPlanScroll.ScrollBar ~= nil, "zoznam ma posuvnik")
-- vsetky zalozky sa vyrenderuju
local f = DuoPlanFrame
for i = 1, #ns.D.sections do
  f.tabs[i]:Click()
  ok(f.tabs[i]:GetText():find("%d+/%d+"), "zalozka " .. i .. " s pocitadlom: " .. f.tabs[i]:GetText())
end
f.tabs[1]:Click()
-- najdi riadok m1 v okne
local function findRow(id)
  for _, fr in ipairs(ALLFRAMES) do if fr.data and fr.data.id == id and fr.box and fr._shown then return fr end end
end
local r = findRow("m1")
ok(r ~= nil, "riadok m1 je v okne")
r:Click() ok(not DuoPlanChar.done.m1, "klik na riadok NEodskrtne")
MOCK.shift = true r:Click() MOCK.shift = false
ok(CHAT[1] == "Shadowshard Fragments", "Shift+klik vlozi nazov do chatu")
r.box:Click() ok(DuoPlanChar.done.m1, "klik na stvorcek odskrtne")
-- quest s dvoma castami: odskrtne sa az po oboch
MOCK.title = "Hunt the Savages" FireEvent("QUEST_COMPLETE") FireEvent("QUEST_TURNED_IN", 123)
ok(not DuoPlanChar.done.h6, "po 1. casti h6 este nie")
MOCK.title = "Stalking the Stalkers" FireEvent("QUEST_COMPLETE") FireEvent("QUEST_TURNED_IN", 124)
ok(DuoPlanChar.done.h6, "po oboch castiach h6 odskrtnute samo")
MOCK.title = "The Scepter of Celebras" FireEvent("QUEST_COMPLETE") FireEvent("QUEST_TURNED_IN", 125)
ok(DuoPlanChar.done.m5, "retaz m5 odskrtnuta po poslednom queste")
-- gear pri nasadeni (len vlastna rola)
MOCK.equip[11] = "Blackstone Ring" FireEvent("PLAYER_EQUIPMENT_CHANGED")
ok(DuoPlanChar.done.ls1, "Blackstone Ring nasadeny -> ls1 (shaman) odskrtnuty")
local dRing for _, s in ipairs(ns.D.sections) do for _, g in ipairs(s.groups) do for _, x in ipairs(g.rows) do if x.o == "d" and x.n == "Blackstone Ring" then dRing = x.id end end end end
ok(not dRing or not DuoPlanChar.done[dRing], "druidov riadok sa nedotkne")
-- kod postupu a import
local code = ns.makeCode()
ok(code:match("^DUO2%."), "kod: " .. code)
io.write("\n","CODE " .. code)
local okI, err = ns.applyCode("DUO2.zzz." .. code:match("[^.]+$"), false)
ok(not okI and err:find("inej verzie"), "kod z inej verzie odmietnuty")
-- sync od kamosa
local bits = {} for i = 1, 127 do bits[i] = 0 end bits[1] = 1
FireEvent("CHAT_MSG_ADDON", "DuoPlan1", "S:d:" .. ns.VER .. ":" .. ns.encode(bits), "PARTY", "Dreamer-Realm")
ok(DuoPlanDB.partner.m1, "postup kamosa prijaty cez party")
FireEvent("CHAT_MSG_ADDON", "DuoPlan1", "S:d:abc:AAAA", "PARTY", "Dreamer")
local warned = false for _, p in ipairs(PRINTS) do if p:find("inu verziu") then warned = true end end
ok(warned, "ina verzia kamosa -> upozornenie")
-- filtre a tracker
f.doneBtn:Click() ok(DuoPlanDB.hideDone, "skryt hotove")
f.mineBtn:Click() ok(not DuoPlanDB.onlyMine, "len moje vypnute")
SlashCmdList.DUOPLAN("dalej")
ok(DuoPlanTracker:IsShown(), "tracker sa ukaze")
local lines = {} for _, b in ipairs(DuoPlanTracker.lines) do if b._shown then lines[#lines + 1] = b.t:GetText() end end
io.write("\n","TRACKER (Desolace, lvl 49):") for _, l in ipairs(lines) do io.write("   ", l, "\n") end
ok(#lines > 0, "tracker ma polozky")
MOCK.level = 40 FireEvent("PLAYER_LEVEL_UP") 
SlashCmdList.DUOPLAN("mierka 0.9") ok(DuoPlanDB.scale == 0.9, "mierka")
SlashCmdList.DUOPLAN("help") SlashCmdList.DUOPLAN("sync") SlashCmdList.DUOPLAN("kod") SlashCmdList.DUOPLAN("import")
MOCK.group = true SlashCmdList.DUOPLAN("sync") ok(#SENT > 0, "sync posiela do party: " .. SENT[#SENT])
-- vsetky zalozky aj s filtrami
for i = 1, #ns.D.sections do f.tabs[i]:Click() end
-- druid postava
io.write("\n","PRINTS:") for _, p in ipairs(PRINTS) do io.write("   ", p, "\n") end
