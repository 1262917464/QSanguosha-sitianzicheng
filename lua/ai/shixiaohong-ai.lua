-- ==================== 施小红扩展包 AI ====================
-- 覆盖小A、小施、小红三个武将
-- 兼容单将/双将模式，所有 handCards():first() 访问前均做空表检查

-- ==================== 小A 技能 AI ====================

-- 血溢：AI 出牌阶段主动使用（通过 ai_fill_skill 挂钩）
sgs.ai_fill_skill.huasheng = function(self, inclusive)
    if self.player:getMark("huasheng_count") >= 3 then return nil end
    if self.player:getMark("huasheng_used_this_round") > 0 then return nil end
    if self.player:isKongcheng() then return nil end

    -- 判断是否真有必要发动（自己或队友受伤严重）
    local need_heal = false
    if self.player:isWounded() and (self:isWeak() or self.player:getLostHp() >= 2) then
        need_heal = true
    end
    if not need_heal then
        for _, friend in ipairs(self.friends) do
            if friend:isWounded() and self:isWeak(friend) then
                need_heal = true
                break
            end
        end
    end
    if not need_heal then return nil end

    -- 选价值最低的手牌作为消耗
    local handcards = sgs.QList2Table(self.player:getHandcards())
    if #handcards == 0 then return nil end
    self:sortByKeepValue(handcards)
    return sgs.Card_Parse("@HuashengCard=" .. handcards[1]:getEffectiveId())
end

-- 血溢：技能卡的使用函数（决定目标）
sgs.ai_skill_use_func["#HuashengCard"] = function(card, use, self)
    if self.player:isKongcheng() then return end

    local target = nil
    -- 优先给受伤的弱队友
    local wounded_friends = {}
    for _, friend in ipairs(self.friends) do
        if friend:isWounded() and friend ~= self.player then
            table.insert(wounded_friends, friend)
        end
    end
    if #wounded_friends > 0 then
        self:sort(wounded_friends, "hp")
        target = wounded_friends[1]
    end
    -- 否则给自己（如果受伤）
    if not target and self.player:isWounded() then
        target = self.player
    end
    if target then
        use.card = card
        use.to:append(target)
    end
end

-- 血溢：响应濒死时的出牌（当作桃使用）
sgs.ai_skill_cardask.huasheng = function(self, data, pattern, target)
    local player = self.player
    if player:getMark("huasheng_count") >= 3 then return "." end
    if player:getMark("huasheng_used_this_round") > 0 then return "." end
    if not target or target:isDead() then return "." end
    -- 只救自己或友方
    if target ~= player and not self:isFriend(target) then return "." end
    -- 有真桃优先用真桃
    if self:getCard("Peach") then return "." end
    -- 只在关键目标濒死时才用血溢替代
    local worth = (target == player) or isLord(target) or self:isWeak(target)
    if not worth then return "." end
    -- 安全取第一张手牌
    local handcards = player:handCards()
    if handcards:isEmpty() then return "." end
    local cards = sgs.QList2Table(handcards)
    self:sortByKeepValue(cards)
    if #cards == 0 then return "." end
    return "@HuashengCard=" .. cards[1]:getEffectiveId()
end

-- 血溢：选牌丢弃（AI 需要消耗一张手牌时）
sgs.ai_skill_cardchosen.huasheng = function(self, who, flags)
    local cards = sgs.QList2Table(who:getHandcards())
    if #cards == 0 then return -1 end
    self:sortByKeepValue(cards)
    return cards[1]:getEffectiveId()
end

-- 血溢：使用价值 / 优先级（出牌阶段的估值）
sgs.ai_use_value["HuashengCard"] = function(self, card)
    local value = 6
    if self.player:isWounded() then value = value + 4 end
    if self:isWeak() then value = value + 6 end
    if self.player:getHandcardNum() > 3 then value = value - 2 end
    return value
end

sgs.ai_use_priority["HuashengCard"] = function(self, card)
    -- 濒死时优先级拉满
    if self.room:getCurrentDyingPlayer() then
        return 10
    end
    return 1.0
end

-- 决断：限定技，受到致命伤害或敌方重击时发动
sgs.ai_skill_invoke.aoqi = function(self, data)
    local damage = data:toDamage()
    local player = self.player

    -- 致命伤害且桃不够救 -> 必定发动
    local need_peach = damage.damage - player:getHp()
    if need_peach > 0 then
        local peach_num = self:getAllPeachNum()
        if peach_num < need_peach then
            return true
        end
    end

    -- 敌方重击
    if damage.from and self:isEnemy(damage.from) then
        if self:isWeak() then return true end
        if self:hasHeavyDamage(damage.from, damage.card, player) then return true end
    end

    -- 主公危险
    if isLord(player) and self:isWeak() then return true end

    return false
end


-- ==================== 小施 技能 AI ====================

-- 怒怨：造成伤害后，弃置目标最多2张牌
sgs.ai_skill_invoke.nuyuan = function(self, data)
    local damage = data:toDamage()
    if not damage.to or damage.to:isDead() then return false end
    if damage.to == self.player then return false end
    if not self:isEnemy(damage.to) then return false end

    -- 有威胁牌 / 手牌少 / 目标虚弱 -> 值得发动
    if self:getDangerousCard(damage.to) or self:getValuableCard(damage.to) then
        return true
    end
    if damage.to:getHandcardNum() <= 2 then return true end
    if self:isWeak(damage.to) then return true end
    return false
end

-- 怒怨：选弃牌（优先桃/闪/无懈）
sgs.ai_skill_cardchosen.nuyuan = function(self, who, flags)
    -- 优先弃手牌中的关键牌
    if who:getHandcardNum() > 0 then
        local cards = sgs.QList2Table(who:getHandcards())
        for _, c in ipairs(cards) do
            if isCard("Peach", c, who) or isCard("Jink", c, who) or isCard("Nullification", c, who) then
                return c:getEffectiveId()
            end
        end
        self:sortByKeepValue(cards)
        return cards[1]:getEffectiveId()
    end
    -- 没手牌则弃装备
    if who:getEquips():length() > 0 then
        local equips = sgs.QList2Table(who:getEquips())
        self:sortByKeepValue(equips)
        return equips[1]:getEffectiveId()
    end
    return -1
end

-- 天聪：受伤后选人拿牌
sgs.ai_skill_invoke.tiancong = function(self, data)
    local damage = data:toDamage()
    -- 敌人打你 -> 拿敌人的牌
    if damage.from and self:isEnemy(damage.from) then
        if self:isWeak() then
            -- 自身虚弱时只在敌人牌多时搏一把
            return damage.from:getHandcardNum() >= 3
        end
        return true
    end
    -- 友方打你 -> 不拿队友的牌
    if damage.from and self:isFriend(damage.from) then
        return false
    end
    -- 中立来源：需要牌且对方有牌 -> 发动
    if damage.from and damage.from:getHandcardNum() > 0 and self:getOverflow() < 0 then
        return true
    end
    return false
end

-- 天聪：选目标（优先敌人）
sgs.ai_skill_playerchosen.tiancong = function(self, targets)
    local target_list = sgs.QList2Table(targets)
    -- 优先敌人
    for _, p in ipairs(target_list) do
        if self:isEnemy(p) and p:getHandcardNum() > 0 then return p end
    end
    -- 其次手牌多的友方（前提是友方不需要留牌）
    self:sort(target_list, "handcard", true)
    for _, p in ipairs(target_list) do
        if self:isFriend(p) and not self:needKongcheng(p, true) and p:getHandcardNum() >= 2 then
            return p
        end
    end
    return nil
end

-- 天聪：选牌（优先桃/闪/无懈等高价值牌）
sgs.ai_skill_askforag.tiancong = function(self, card_ids)
    local cards = {}
    for _, id in ipairs(card_ids) do
        table.insert(cards, sgs.Sanguosha:getCard(id))
    end
    if #cards == 0 then return -1 end
    -- 优先关键牌
    for _, c in ipairs(cards) do
        if isCard("Peach", c, self.player) or isCard("Jink", c, self.player) or isCard("Nullification", c, self.player) then
            return c:getEffectiveId()
        end
    end
    -- 否则取价值最高的
    self:sortByKeepValue(cards, true)
    return cards[1]:getEffectiveId()
end

-- 麒麟：红锦囊额外目标选择
sgs.ai_skill_playerchosen.qilin = function(self, targets)
    local target_list = sgs.QList2Table(targets)
    -- 优先敌人
    for _, p in ipairs(target_list) do
        if self:isEnemy(p) then return p end
    end
    -- 其次中立的弱者
    for _, p in ipairs(target_list) do
        if not self:isFriend(p) and self:isWeak(p) then return p end
    end
    if #target_list == 0 then return nil end
    -- 最后选防御最差的
    self:sort(target_list, "defense")
    return target_list[1]
end


-- ==================== 小红 技能 AI ====================

-- 扩军（kuojun）为被动技能，无需 AI 逻辑

-- 自伤：回合开始弃判定牌、减体力上限
sgs.ai_skill_invoke.zishang = function(self, data)
    local player = self.player
    -- 体力上限已经很低，不再发动
    if player:getMaxHp() <= 2 then return false end

    -- 检查场上是否有负面判定牌（自己或友方）
    local has_bad_judge = false
    for _, p in sgs.qlist(self.room:getAlivePlayers()) do
        for _, judge in sgs.qlist(p:getJudgingArea()) do
            if judge:isKindOf("Indulgence") or judge:isKindOf("SupplyShortage") then
                if self:isFriend(p) then
                    has_bad_judge = true
                    break
                end
            end
            if judge:isKindOf("Lightning") and (p == player or self:isWeak(p)) then
                has_bad_judge = true
                break
            end
        end
        if has_bad_judge then break end
    end
    if not has_bad_judge then return false end

    -- 血量健康 -> 放心发动
    if player:getHp() > 2 then return true end
    -- 血量低但有桃保命 -> 也可发动
    if self:getCardsNum("Peach") > 0 and player:getHp() > 1 then return true end

    return false
end

-- 自伤：选择弃哪张判定牌
sgs.ai_skill_cardchosen.zishang = function(self, who, flags)
    local priority = {"Indulgence", "SupplyShortage", "Lightning"}

    -- 优先弃敌方的兵/乐/闪电
    for _, type_name in ipairs(priority) do
        for _, judge in sgs.qlist(who:getJudgingArea()) do
            if judge:isKindOf(type_name) and self:isEnemy(who) then
                return judge:getEffectiveId()
            end
        end
    end
    -- 再弃友方的（如自己或友方身上的乐/兵）
    for _, type_name in ipairs(priority) do
        for _, judge in sgs.qlist(who:getJudgingArea()) do
            if judge:isKindOf(type_name) and self:isFriend(who) then
                return judge:getEffectiveId()
            end
        end
    end
    -- 兜底：取第一张
    if who:getJudgingArea():length() > 0 then
        return who:getJudgingArea():at(0):getEffectiveId()
    end
    return -1
end

-- 自伤：AI 走 askForChoice 分支时的选择（真人客户端一般不需要，但保留兜底）
sgs.ai_skill_choice.zishang = function(self, choices, data)
    if self.player:getMaxHp() <= 2 then return "no" end
    for _, p in sgs.qlist(self.room:getAlivePlayers()) do
        if self:isFriend(p) then
            for _, judge in sgs.qlist(p:getJudgingArea()) do
                if judge:isKindOf("Indulgence") or judge:isKindOf("SupplyShortage") then
                    return "yes"
                end
                if judge:isKindOf("Lightning") and (p == self.player or self:isWeak(p)) then
                    return "yes"
                end
            end
        end
    end
    return "no"
end

-- 管教：限定技（伤害被取消时摸2）
sgs.ai_skill_invoke.guanjiao = function(self, data)
    local damage = data:toDamage()
    if not damage.to or damage.to:isDead() then return false end

    -- 敌人被取消伤害且自己虚弱/重击时，抓机会摸牌
    if damage.from and self:isEnemy(damage.from) then
        if self:isWeak() or damage.damage >= 2 then return true end
    end
    -- 自己被取消伤害且手牌溢出，摸牌收益大
    if damage.to == self.player and self:getOverflow() < 0 then
        return true
    end
    return false
end