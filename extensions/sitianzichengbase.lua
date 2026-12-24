-- 司天紫成·注略篇 基础牌堆（标准+军争精简版，108 张）
-- 依据：司天紫成mod_docs/牌堆整理.xlsx —— 保留全部未标黄牌，
-- 并按需求去掉木牛流马与银月枪（这两张仅保留在注略篇包 sitianzicheng 中）。
-- 启用本包时，引擎不再把原版 standard_cards / standard_ex_cards /
-- maneuvering / limitation_broken 四个卡牌包的牌加入牌堆（见 engine.cpp）。

local stzc_base = sgs.Package("sitianzicheng_base", sgs.Package_CardPack)

local function add(name, suit, number)
    local c = sgs.Sanguosha:cloneCard(name, suit, number)
    if not c then
        error("sitianzicheng_base: cloneCard failed: " .. tostring(name))
    end
    c:setParent(stzc_base)
    return c
end

local H = sgs.Card_Heart
local D = sgs.Card_Diamond
local C = sgs.Card_Club
local S = sgs.Card_Spade

----------------------------------------------------------------------
-- 标准版·第一刀（30 张）
----------------------------------------------------------------------
add("archery_attack", H, 1)
add("duel", C, 1)
add("duel", S, 1)
add("jink", H, 2)
add("jink", D, 2)
add("slash", C, 2)
add("double_sword", S, 2)
add("snatch", D, 3)
add("slash", C, 3)
add("snatch", D, 4)
add("slash", C, 4)
add("chitu", H, 5)
add("axe", D, 5)
add("slash", C, 5)
add("jueying", S, 5)
add("indulgence", H, 6)
add("slash", D, 6)
add("qinggang_sword", S, 6)
add("ex_nihilo", H, 7)
add("slash", C, 7)
add("ex_nihilo", H, 8)
add("ex_nihilo", H, 9)
add("ex_nihilo", H, 11)
add("jink", D, 11)
add("snatch", S, 11)
add("peach", H, 12)
add("halberd", D, 12)
add("nullification", C, 12)
add("nullification", C, 13)
add("savage_assault", S, 13)

----------------------------------------------------------------------
-- 标准版·第二刀（31 张）
----------------------------------------------------------------------
add("crossbow", D, 1)
add("lightning", S, 1)
add("jink", H, 2)
add("eight_diagram", S, 2)
add("peach", H, 3)
add("dismantlement", S, 3)
add("peach", H, 4)
add("dismantlement", S, 4)
add("kylin_bow", H, 5)
add("indulgence", C, 6)
add("dismantlement", H, 12)
add("jink", D, 7)
add("savage_assault", S, 7)
add("jink", D, 8)
add("slash", C, 8)
add("slash", S, 8)
add("peach", H, 9)
add("jink", D, 9)
add("slash", C, 9)
add("slash", S, 9)
add("slash", H, 10)
add("jink", D, 10)
add("slash", C, 10)
add("slash", S, 10)
add("slash", H, 11)
add("slash", C, 11)
add("peach", D, 12)
add("spear", S, 12)
add("zhuahuangfeidian", H, 13)
add("slash", D, 13)
add("dayuan", S, 13)

----------------------------------------------------------------------
-- 军争篇（45 张）
----------------------------------------------------------------------
add("nullification", H, 1)
add("fan", D, 1)
add("silver_lion", C, 1)
add("peach", D, 2)
add("vine", C, 2)
add("fire_attack", H, 3)
add("peach", D, 3)
add("analeptic", C, 3)
add("analeptic", S, 3)
add("fire_slash", H, 4)
add("fire_slash", D, 4)
add("supply_shortage", C, 4)
add("thunder_slash", S, 4)
add("fire_slash", D, 5)
add("thunder_slash", C, 5)
add("thunder_slash", S, 5)
add("peach", H, 6)
add("jink", D, 6)
add("thunder_slash", C, 6)
add("thunder_slash", S, 6)
add("fire_slash", H, 7)
add("jink", D, 7)
add("thunder_slash", C, 7)
add("thunder_slash", S, 7)
add("jink", H, 8)
add("jink", D, 8)
add("thunder_slash", C, 8)
add("thunder_slash", S, 8)
add("analeptic", D, 9)
add("analeptic", C, 9)
add("analeptic", S, 9)
add("fire_slash", H, 10)
add("jink", D, 10)
add("iron_chain", C, 10)
add("supply_shortage", S, 10)
add("jink", D, 11)
add("iron_chain", C, 11)
add("iron_chain", S, 11)
add("jink", H, 12)
add("fire_attack", D, 12)
add("iron_chain", C, 12)
add("iron_chain", S, 12)
add("nullification", H, 13)
add("hualiu", D, 13)
add("iron_chain", C, 13)

----------------------------------------------------------------------
-- 补充牌（2 张：去掉木牛流马与银月枪）
----------------------------------------------------------------------
add("renwang_shield", C, 2)
add("ice_sword", S, 2)

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------
sgs.LoadTranslationTable({
    ["sitianzicheng_base"] = "注略篇·基础牌堆（标准+军争精简 108 张）",
})

stzc_base_keepalive = { stzc_base }

return { stzc_base }
