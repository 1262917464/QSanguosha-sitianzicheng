-- 测试卡包 A：【斩草除根】原设
-- 原设文案（原注略篇实现，已从 sitianzicheng.lua 移出）：
--   出牌阶段，对距离1的一名其他角色使用；效果：你废除目标角色的一个装备栏。
-- 与测试卡包 B（zhancao_test_b，新设）对照测试。
-- 平时在选包界面"lua 卡牌"区手动勾选启用，不占用正式牌堆。

local zhancao_test_a = sgs.Package("zhancao_test_a", sgs.Package_CardPack)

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
-- 【斩草除根】原设
----------------------------------------------------------------------

local zhancao_a = sgs.CreateTrickCard({
    name = "zhancao_a",
    class_name = "ZhancaoA",
    subclass = sgs.LuaTrickCard_TypeSingleTargetTrick,
    target_fixed = false,
    can_recast = false,
    is_cancelable = true,
    available = function(self, player)
        for _, to in sgs.list(player:getAliveSiblings()) do
            if to ~= player and player:distanceTo(to) == 1
                and has_any_equip_area(to)
                and not player:isProhibited(to, self) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    filter = function(self, targets, to_select, source)
        return #targets < 1 and to_select ~= source
            and source:distanceTo(to_select) == 1
            and has_any_equip_area(to_select)
            and not source:isProhibited(to_select, self)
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
    c:setParent(zhancao_test_a)
    return c
end

add_card(zhancao_a, sgs.Card_Club, 3)
add_card(zhancao_a, sgs.Card_Club, 4)
add_card(zhancao_a, sgs.Card_Club, 12)

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["zhancao_test_a"] = "测试卡包A·斩草除根（原设）",

    ["zhancao_a"] = "斩草除根",
    [":zhancao_a"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对距离1的一名其他角色使用<br/><b>效果</b>：你废除目标角色的一个装备栏。",

    -- 装备栏选择文案（与注略篇共用键名，此处自带一份保证独立启用时可用）
    ["stzc_equip_area_0"] = "武器栏",
    ["stzc_equip_area_1"] = "防具栏",
    ["stzc_equip_area_2"] = "+1坐骑栏",
    ["stzc_equip_area_3"] = "-1坐骑栏",
    ["stzc_equip_area_4"] = "宝物栏",
})

-- 保持 Lua 侧创建的牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
zhancao_test_a_keepalive = { zhancao_a }

return {zhancao_test_a}
