-- 测试卡包 B：【斩草除根】新设
-- 新设文案：出牌阶段，对一名角色使用，你弃置一张黑色牌，废除目标角色的一个装备栏。
-- 与测试卡包 A（zhancao_test_a，原设）对照，差异点：
--   1. 无距离限制；
--   2. 使用代价：须弃置一张黑色手牌（没有黑色手牌不能使用；被无懈可击响应时代价照付）。
-- 平时在选包界面"lua 卡牌"区手动勾选启用，不占用正式牌堆。

local zhancao_test_b = sgs.Package("zhancao_test_b", sgs.Package_CardPack)

----------------------------------------------------------------------
-- 本地工具（与 sitianzicheng.lua 同源）
----------------------------------------------------------------------

local function to_data(v)
    if type(v) == "boolean" then
        return sgs.QVariant(v)
    end
    local data = sgs.QVariant()
    if type(v) == "table" then
        data:setStringList(v)
    else
        data:setValue(v or "")
    end
    return data
end

local function has_any_equip_area(player)
    for i = 0, 4 do
        if player:hasEquipArea(i) then return true end
    end
    return false
end

local function has_black_handcard(player)
    for _, card in sgs.qlist(player:getHandcards()) do
        if card:isBlack() then return true end
    end
    return false
end

local equip_keys = {
    "stzc_equip_area_0",
    "stzc_equip_area_1",
    "stzc_equip_area_2",
    "stzc_equip_area_3",
    "stzc_equip_area_4",
}

local function key_to_area(key)
    for idx, k in ipairs(equip_keys) do
        if k == key then return idx - 1 end
    end
    return -1
end

----------------------------------------------------------------------
-- 【斩草除根】新设
----------------------------------------------------------------------

local zhancao_b = sgs.CreateTrickCard({
    name = "zhancao_b",
    class_name = "ZhancaoB",
    subclass = sgs.LuaTrickCard_TypeSingleTargetTrick,
    target_fixed = false,
    can_recast = false,
    is_cancelable = true,
    available = function(self, player)
        -- 使用代价：手中须有黑色手牌可弃
        if not has_black_handcard(player) then return false end
        for _, to in sgs.list(player:getAliveSiblings()) do
            if to ~= player and has_any_equip_area(to)
                and not player:isProhibited(to, self) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    filter = function(self, targets, to_select, source)
        return #targets < 1 and to_select ~= source
            and has_any_equip_area(to_select)
            and not source:isProhibited(to_select, self)
    end,
    on_use = function(self, room, source, targets)
        -- 使用代价：弃置一张黑色手牌（无懈可击响应后代价照付）
        local cost = room:askForDiscard(source, self:objectName(), 1, 1, false, false,
            "zhancao_b_cost", ".|black")
        if not cost then return end

        -- 复刻默认单目标锦囊结算（Card::use）：无懈跳过，其余逐目标 cardEffect
        local use = room:getTag("UseHistory" .. self:toString()):toCardUse()
        for _, to in ipairs(targets) do
            local effect = sgs.CardEffectStruct()
            effect.from = source
            effect.card = self
            effect.to = to
            effect.multiple = #targets > 1
            effect.no_offset = table.contains(use.no_offset_list, "_ALL_TARGETS")
                or table.contains(use.no_offset_list, to:objectName())
            effect.no_respond = table.contains(use.no_respond_list, "_ALL_TARGETS")
                or table.contains(use.no_respond_list, to:objectName())
            effect.nullified = table.contains(use.nullified_list, "_ALL_TARGETS")
                or table.contains(use.nullified_list, to:objectName())
            if effect.nullified then
                room:setEmotion(to, "skill_nullify")
            else
                room:cardEffect(effect)
            end
        end
    end,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        local from = effect.from
        local to = effect.to
        local active = {}
        for i = 0, 4 do
            if to:hasEquipArea(i) then table.insert(active, i) end
        end
        if #active == 0 then return end
        local area = active[1]
        if #active > 1 then
            local choices = {}
            for _, i in ipairs(active) do
                table.insert(choices, equip_keys[i + 1])
            end
            local choice = room:askForChoice(from, self:objectName(), table.concat(choices, "+"), to_data(to))
            area = key_to_area(choice)
            if area < 0 then area = active[1] end
        end
        if to:isAlive() then
            to:throwEquipArea(area)
        end
    end,
})

local function add_card(proto, suit, number)
    local c = proto:clone(suit, number)
    if not c then return nil end
    c:setParent(zhancao_test_b)
    return c
end

add_card(zhancao_b, sgs.Card_Club, 3)
add_card(zhancao_b, sgs.Card_Club, 4)
add_card(zhancao_b, sgs.Card_Club, 12)

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["zhancao_test_b"] = "测试卡包B·斩草除根（新设）",

    ["zhancao_b"] = "斩草除根·试",
    [":zhancao_b"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对一名角色使用<br/><b>效果</b>：你弃置一张黑色手牌，废除目标角色的一个装备栏。",
    ["zhancao_b_cost"] = "斩草除根·试：请弃置一张黑色手牌",

    -- 装备栏选择文案（与注略篇共用键名，此处自带一份保证独立启用时可用）
    ["stzc_equip_area_0"] = "武器栏",
    ["stzc_equip_area_1"] = "防具栏",
    ["stzc_equip_area_2"] = "+1坐骑栏",
    ["stzc_equip_area_3"] = "-1坐骑栏",
    ["stzc_equip_area_4"] = "宝物栏",
})

-- 保持 Lua 侧创建的牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
zhancao_test_b_keepalive = { zhancao_b }

return {zhancao_test_b}
