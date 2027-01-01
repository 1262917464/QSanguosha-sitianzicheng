-- 司天紫成·注略篇 牌堆扩展
-- 依据：司天紫成mod_docs/牌堆文档.docx 与 牌堆整理.xlsx（注略篇）

local sitianzicheng = sgs.Package("sitianzicheng", sgs.Package_CardPack)

----------------------------------------------------------------------
-- 本地工具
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

local function make_dummy()
    local dc = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, 0)
    if dc then
        dc:deleteLater()
    end
    return dc
end

local function add_skill(skill)
    if not sgs.Sanguosha:getSkill(skill:objectName()) then
        local skills = sgs.SkillList()
        skills:append(skill)
        sgs.Sanguosha:addSkills(skills)
    end
end

local function add_card(proto, suit, number, is_gift)
    local c = proto:clone(suit, number)
    if not c then return nil end
    if is_gift then
        c:setGift(true)
        c:addCharTag("present_card")
    end
    c:setParent(sitianzicheng)
    return c
end

local function add_engine_clone(engine_name, suit, number, object_name)
    local c = sgs.Sanguosha:cloneCard(engine_name, suit, number)
    if not c then return nil end
    if object_name then
        c:setObjectName(object_name)
    end
    c:setParent(sitianzicheng)
    return c
end

local function has_any_equip_area(player)
    for i = 0, 4 do
        if player:hasEquipArea(i) then return true end
    end
    return false
end

local function reset_general(room, player)
    if player:isChained() then
        room:setPlayerChained(player, false)
    end
    if not player:faceUp() then
        player:turnOver()
    end
end

-- 注略篇·护盾：与引擎原“护甲”(@HuJia，手杀版自动按点吸收)不同，
-- 护盾在受到伤害时询问是否弃一枚防止整段伤害，体力流失不能防止。
local function gain_hudun(room, player, n)
    if n <= 0 or not player or player:isDead() then return end
    room:addPlayerMark(player, "@Hudun", n)
    local log = sgs.LogMessage()
    log.type = "#GetHudun"
    log.from = player
    log.arg = tostring(n)
    room:sendLog(log)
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
-- 赠予（新概念）
----------------------------------------------------------------------

local zhengyu_card = sgs.CreateSkillCard({
    name = "stzc_zhengyuCard",
    will_throw = false,
    handling_method = sgs.Card_MethodNone,
    filter = function(self, targets, to_select, source)
        if #targets > 0 or to_select == source then return false end
        for _, id in sgs.qlist(self:getSubcards()) do
            local c = sgs.Sanguosha:getCard(id)
            if c and c:isKindOf("EquipCard") then
                local loc = c:getRealCard():toEquipCard():location()
                if not to_select:hasEquipArea(loc) then return false end
            end
        end
        return true
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        local id = self:getSubcards():first()
        local c = sgs.Sanguosha:getCard(id)
        if not c then return end
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECYCLE,
            source:objectName(), to:objectName(), "stzc_zhengyu", "")
        local moves = sgs.CardsMoveList()
        if c:isKindOf("EquipCard") then
            local loc = c:getRealCard():toEquipCard():location()
            local old = to:getEquip(loc)
            if old then
                moves:append(sgs.CardsMoveStruct(old:getId(), nil, sgs.Player_DiscardPile, reason))
            end
            moves:append(sgs.CardsMoveStruct(id, to, sgs.Player_PlaceEquip, reason))
        else
            moves:append(sgs.CardsMoveStruct(id, to, sgs.Player_PlaceHand, reason))
        end
        room:moveCardsAtomic(moves, true)
        if c:objectName() == "stzc_li" and source:isAlive() then
            if room:askForChoice(source, "stzc_li_gift", "stzc_li_gift_draw+cancel") == "stzc_li_gift_draw" then
                source:drawCards(1, "stzc_li_gift")
            end
        end
    end,
})

local zhengyu_skill = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zhengyu",
    filter_pattern = ".|.|.|hand",
    -- 技能常驻：按钮始终存在，仅当手牌中有带“赠”标识的牌时才可点击
    enabled_at_play = function(self, player)
        for _, c in sgs.qlist(player:getHandcards()) do
            if c:isGift() then return true end
        end
        return false
    end,
    view_filter = function(self, to_select)
        return to_select:isGift() and not to_select:isEquipped()
    end,
    view_as = function(self, card)
        if not card:isGift() then return nil end
        local sc = zhengyu_card:clone()
        sc:addSubcard(card)
        return sc
    end,
})

-- 开局给所有角色授予常驻的“赠予”技能；被断肠等效果移除技能后立即补回
local zhengyu_trigger = sgs.CreateTriggerSkill({
    name = "stzc_zhengyu_trigger",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.GameStart, sgs.EventLoseSkill},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.GameStart then
            if not player:hasSkill("stzc_zhengyu", true) then
                room:acquireSkill(player, "stzc_zhengyu", true, true, false)
            end
        elseif event == sgs.EventLoseSkill then
            if data:toString() == "stzc_zhengyu"
                and not player:hasSkill("stzc_zhengyu", true) then
                room:acquireSkill(player, "stzc_zhengyu", true, true, false)
            end
        end
        return false
    end,
})

-- 【梨】经用间篇“赠予”（yj_zhengyu）赠出时，与注略篇自身赠予（stzc_zhengyu）的结算
-- 保持一致：询问赠予者是否摸一张牌。
-- 触发依据：用间赠予的移牌 reason 为 m_skillName="yj_zhengyu"、m_reason=S_REASON_RECYCLE，
-- 方向为赠予者手牌 → 目标手牌/装备区；CardsMoveOneTime 在移牌完成后触发，此处再询问摸牌。
-- 用间毒牌的赠送 reason 为 "yj_poison"（S_REASON_GIVE），不会进入本触发器。
local li_yjgift_draw_trigger = sgs.CreateTriggerSkill({
    name = "stzc_li_yjgift_draw",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.CardsMoveOneTime},
    global = true,
    priority = 1, -- 低于用间/逐鹿的同事件触发器，待其挂接/记账处理完成后再询问
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local move = data:toMoveOneTime()
        if move.reason.m_skillName ~= "yj_zhengyu" then return false end
        if move.reason.m_reason ~= sgs.CardMoveReason_S_REASON_RECYCLE then return false end
        if not move.from or player:objectName() ~= move.from:objectName() then return false end
        if not player:isAlive() then return false end
        for _, id in sgs.qlist(move.card_ids) do
            local c = sgs.Sanguosha:getCard(id)
            if c and c:objectName() == "stzc_li" then
                if room:askForChoice(player, "stzc_li_gift", "stzc_li_gift_draw+cancel") == "stzc_li_gift_draw" then
                    player:drawCards(1, "stzc_li_gift")
                end
                break
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 卡牌效果触发的全局技能
----------------------------------------------------------------------

-- 幻【杀】
-- DamageInflicted 的触发对象是 damage.to，发动者取 damage.from，不能用 player 判断
local huan_trigger = sgs.CreateTriggerSkill({
    name = "stzc_huan_slash_skill",
    frequency = sgs.Skill_NotFrequent,
    events = {sgs.DamageInflicted},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.card or damage.card:objectName() ~= "stzc_huan_slash" then return false end
        if not damage.from or not damage.from:isAlive() then return false end
        if not damage.to or damage.to:getCardCount(true, true) < 1 then return false end
        if not room:askForSkillInvoke(damage.from, self:objectName(), data) then return false end
        local dc = make_dummy()
        local n = math.min(2, damage.to:getCardCount(true, true))
        for i = 1, n do
            local id = room:askForCardChosen(damage.from, damage.to, "hej", self:objectName(),
                false, sgs.Card_MethodDiscard, dc:getSubcards())
            if id < 0 then break end
            dc:addSubcard(id)
        end
        if dc:subcardsLength() > 0 then
            room:throwCard(dc, self:objectName(), damage.to, damage.from)
        end
        return true
    end,
})

-- 影【杀】
local ying_trigger = sgs.CreateTriggerSkill({
    name = "stzc_ying_slash_skill",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.Predamage},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.card or damage.card:objectName() ~= "stzc_ying_slash" then return false end
        if not damage.to or not damage.to:isAlive() then return false end
        local actor = damage.from or damage.to
        if not actor or player:objectName() ~= actor:objectName() then return false end
        room:loseHp(damage.to, damage.damage, true, damage.from, self:objectName())
        return true
    end,
})

-- 草【闪】获得被响应的牌
-- 实体牌与有实体子牌的转化牌（如转化【杀】）可以整张获得；纯虚拟牌（无子牌）不处理
local function cao_jink_obtain(room, skill_name, who, target_card, data)
    if not target_card then return false end
    local is_normal_slash = target_card:isKindOf("Slash") and not target_card:isKindOf("NatureSlash")
    if not (is_normal_slash or target_card:isNDTrick()) then return false end
    if target_card:isVirtualCard() then
        if target_card:subcardsLength() < 1 then return false end
        for _, id in sgs.qlist(target_card:getSubcards()) do
            if room:getCardOwner(id) ~= nil then return false end
        end
    else
        local id = target_card:getEffectiveId()
        if id < 0 or room:getCardOwner(id) ~= nil then return false end
    end
    if not room:askForSkillInvoke(who, skill_name, data) then return false end
    who:obtainCard(target_card)
    return true
end

local cao_trigger = sgs.CreateTriggerSkill({
    name = "stzc_cao_jink_skill",
    frequency = sgs.Skill_NotFrequent,
    events = {sgs.CardOffset, sgs.CardResponded, sgs.CardUsed},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardOffset then
            -- 响应【杀】：CardOffset 的触发对象是 effect.from（杀的使用者），
            -- 打出草闪的角色是 effect.to，不能用 player 判断
            local effect = data:toCardEffect()
            if not effect.offset_card or effect.offset_card:objectName() ~= "stzc_cao_jink" then return false end
            if not effect.to or effect.to:isDead() then return false end
            cao_jink_obtain(room, self:objectName(), effect.to, effect.card, data)
            return false
        elseif event == sgs.CardResponded then
            -- 打出草闪响应非延时类锦囊（如【万箭齐发】）
            local resp = data:toCardResponse()
            if not resp.m_card or resp.m_card:objectName() ~= "stzc_cao_jink" then return false end
            if not resp.m_toCard or not resp.m_toCard:isNDTrick() then return false end
            if not player or player:isDead() then return false end
            cao_jink_obtain(room, self:objectName(), player, resp.m_toCard, data)
            return false
        elseif event == sgs.CardUsed then
            -- 使用草闪响应非延时类锦囊（whocard 为被响应的牌）；响应【杀】由 CardOffset 处理，避免重复询问
            local use = data:toCardUse()
            if not use.card or use.card:objectName() ~= "stzc_cao_jink" then return false end
            if not use.whocard or not use.whocard:isNDTrick() then return false end
            if not player or player:isDead() then return false end
            cao_jink_obtain(room, self:objectName(), player, use.whocard, data)
            return false
        end
        return false
    end,
})

-- 反客为主：当一名角色使用普通【杀】或普通锦囊牌指定另一名角色为唯一目标时，
-- 持有者可以以此牌响应（对牌使用，无玩家目标）。响应结算后引擎自动询问无懈；
-- 未被无懈则取消原牌效果，视为原目标对原使用者使用此牌（无距离等检测），
-- 该次使用过程中可以再次被反客为主反转。
local fanke_trigger = sgs.CreateTriggerSkill({
    name = "stzc_fanke_skill",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.TargetSpecified},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        local c = use.card
        if not c then return false end
        -- 排除反客为主自身的响应用牌，防止自我反转
        if c:objectName() == "stzc_fanke" then return false end
        if not use.from or use.to:length() ~= 1 then return false end
        if player:objectName() ~= use.from:objectName() then return false end
        local is_normal_slash = c:isKindOf("Slash") and not c:isKindOf("NatureSlash")
        if not (is_normal_slash or c:isNDTrick()) then return false end
        local target = use.to:first()
        if target == use.from then return false end
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            local fc
            for _, h in sgs.qlist(p:getHandcards()) do
                if h:objectName() == "stzc_fanke" then
                    fc = h
                    break
                end
            end
            if fc then
                local prompt = string.format("stzc_fanke_ask:%s:%s",
                    use.from:objectName(), target:objectName())
                -- 预设无懈弹窗的展示目标（原目标），引擎钩子读取后清除
                room:setTag("_rnullify_" .. c:getId(), sgs.QVariant(target:objectName()))
                local resp = room:askForUseCard(p, "stzc_fanke", prompt, -1,
                    sgs.Card_MethodUse, false, use.from, c)
                room:removeTag("_rnullify_" .. c:getId())
                if resp then
                    local nullified = resp:hasFlag("ResponseNullified")
                    room:setCardFlag(resp, "-ResponseNullified")
                    if not nullified then
                        -- 未被无懈：取消原牌效果，视为原目标对原使用者使用此牌
                        use.to = sgs.SPlayerList()
                        data:setValue(use)
                        room:useCard(sgs.CardUseStruct(c, target, use.from))
                    end
                    break
                end
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 装备技能
----------------------------------------------------------------------

-- 倚天剑
local yitian_skill = sgs.CreateTriggerSkill({
    name = "stzc_yitianjian",
    frequency = sgs.Skill_NotFrequent,
    events = {sgs.Damage},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasWeapon("stzc_yitianjian")
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.card or not damage.card:isKindOf("Slash") then return false end
        if not damage.from or damage.from:objectName() ~= player:objectName() then return false end
        if not damage.to or not damage.to:isAlive() then return false end
        if player:isKongcheng() then return false end
        local card = room:askForCard(player, ".|.|.|hand", "stzc_yitian_discard", data, sgs.Card_MethodDiscard)
        if not card then return false end
        room:throwCard(card, self:objectName(), player)
        local choices = {}
        if player:isWounded() then table.insert(choices, "stzc_yitian_heal") end
        local tos = sgs.SPlayerList()
        if damage.to:isAlive() then
            for _, p in sgs.qlist(room:getAlivePlayers()) do
                if p:objectName() ~= damage.to:objectName() and damage.to:distanceTo(p) <= 1 then
                    tos:append(p)
                end
            end
        end
        if not tos:isEmpty() then table.insert(choices, "stzc_yitian_damage") end
        if #choices == 0 then return false end
        local choice = choices[1]
        if #choices > 1 then
            choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
        end
        if choice == "stzc_yitian_heal" then
            room:recover(player, sgs.RecoverStruct(player, player:getWeapon(), 1))
        elseif choice == "stzc_yitian_damage" then
            local target = room:askForPlayerChosen(player, tos, self:objectName(), "stzc_yitian_choose", false, true)
            if target then
                room:damage(sgs.DamageStruct(self:objectName(), player, target, 1, sgs.DamageStruct_Normal))
            end
        end
        return false
    end,
})

-- 银月枪
local yinyue_skill = sgs.CreateTriggerSkill({
    name = "stzc_yinyueqiang",
    frequency = sgs.Skill_NotFrequent,
    events = {sgs.CardsMoveOneTime},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local move = data:toMoveOneTime()
        if not move.from or move.from:objectName() ~= player:objectName() then return false end
        if player:getPhase() ~= sgs.Player_NotActive then return false end
        local lost = move.from_places:contains(sgs.Player_PlaceHand)
            or move.from_places:contains(sgs.Player_PlaceEquip)
            or move.from_places:contains(sgs.Player_PlaceJudge)
        if not lost then return false end
        if not player:hasWeapon("stzc_yinyueqiang") then
            local had_weapon = false
            for _, id in sgs.qlist(move.card_ids) do
                local ec = sgs.Sanguosha:getEngineCard(id)
                if ec and ec:objectName() == "stzc_yinyueqiang" then
                    had_weapon = true
                    break
                end
            end
            if not had_weapon then return false end
        end
        if player:getMark("stzc_yinyue-Clear") > 0 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:addPlayerMark(player, "stzc_yinyue-Clear", 1)
        local slash = room:askForCard(player, "slash", "stzc_yinyue_use", data, sgs.Card_MethodNone)
        if not slash then return false end
        local tos = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            tos:append(p)
        end
        if tos:isEmpty() then return false end
        local to = room:askForPlayerChosen(player, tos, self:objectName(), "stzc_yinyue_target", true, true)
        if to and player:canSlash(to, slash, false) then
            room:useCard(sgs.CardUseStruct(slash, player, to))
        end
        return false
    end,
})

-- 太平要术
local taiping_skill = sgs.CreateTriggerSkill({
    name = "stzc_taiping",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.DamageInflicted},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasArmorEffect("stzc_taiping")
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if damage.to and damage.to:objectName() == player:objectName()
            and damage.nature ~= sgs.DamageStruct_Normal then
            room:sendCompulsoryTriggerLog(player, self:objectName())
            return true
        end
        return false
    end,
})

local taiping_max = sgs.CreateMaxCardsSkill({
    name = "stzc_taiping_max",
    extra_func = function(self, target)
        if target and target:hasArmorEffect("stzc_taiping") then return 1 end
        return 0
    end,
})
add_skill(taiping_max)

-- 护心镜
local huxin_skill = sgs.CreateTriggerSkill({
    name = "stzc_huxinjing",
    frequency = sgs.Skill_NotFrequent,
    events = {sgs.DamageInflicted},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasArmorEffect("stzc_huxinjing")
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.to or damage.to:objectName() ~= player:objectName() then return false end
        if damage.damage < player:getHp() + player:getHujia() + player:getMark("@Hudun") then return false end
        local armor = player:getArmor()
        if not armor then return false end
        if room:askForSkillInvoke(player, self:objectName(), data) then
            room:throwCard(armor, self:objectName(), player)
            return true
        end
        return false
    end,
})

-- 女装
-- 引擎伤害流程为 ConfirmDamage → Predamage → DamageForseen → ...。
-- 影【杀】与绝情都在 Predamage 把伤害转为体力流失并 return true 中断流程，
-- DamageForseen 不会触发，因此这里用更高优先级（3 > 默认 2）在转化发生前
-- 把 +1 加到 damage 上，转化后的体力流失自然带上这 1 点。
local nvzhuang_skill = sgs.CreateTriggerSkill({
    name = "stzc_nvzhuang",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.TargetConfirmed, sgs.DamageForseen, sgs.Predamage},
    global = true,
    priority = {2, 2, 3},
    can_trigger = function(self, target)
        -- Predamage 的触发对象是伤害来源（damage.from），不能在这里过滤女装持有者
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.TargetConfirmed then
            if not player:hasArmorEffect("stzc_nvzhuang") then return false end
            local use = data:toCardUse()
            if use.card:isKindOf("Slash") and use.to:contains(player) and player:isMale() then
                room:sendCompulsoryTriggerLog(player, self:objectName())
                local judge = sgs.JudgeStruct()
                judge.pattern = ".|black"
                judge.good = false
                judge.negative = true
                judge.reason = self:objectName()
                judge.who = player
                room:judge(judge)
                if judge:isBad() then
                    room:setCardFlag(use.card, "stzc_nvzhuang_debuff")
                end
            end
        elseif event == sgs.DamageForseen then
            if not player:hasArmorEffect("stzc_nvzhuang") then return false end
            local damage = data:toDamage()
            if damage.card and damage.card:hasFlag("stzc_nvzhuang_debuff") then
                player:damageRevises(data, 1)
            end
        elseif event == sgs.Predamage then
            -- player 是伤害来源；真正要判断的是 damage.to（女装持有者）
            local damage = data:toDamage()
            if not damage.card or not damage.card:hasFlag("stzc_nvzhuang_debuff") then return false end
            local to = damage.to
            if not to or not to:isAlive() then return false end
            if not to:hasArmorEffect("stzc_nvzhuang") then return false end
            if not to:isMale() then return false end
            -- 仅当这次伤害将被转化为体力流失（影【杀】，或来源有“绝情”）时把 +1 加到转化上
            local converted = false
            if damage.card:objectName() == "stzc_ying_slash" then
                converted = true
            elseif damage.from and damage.from:isAlive() and damage.from:hasSkill("jueqing") then
                converted = true
            end
            if converted then
                to:damageRevises(data, 1)
            end
        end
        return false
    end,
})

-- 玉玺
local yuxi_skill = sgs.CreateTriggerSkill({
    name = "stzc_yuxi",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.EventPhaseStart},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasTreasure("stzc_yuxi")
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() == sgs.Player_Start then
            room:sendCompulsoryTriggerLog(player, self:objectName())
            player:drawCards(1, self:objectName())
        end
        return false
    end,
})

local function get_lord_skills(player)
    local names = {}
    local gens = {player:getGeneral(), player:getGeneral2()}
    for _, gen in ipairs(gens) do
        if gen then
            for _, skill in sgs.list(gen:getVisibleSkillList()) do
                if skill:isLordSkill() and not table.contains(names, skill:objectName()) then
                    table.insert(names, skill:objectName())
                end
            end
        end
    end
    return names
end

local function grant_yuxi_lord_skills(room, player)
    local granted = {}
    for _, name in ipairs(get_lord_skills(player)) do
        if not player:hasLordSkill(name, true) then
            room:detachSkillFromPlayer(player, name, false, false, false)
            room:acquireSkill(player, name)
            table.insert(granted, name)
        end
    end
    player:setTag("stzc_yuxi_lord", to_data(table.concat(granted, "|")))
end

local function revoke_yuxi_lord_skills(room, player)
    local tag = player:getTag("stzc_yuxi_lord")
    if tag then
        local s = tag:toString()
        if s and s ~= "" then
            for _, name in ipairs(s:split("|")) do
                if name ~= "" then
                    room:detachSkillFromPlayer(player, name, false, false, false)
                end
            end
        end
    end
    player:setTag("stzc_yuxi_lord", to_data(""))
end

-- 驽马（距离技）
local numa_skill = sgs.CreateDistanceSkill({
    name = "stzc_numa_skill",
    fixed_func = function(self, from, to)
        if from ~= to and to:hasOffensiveHorse("stzc_numa") then
            return 1
        end
        return -1
    end,
})

----------------------------------------------------------------------
-- 基本牌
----------------------------------------------------------------------

-- 【梨】
local li = sgs.CreateBasicCard({
    name = "stzc_li",
    class_name = "Peach",
    subtype = "BasicCard",
    target_fixed = true,
    can_recast = false,
    available = function(self, player)
        -- available 回调参数是 Player 基类（无 getRoom），改用存活兄弟的濒死标记判断
        for _, to in sgs.qlist(player:getAliveSiblings()) do
            if to:hasFlag("Global_Dying") and not player:isProhibited(to, self) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        room:recover(effect.to, sgs.RecoverStruct(effect.from, self, 1))
    end,
})

-- 幻【杀】
add_engine_clone("slash", sgs.Card_Heart, 10, "stzc_huan_slash")
add_engine_clone("slash", sgs.Card_Diamond, 7, "stzc_huan_slash")
add_engine_clone("slash", sgs.Card_Diamond, 8, "stzc_huan_slash")
add_engine_clone("slash", sgs.Card_Diamond, 9, "stzc_huan_slash")
add_engine_clone("slash", sgs.Card_Diamond, 10, "stzc_huan_slash")

-- 影【杀】
add_engine_clone("slash", sgs.Card_Club, 6, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Spade, 7, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Club, 8, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Spade, 8, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Club, 9, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Spade, 9, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Club, 10, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Spade, 10, "stzc_ying_slash")
add_engine_clone("slash", sgs.Card_Club, 11, "stzc_ying_slash")

-- 草【闪】
add_engine_clone("jink", sgs.Card_Diamond, 2, "stzc_cao_jink")
add_engine_clone("jink", sgs.Card_Diamond, 3, "stzc_cao_jink")
add_engine_clone("jink", sgs.Card_Diamond, 4, "stzc_cao_jink")
add_engine_clone("jink", sgs.Card_Diamond, 6, "stzc_cao_jink")
add_engine_clone("jink", sgs.Card_Heart, 11, "stzc_cao_jink")
add_engine_clone("jink", sgs.Card_Diamond, 11, "stzc_cao_jink")
add_engine_clone("jink", sgs.Card_Heart, 13, "stzc_cao_jink")

-- 梨
add_card(li, sgs.Card_Spade, 2, true)
add_card(li, sgs.Card_Spade, 5, true)
add_card(li, sgs.Card_Spade, 6, true)

----------------------------------------------------------------------
-- 锦囊牌
----------------------------------------------------------------------

-- 【舌战】
local shezhan = sgs.CreateTrickCard({
    name = "stzc_shezhan",
    class_name = "StzcShezhan",
    subclass = sgs.LuaTrickCard_TypeSingleTargetTrick,
    target_fixed = false,
    can_recast = false,
    is_cancelable = true,
    available = function(self, player)
        if player:getHandcardNum() < 1 then return false end
        for _, to in sgs.list(player:getAliveSiblings()) do
            if to ~= player and to:getHandcardNum() > 0 and not player:isProhibited(to, self) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    filter = function(self, targets, to_select, source)
        return #targets < 1 and to_select ~= source and source:getHandcardNum() > 0
            and to_select:getHandcardNum() > 0
            and not source:isProhibited(to_select, self)
    end,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        local from = effect.from
        local to = effect.to
        if from and from:isAlive() and to:isAlive() and from:canPindian(to) then
            if from:pindian(to, self:objectName()) then
                room:loseHp(to, 1, true, from, self:objectName())
            end
        end
    end,
})
add_card(shezhan, sgs.Card_Heart, 1, false)
add_card(shezhan, sgs.Card_Diamond, 1, false)

-- 【刮骨疗毒】
-- 负面装备牌：折戟、驽马恒为负面；女装仅对男性角色有负面效果
local function guagu_is_negative_equip(p, card)
    local name = card:objectName()
    if name == "stzc_zheji" or name == "stzc_numa" then return true end
    if name == "stzc_nvzhuang" and p:isMale() then return true end
    return false
end

-- 武将牌异常状态：翻面或横置（连环）
local function guagu_is_abnormal(p)
    return (not p:faceUp()) or p:isChained()
end

local function guagu_has_negative_judge(p)
    for _, card in sgs.qlist(p:getJudgingArea()) do
        if card:isKindOf("DelayedTrick") then return true end
    end
    return false
end

local function guagu_has_negative_equip(p)
    for _, card in sgs.qlist(p:getEquips()) do
        if guagu_is_negative_equip(p, card) then return true end
    end
    return false
end

local function guagu_has_silver_lion(p)
    for _, card in sgs.qlist(p:getEquips()) do
        if card:objectName() == "silver_lion" then return true end
    end
    return false
end

-- 场上负面牌 = 判定区负面牌 + 装备区负面牌
local function guagu_has_negative_field(p)
    return guagu_has_negative_judge(p) or guagu_has_negative_equip(p)
end

-- 弃置“场上”（装备区+判定区）的任意张牌：逐张询问，由目标自选，可随时取消停止
local function guagu_ask_discard_field(room, p, reason)
    while p:isAlive() do
        local ids = p:getEquipsId()
        for _, id in sgs.qlist(p:getJudgingAreaID()) do
            ids:append(id)
        end
        if ids:isEmpty() then break end
        local id = room:askForCardChosen(p, p, "ej", reason, false,
            sgs.Card_MethodDiscard, sgs.IntList(), true)
        if id < 0 then break end
        room:throwCard(id, reason, p)
    end
end

local function guagu_has_red_card(p)
    for _, card in sgs.qlist(p:getHandcards()) do
        if card:isRed() then return true end
    end
    return false
end

local function guagu_target_ok(source, to)
    if not to or not to:isAlive() then return false end
    return to:isWounded()
        or guagu_is_abnormal(to)
        or guagu_has_negative_judge(to)
        or guagu_has_negative_equip(to)
        or guagu_has_silver_lion(to)
end

local guagu = sgs.CreateTrickCard({
    name = "stzc_guagu",
    class_name = "StzcGuagu",
    subclass = sgs.LuaTrickCard_TypeSingleTargetTrick,
    target_fixed = false,
    can_recast = false,
    is_cancelable = true,
    available = function(self, player)
        for _, to in sgs.qlist(player:getAliveSiblings(true)) do
            if not player:isProhibited(to, self) and guagu_target_ok(player, to) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    filter = function(self, targets, to_select, source)
        return #targets < 1 and not source:isProhibited(to_select, self)
            and guagu_target_ok(source, to_select)
    end,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        local from = effect.from
        local to = effect.to
        if not to:isAlive() then return end

        -- 背水：有红色手牌时先询问使用者是否弃置一张红色牌发动
        local used_red = false
        if from and from:isAlive()
            and guagu_has_red_card(from) then
            local red = room:askForCard(from, ".|red", "stzc_guagu_beishui", to_data(effect), sgs.Card_MethodDiscard)
            if red then
                room:throwCard(red, self:objectName(), from)
                used_red = true
            end
        end

        if used_red then
            -- 背水：一旦发动，必须依次执行两项：先回1血并复原武将牌，再由目标自选弃置场上任意张牌
            --（目标可自选弃掉白银狮子等牌，触发其自带效果）
            room:recover(to, sgs.RecoverStruct(from, self, 1))
            if to:isAlive() then
                reset_general(room, to)
                guagu_ask_discard_field(room, to, self:objectName())
            end
        else
            -- 不弃牌：目标角色选择自己需要的一个选项
            local choice = room:askForChoice(to, self:objectName(), "stzc_guagu_heal+stzc_guagu_reset")
            if choice == "stzc_guagu_heal" then
                room:recover(to, sgs.RecoverStruct(from, self, 1))
            else
                reset_general(room, to)
                guagu_ask_discard_field(room, to, self:objectName())
            end
        end
    end,
})
add_card(guagu, sgs.Card_Heart, 6, false)
add_card(guagu, sgs.Card_Heart, 7, false)
add_card(guagu, sgs.Card_Heart, 8, false)

-- 【固若金汤】
local guruo = sgs.CreateTrickCard({
    name = "stzc_guruo",
    class_name = "StzcGuruo",
    subclass = sgs.LuaTrickCard_TypeSingleTargetTrick,
    target_fixed = false,
    can_recast = false,
    is_cancelable = true,
    available = function(self, player)
        for _, to in sgs.list(player:getAliveSiblings(true)) do
            if not player:isProhibited(to, self) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    filter = function(self, targets, to_select, source)
        return #targets < 1 and not source:isProhibited(to_select, self)
    end,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        local to = effect.to
        local disabled = {}
        for i = 0, 4 do
            if not to:hasEquipArea(i) then table.insert(disabled, i) end
        end
        if #disabled == 0 then
            gain_hudun(room, to, 1)
        else
            local area = disabled[1]
            if #disabled > 1 then
                local choices = {}
                for _, i in ipairs(disabled) do
                    table.insert(choices, equip_keys[i + 1])
                end
                local choice = room:askForChoice(to, self:objectName(), table.concat(choices, "+"))
                area = key_to_area(choice)
                if area < 0 then area = disabled[1] end
            end
            to:obtainEquipArea(area)
        end
    end,
})
add_card(guruo, sgs.Card_Heart, 2, false)
add_card(guruo, sgs.Card_Heart, 4, false)
add_card(guruo, sgs.Card_Heart, 12, false)
add_card(guruo, sgs.Card_Diamond, 13, false)

-- 【斩草除根】
local zhancao = sgs.CreateTrickCard({
    name = "stzc_zhancao",
    class_name = "StzcZhancao",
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
add_card(zhancao, sgs.Card_Club, 3, false)
add_card(zhancao, sgs.Card_Club, 4, false)
add_card(zhancao, sgs.Card_Club, 12, false)

-- 【挟天子以令诸侯】
local xietianzi = sgs.CreateTrickCard({
    name = "stzc_xietianzi",
    class_name = "StzcXietianzi",
    subclass = sgs.LuaTrickCard_TypeSingleTargetTrick,
    target_fixed = false,
    can_recast = false,
    is_cancelable = true,
    available = function(self, player)
        for _, to in sgs.list(player:getAliveSiblings(true)) do
            if not player:isProhibited(to, self) then
                return self:cardIsAvailable(player)
            end
        end
        return false
    end,
    filter = function(self, targets, to_select, source)
        return #targets < 1 and not source:isProhibited(to_select, self)
    end,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        local from = effect.from
        local to = effect.to
        local done = false
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if p:isLord() or p:hasTreasure("stzc_yuxi") then
                if p:isAlive() and not p:isNude() then
                    if room:askForDiscard(p, self:objectName(), 1, 1, true, true,
                        "stzc_xietianzi_discard", ".", self:objectName()) then
                        if to:isAlive() then
                            to:turnOver()
                        end
                        done = true
                        break
                    end
                end
            end
        end
        if done then return end
        if not from or not from:isAlive() or not to:isAlive() then return end
        local lord = room:getLord()
        if not lord or not lord:isAlive() or lord:objectName() == from:objectName() then return end
        if not from:canPindian(lord) then return end
        if room:askForChoice(from, self:objectName(), "stzc_xietianzi_pindian+cancel") == "stzc_xietianzi_pindian" then
            if from:pindian(lord, self:objectName()) then
                if to:isAlive() then
                    to:turnOver()
                end
            end
        end
    end,
})
add_card(xietianzi, sgs.Card_Spade, 3, false)
add_card(xietianzi, sgs.Card_Spade, 4, false)
add_card(xietianzi, sgs.Card_Spade, 12, false)

-- 【水淹七军】
local shuiyan = sgs.CreateTrickCard({
    name = "stzc_shuiyan",
    class_name = "StzcShuiyan",
    subclass = sgs.LuaTrickCard_TypeAOE,
    target_fixed = true,
    can_recast = false,
    is_cancelable = true,
    on_effect = function(self, effect)
        local room = effect.to:getRoom()
        local from = effect.from
        local to = effect.to
        local equips = to:getEquips()
        if equips:length() > 0 then
            local choice = room:askForChoice(to, self:objectName(), "stzc_shuiyan_discard+stzc_shuiyan_losehp")
            if choice == "stzc_shuiyan_discard" then
                local dc = make_dummy()
                for _, c in sgs.qlist(equips) do
                    dc:addSubcard(c:getId())
                end
                if dc:subcardsLength() > 0 then
                    room:throwCard(dc, self:objectName(), to, from)
                end
                return
            end
        end
        room:loseHp(to, 1, true, from, self:objectName())
    end,
})
add_card(shuiyan, sgs.Card_Club, 7, false)

-- 【反客为主】
local fanke = sgs.CreateTrickCard({
    name = "stzc_fanke",
    class_name = "StzcFanke",
    subclass = sgs.LuaTrickCard_TypeNormal,
    target_fixed = true,
    can_recast = false,
    -- 注：is_cancelable 无需设置——LuaFunction 只接受函数，布尔赋值会被丢弃，
    -- 实际生效的是 TrickCard::cancelable 默认 true（响应结算后由引擎钩子询问无懈）。
    available = function(self, player)
        return false
    end,
})
add_card(fanke, sgs.Card_Spade, 11, false)
add_card(fanke, sgs.Card_Spade, 13, false)

----------------------------------------------------------------------
-- 装备牌
----------------------------------------------------------------------

-- 【倚天剑】
local yitianjian = sgs.CreateWeapon({
    name = "stzc_yitianjian",
    class_name = "StzcYitianjian",
    range = 2,
    equip_skill = yitian_skill,
    on_install = function(self, player)
        player:getRoom():acquireSkill(player, yitian_skill, true, true, false)
    end,
    on_uninstall = function(self, player)
        player:getRoom():detachSkillFromPlayer(player, "stzc_yitianjian", true, true)
    end,
})
add_card(yitianjian, sgs.Card_Club, 5, false)

-- 【银月枪】
local yinyueqiang = sgs.CreateWeapon({
    name = "stzc_yinyueqiang",
    class_name = "StzcYinyueqiang",
    range = 3,
    equip_skill = yinyue_skill,
    on_install = function(self, player)
        player:getRoom():acquireSkill(player, yinyue_skill, true, true, false)
    end,
    on_uninstall = function(self, player)
        player:getRoom():detachSkillFromPlayer(player, "stzc_yinyueqiang", true, true)
    end,
})
add_card(yinyueqiang, sgs.Card_Diamond, 12, false)

-- 【折戟】
local zheji = sgs.CreateWeapon({
    name = "stzc_zheji",
    class_name = "StzcZheji",
    range = 0,
    is_gift = true,
})
add_card(zheji, sgs.Card_Club, 1, true)

-- 【太平要术】
local taiping = sgs.CreateArmor({
    name = "stzc_taiping",
    class_name = "StzcTaiping",
    equip_skill = taiping_skill,
    on_install = function(self, player)
        local room = player:getRoom()
        room:acquireSkill(player, taiping_skill, true, true, false)
        room:acquireSkill(player, taiping_max, true, true, false)
    end,
    on_uninstall = function(self, player)
        local room = player:getRoom()
        room:detachSkillFromPlayer(player, "stzc_taiping", true, true)
        room:detachSkillFromPlayer(player, "stzc_taiping_max", true, true)
    end,
})
add_card(taiping, sgs.Card_Heart, 3, false)

-- 【护心镜】
local huxinjing = sgs.CreateArmor({
    name = "stzc_huxinjing",
    class_name = "StzcHuxinjing",
    is_gift = true,
    equip_skill = huxin_skill,
    on_install = function(self, player)
        player:getRoom():acquireSkill(player, huxin_skill, true, true, false)
    end,
    on_uninstall = function(self, player)
        player:getRoom():detachSkillFromPlayer(player, "stzc_huxinjing", true, true)
    end,
})
add_card(huxinjing, sgs.Card_Club, 2, true)

-- 【女装】
local nvzhuang = sgs.CreateArmor({
    name = "stzc_nvzhuang",
    class_name = "StzcNvzhuang",
    is_gift = true,
    equip_skill = nvzhuang_skill,
    on_install = function(self, player)
        player:getRoom():acquireSkill(player, nvzhuang_skill, true, true, false)
    end,
    on_uninstall = function(self, player)
        player:getRoom():detachSkillFromPlayer(player, "stzc_nvzhuang", true, true)
    end,
})
add_card(nvzhuang, sgs.Card_Heart, 9, true)

-- 【驽马】
local numa = sgs.CreateOffensiveHorse({
    name = "stzc_numa",
    class_name = "StzcNuma",
    equip_skill = numa_skill,
    is_gift = true,
})
add_card(numa, sgs.Card_Club, 13, true)

-- 【照夜玉狮子】
local zhaoye = sgs.CreateDefensiveHorse({
    name = "stzc_zhaoye",
    class_name = "StzcZhaoye",
    correct = 1,
})
add_card(zhaoye, sgs.Card_Heart, 5, false)

-- 【木牛流马】复用标准包的牌面行为
add_engine_clone("wooden_ox", sgs.Card_Diamond, 5)

-- 【玉玺】
local yuxi = sgs.CreateTreasure({
    name = "stzc_yuxi",
    class_name = "StzcYuxi",
    equip_skill = yuxi_skill,
    on_install = function(self, player)
        local room = player:getRoom()
        room:acquireSkill(player, yuxi_skill, true, true, false)
        grant_yuxi_lord_skills(room, player)
    end,
    on_uninstall = function(self, player)
        local room = player:getRoom()
        room:detachSkillFromPlayer(player, "stzc_yuxi", true, true)
        revoke_yuxi_lord_skills(room, player)
    end,
})
add_card(yuxi, sgs.Card_Spade, 1, false)

----------------------------------------------------------------------
-- 新身份：枭雄（亮出身份牌）
----------------------------------------------------------------------

local function grant_tyrant_lord_skills(room, player)
    for _, name in ipairs(get_lord_skills(player)) do
        if not player:hasLordSkill(name, true) then
            room:detachSkillFromPlayer(player, name, false, false, false)
            room:acquireSkill(player, name)
        end
    end
end

local tyrant_reveal_card = sgs.CreateSkillCard({
    name = "stzc_tyrant_revealCard",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        if source:getRole() ~= "tyrant" then return end
        if source:getMark("stzc_tyrant_revealed") > 0 or source:hasShownRole() then return end
        room:addPlayerMark(source, "stzc_tyrant_revealed", 1)
        local log = sgs.LogMessage()
        log.type = "$TyrantReveal"
        log.from = source
        room:sendLog(log)
        room:broadcastProperty(source, "role")
        room:gainMaxHp(source, 1, "stzc_tyrant_reveal")
        room:recover(source, sgs.RecoverStruct("stzc_tyrant_reveal", source, 1))
        grant_tyrant_lord_skills(room, source)
    end,
})

local tyrant_reveal_skill = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_tyrant_reveal",
    view_as = function(self)
        return tyrant_reveal_card:clone()
    end,
    enabled_at_play = function(self, player)
        return player:getRole() == "tyrant"
            and player:getMark("stzc_tyrant_revealed") < 1
            and not player:hasShownRole()
    end,
})

local tyrant_rule_trigger = sgs.CreateTriggerSkill({
    name = "stzc_tyrant_rule",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.GameStart},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getRole() == "tyrant" and not player:hasSkill("stzc_tyrant_reveal", true) then
            room:attachSkillToPlayer(player, "stzc_tyrant_reveal")
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 注略篇·护盾（新概念）
-- 当一名有“护盾”的角色受到伤害时，其可以弃一枚“护盾”，防止此伤害。
-- 体力流失不属于伤害，不能被护盾防止；一次伤害为一段，弃一枚即防止整段伤害。
----------------------------------------------------------------------

local hudun_rule = sgs.CreateTriggerSkill({
    name = "stzc_hudun",
    frequency = sgs.Skill_NotFrequent,
    events = {sgs.DamageInflicted},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.to or damage.to:objectName() ~= player:objectName() then return false end
        if damage.damage < 1 then return false end
        if player:getMark("@Hudun") < 1 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:setPlayerMark(player, "@Hudun", player:getMark("@Hudun") - 1)
        local log = sgs.LogMessage()
        log.type = "#LoseHudun"
        log.from = player
        room:sendLog(log)
        return true
    end,
})

----------------------------------------------------------------------
-- 注册技能
----------------------------------------------------------------------

sitianzicheng:addSkills(tyrant_reveal_skill)
sitianzicheng:addSkills(hudun_rule)
sitianzicheng:addSkills(tyrant_rule_trigger)
sitianzicheng:addSkills(zhengyu_skill)
sitianzicheng:addSkills(zhengyu_trigger)
sitianzicheng:addSkills(li_yjgift_draw_trigger)
sitianzicheng:addSkills(huan_trigger)
sitianzicheng:addSkills(ying_trigger)
sitianzicheng:addSkills(cao_trigger)
sitianzicheng:addSkills(fanke_trigger)

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng"] = "注略篇手牌包",

    -- 基本牌
    ["stzc_huan_slash"] = "幻杀",
    [":stzc_huan_slash"] = "基本牌·【杀】<br/><b>效果</b>：使用幻【杀】对目标角色造成伤害时，若目标角色有牌，使用者可以防止此伤害，改为弃置目标角色的两张牌。<br/>※不属于属性杀，对装备【藤甲】的角色无效。",
    ["stzc_huan_slash_skill"] = "幻杀",
    ["stzc_ying_slash"] = "影杀",
    [":stzc_ying_slash"] = "基本牌·【杀】<br/><b>效果</b>：使用影【杀】造成的伤害视为体力流失。<br/>※不属于属性杀，对装备【藤甲】的角色无效。",
    ["stzc_cao_jink"] = "草闪",
    [":stzc_cao_jink"] = "基本牌·【闪】<br/><b>效果</b>：若一名角色因响应一张非属性【杀】或非延时类锦囊牌的效果而使用或打出草【闪】，其可以获得被响应的牌。",
    ["stzc_cao_jink_skill"] = "草闪",
    ["stzc_li"] = "梨",
    [":stzc_li"] = "基本牌<br/><b>可赠予</b><br/><b>效果</b>：你赠予【梨】后，可以摸一张牌。当一名其他角色处于濒死状态时，对该角色使用，目标角色回复1点体力。",
    ["stzc_li_gift"] = "梨",
    ["stzc_li_gift_draw"] = "摸一张牌",

    -- 锦囊牌
    ["stzc_shezhan"] = "舌战",
    [":stzc_shezhan"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对一名有手牌的其他角色使用<br/><b>效果</b>：你与目标角色拼点，若你赢，目标角色失去1点体力。",
    ["stzc_guagu"] = "刮骨疗毒",
    [":stzc_guagu"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对一名角色使用<br/><b>效果</b>：目标角色选择一项：1.回复1点体力；2.重置其武将牌并弃置其场上任意张牌。<br/><b>背水</b>：你使用此牌时弃置一张红色牌，然后目标角色依次执行上述两项。",
    ["stzc_guagu_heal"] = "回复1点体力",
    ["stzc_guagu_reset"] = "重置武将牌并弃置任意张牌",
    ["stzc_guagu_beishui"] = "刮骨疗毒：你可以弃置一张红色牌发动“背水”",
    ["stzc_guruo"] = "固若金汤",
    [":stzc_guruo"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对一名角色使用<br/><b>效果</b>：若目标角色有已废除的装备栏，则恢复其一个装备栏；否则，其改为获得1枚“护盾”。",
    ["stzc_zhancao"] = "斩草除根",
    [":stzc_zhancao"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对距离1的一名其他角色使用<br/><b>效果</b>：你废除目标角色的一个装备栏。",
    ["stzc_xietianzi"] = "挟天子以令诸侯",
    [":stzc_xietianzi"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对一名角色使用<br/><b>效果</b>：主公或装备区里有【玉玺】的角色可以弃置一张牌，令目标角色翻面。若这些角色均不如此做，你可以与主公拼点，若你赢，令目标角色翻面。",
    ["stzc_xietianzi_discard"] = "挟天子以令诸侯：你可以弃置一张牌，令目标角色翻面",
    ["stzc_xietianzi_pindian"] = "与主公拼点",
    ["stzc_shuiyan"] = "水淹七军",
    [":stzc_shuiyan"] = "锦囊牌<br/><b>时机</b>：出牌阶段，对所有其他角色使用<br/><b>效果</b>：目标角色选择一项：1.弃置X张装备牌（X为其装备区里的牌数且至少为1）；2.失去1点体力。",
    ["stzc_shuiyan_discard"] = "弃置所有装备牌",
    ["stzc_shuiyan_losehp"] = "失去1点体力",
    ["stzc_fanke"] = "反客为主",
    [":stzc_fanke"] = "锦囊牌<br/><b>时机</b>：当一名角色使用普通【杀】或普通锦囊牌指定另一名角色为唯一目标时，对此牌使用<br/><b>效果</b>：取消此牌的效果，视为原目标角色对原使用者使用此牌（无距离等检测）。此过程中可以再次被反客为主反转。",
    ["stzc_fanke_ask"] = "%src 对 %dest 使用的牌，你可以使用【反客为主】（交换使用者与目标）",

    -- 装备牌
    ["stzc_yitianjian"] = "倚天剑",
    [":stzc_yitianjian"] = "装备牌/武器<br/><b>攻击范围</b>：2<br/><b>武器技能</b>：当你使用【杀】对目标角色造成伤害后，你可以弃置一张手牌，选择一项：1.回复1点体力；2.对其距离1以内的另一名角色造成1点伤害。",
    ["stzc_yitian_discard"] = "倚天剑：你可以弃置一张手牌",
    ["stzc_yitian_heal"] = "回复1点体力",
    ["stzc_yitian_damage"] = "对其距离1以内的另一名角色造成1点伤害",
    ["stzc_yitian_choose"] = "倚天剑：请选择受到伤害的角色",
    ["stzc_yinyueqiang"] = "银月枪",
    [":stzc_yinyueqiang"] = "装备牌/武器<br/><b>攻击范围</b>：3<br/><b>武器技能</b>：当你于其他角色的回合内首次失去牌后，你可以使用一张【杀】（无距离限制）。",
    ["stzc_yinyue_use"] = "银月枪：你可以使用一张无距离限制的【杀】",
    ["stzc_yinyue_target"] = "银月枪：请选择【杀】的目标",
    ["stzc_zheji"] = "折戟",
    [":stzc_zheji"] = "装备牌/武器<br/><b>可赠予</b><br/><b>攻击范围</b>：0<br/>这是一把坏掉的武器……",
    ["stzc_taiping"] = "太平要术",
    [":stzc_taiping"] = "装备牌/防具<br/><b>防具技能</b>：锁定技，防止你受到的属性伤害；你的手牌上限+1。",
    ["stzc_huxinjing"] = "护心镜",
    [":stzc_huxinjing"] = "装备牌/防具<br/><b>可赠予</b><br/><b>防具技能</b>：当你受到致命伤害时，你可以将装备区里的此牌置入弃牌堆，然后防止此伤害。",
    ["stzc_nvzhuang"] = "女装",
    [":stzc_nvzhuang"] = "装备牌/防具<br/><b>可赠予</b><br/><b>防具技能</b>：锁定技，若你是男性角色，当你成为【杀】的目标后，你进行判定：若结果为黑色，此【杀】伤害+1；若此【杀】的伤害被转化为体力流失，则改为流失体力+1。",
    ["stzc_numa"] = "驽马",
    [":stzc_numa"] = "装备牌/进攻坐骑（-1）<br/><b>可赠予</b><br/><b>坐骑技能</b>：锁定技，其他角色计算与你的距离视为1。",
    ["stzc_zhaoye"] = "照夜玉狮子",
    [":stzc_zhaoye"] = "装备牌/防御坐骑（+1）",
    ["wooden_ox"] = "木牛流马",
    ["stzc_yuxi"] = "玉玺",
    [":stzc_yuxi"] = "装备牌/宝物<br/><b>宝物技能</b>：锁定技，准备阶段，你摸一张牌；你能发动你武将牌上的主公技。",

    -- 新概念
    ["hudun"] = "护盾",
    ["stzc_hudun"] = "护盾",
    [":stzc_hudun"] = "当一名有“护盾”的角色受到伤害时，其可以弃一枚“护盾”，防止此伤害。",
    ["#GetHudun"] = "%from 获得 %arg 枚“护盾”",
    ["#LoseHudun"] = "%from 弃置一枚“护盾”，防止了此伤害",
    ["present_card"] = "赠予",
    [":present_card"] = "此牌可赠予",
    ["stzc_zhengyu"] = "赠予",
    [":stzc_zhengyu"] = "出牌阶段，你可以将一张带有“赠”标识的手牌以正面向上的方式交给一名其他角色；若此牌为装备牌，则置入其装备区并替换已有装备。",
    ["stzc_zhengyuCard"] = "赠予",
    ["stzc_equip_area_0"] = "武器栏",
    ["stzc_equip_area_1"] = "防具栏",
    ["stzc_equip_area_2"] = "+1坐骑栏",
    ["stzc_equip_area_3"] = "-1坐骑栏",
    ["stzc_equip_area_4"] = "宝物栏",

    -- 新身份：枭雄
    ["stzc_tyrant_reveal"] = "亮出身份",
    [":stzc_tyrant_reveal"] = "出牌阶段，你可以亮出身份牌。若如此做，你加1点体力上限并回复1点体力，然后你获得发动你武将牌上的主公技的能力。",
    ["stzc_tyrant_revealCard"] = "亮出身份",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
stzc_keepalive = {
    zhengyu_card, zhengyu_skill, zhengyu_trigger, li_yjgift_draw_trigger,
    huan_trigger, ying_trigger, cao_trigger, fanke_trigger,
    yitian_skill, yinyue_skill, taiping_skill, taiping_max,
    huxin_skill, nvzhuang_skill, yuxi_skill, numa_skill,
    li, shezhan, guagu, guruo, zhancao, xietianzi, shuiyan, fanke,
    yitianjian, yinyueqiang, zheji, taiping, huxinjing, nvzhuang,
    numa, zhaoye, yuxi,
    tyrant_reveal_card, tyrant_reveal_skill, tyrant_rule_trigger,
    hudun_rule,
}

return {sitianzicheng}
