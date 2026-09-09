-- ==================== 小A 技能 AI ====================

-- 血溢 (huasheng) 的技能卡使用：出牌阶段对自己或受伤队友使用
sgs.ai_skill_use_func["#HuashengCard"] = function(card, use, self)
    local target = nil
    -- 优先选择受伤且血量较低的队友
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
    -- 如果没有受伤队友，考虑自己是否受伤
    if not target and self.player:isWounded() then
        target = self.player
    end
    if target then
        use.card = card
        use.to:append(target)
    end
end

-- 血溢：出牌阶段是否发动回血
sgs.ai_skill_invoke.huasheng = function(self, data)
    local player = self.player
    if player:getMark("huasheng_count") >= 3 then
        return false
    end
    if player:getMark("huasheng_used_this_round") > 0 then
        return false
    end
    -- 如果自己或队友受伤严重，发动
    if player:isWounded() and self:isWeak() then
        return true
    end
    for _, friend in ipairs(self.friends) do
        if friend:isWounded() and self:isWeak(friend) then
            return true
        end
    end
    -- 如果手牌溢出，也可以发动
    if self:getOverflow() > 0 then
        return true
    end
    return false
end

-- 血溢：作为桃响应濒死
sgs.ai_skill_cardask["huasheng"] = function(self, data, pattern, target)
    local player = self.player
    if player:getMark("huasheng_count") >= 3 then
        return "."
    end
    if player:getMark("huasheng_used_this_round") > 0 then
        return "."
    end
    if not target or target:isDead() then
        return "."
    end
    -- 只救自己和友方
    if target ~= player and not self:isFriend(target) then
        return "."
    end
    -- 如果自己有真正的桃，优先用桃
    local peach = self:getCard("Peach")
    if peach then
        return "."
    end
    -- 判断是否值得救：如果是自己或主公，尽量救
    if target == player or isLord(target) then
        return "@HuashengCard=" .. self.player:handCards():first():getEffectiveId()
    end
    -- 如果是弱队友，救
    if self:isWeak(target) then
        return "@HuashengCard=" .. self.player:handCards():first():getEffectiveId()
    end
    return "."
end

-- 血溢：选择要消耗的手牌（弃掉价值最低的牌）
sgs.ai_skill_cardchosen.huasheng = function(self, who, flags)
    local cards = sgs.QList2Table(who:getHandcards())
    self:sortByKeepValue(cards)
    if #cards > 0 then
        return cards[1]:getEffectiveId()
    end
    return -1
end

-- 决断 (aoqi)：限定技，受到伤害时令伤害为0
sgs.ai_skill_invoke.aoqi = function(self, data)
    local player = self.player
    local damage = data:toDamage()
    -- 如果此伤害会致命，且手牌中桃不足以自救，必定发动
    local need_peach = damage.damage - player:getHp()
    if need_peach > 0 then
        local peach_num = self:getAllPeachNum()
        if peach_num < need_peach then
            return true
        end
    end
    -- 如果伤害来源是敌人，且自身虚弱，发动
    if damage.from and self:isEnemy(damage.from) then
        if self:isWeak() then
            return true
        end
        -- 如果伤害有加成（酒杀等），发动
        if self:hasHeavyDamage(damage.from, damage.card, player) then
            return true
        end
    end
    -- 如果自己是主公且处于危险，发动
    if isLord(player) and self:isWeak() then
        return true
    end
    return false
end

-- ==================== 小施 技能 AI ====================

-- 怒怨 (nuyuan)：造成伤害后，弃置目标最多2张牌
sgs.ai_skill_invoke.nuyuan = function(self, data)
    local damage = data:toDamage()
    if not damage.to or damage.to:isDead() then
        return false
    end
    if damage.to == self.player then
        return false
    end
    if not self:isEnemy(damage.to) then
        return false
    end
    -- 如果目标手牌/装备有威胁，发动
    if self:getDangerousCard(damage.to) or self:getValuableCard(damage.to) then
        return true
    end
    -- 如果目标手牌不多，弃牌收益大
    if damage.to:getHandcardNum() <= 2 then
        return true
    end
    -- 如果目标是虚弱状态，发动
    if self:isWeak(damage.to) then
        return true
    end
    return false
end

-- 怒怨：选择弃牌目标（已被玩家选择，此处为确定弃哪些牌）
sgs.ai_skill_cardchosen.nuyuan = function(self, who, flags)
    -- 优先弃手牌（特别是桃、闪等关键牌）
    if who:getHandcardNum() > 0 then
        local cards = sgs.QList2Table(who:getHandcards())
        -- 优先弃已知的桃、闪、无懈
        for _, c in ipairs(cards) do
            if isCard("Peach", c, who) or isCard("Jink", c, who) or isCard("Nullification", c, who) then
                return c:getEffectiveId()
            end
        end
        -- 弃价值最低的手牌
        self:sortByKeepValue(cards)
        return cards[1]:getEffectiveId()
    end
    -- 如果没有手牌，弃装备
    if who:getEquips():length() > 0 then
        local equips = sgs.QList2Table(who:getEquips())
        self:sortByKeepValue(equips)
        return equips[1]:getEffectiveId()
    end
    return -1
end

-- 天聪 (tiancong)：受伤时，选1-2名角色，各拿其最多2张手牌
sgs.ai_skill_invoke.tiancong = function(self, data)
    local damage = data:toDamage()
    -- 如果伤害来源是敌人，且自己不是太虚弱，发动拿牌
    if damage.from and self:isEnemy(damage.from) then
        if self:isWeak() then
            -- 如果敌人手牌很多，值得冒险
            if damage.from:getHandcardNum() >= 3 then
                return true
            end
            return false
        end
        return true
    end
    -- 如果伤害来源是友方，不发动（避免拿队友牌）
    if damage.from and self:isFriend(damage.from) then
        return false
    end
    -- 中立目标，如果有手牌且自己需要牌，发动
    if damage.from and damage.from:getHandcardNum() > 0 and self:getOverflow() < 0 then
        return true
    end
    return false
end

-- 天聪：选择目标（从敌人手牌多的优先）
sgs.ai_skill_playerchosen.tiancong = function(self, targets)
    local target_list = sgs.QList2Table(targets)
    -- 优先选敌人
    for _, p in ipairs(target_list) do
        if self:isEnemy(p) and p:getHandcardNum() > 0 then
            return p
        end
    end
    -- 其次选手牌多的友方（但如果友方需要手牌，则跳过）
    self:sort(target_list, "handcard", true)
    for _, p in ipairs(target_list) do
        if self:isFriend(p) and not self:needKongcheng(p, true) and p:getHandcardNum() >= 2 then
            return p
        end
    end
    return nil
end

-- 天聪：选择要拿的牌（选价值高的）
sgs.ai_skill_askforag.tiancong = function(self, card_ids)
    local cards = {}
    for _, id in ipairs(card_ids) do
        table.insert(cards, sgs.Sanguosha:getCard(id))
    end
    self:sortByKeepValue(cards, true)
    -- 优先拿桃、闪、无懈
    for _, c in ipairs(cards) do
        if isCard("Peach", c, self.player) or isCard("Jink", c, self.player) or isCard("Nullification", c, self.player) then
            return c:getEffectiveId()
        end
    end
    if #cards > 0 then
        return cards[1]:getEffectiveId()
    end
    return -1
end

-- 麒麟 (qilin)：红锦囊额外指定目标，延时锦囊无效（被动），此处只需注册额外目标选择
sgs.ai_skill_playerchosen.qilin = function(self, targets)
    local target_list = sgs.QList2Table(targets)
    -- 优先选敌人作为额外目标
    for _, p in ipairs(target_list) do
        if self:isEnemy(p) then
            return p
        end
    end
    -- 其次选中立或弱友方（如果是增益锦囊）
    for _, p in ipairs(target_list) do
        if not self:isFriend(p) and self:isWeak(p) then
            return p
        end
    end
    -- 选防御最低的
    self:sort(target_list, "defense")
    return target_list[1]
end

-- ==================== 小红 技能 AI ====================

-- 扩军 (kuojun)：受伤后体力上限+1（被动，自动触发，无需AI）

-- 自伤 (zishang)：回合开始时，弃置一张判定牌，体力上限-1
sgs.ai_skill_invoke.zishang = function(self, data)
    local player = self.player
    -- 如果体力上限已经很低（<=2），不发动
    if player:getMaxHp() <= 2 then
        return false
    end
    -- 检查场上是否有负面判定牌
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
        if has_bad_judge then
            break
        end
    end
    if not has_bad_judge then
        return false
    end
    -- 如果自己血量健康（>2）且场上确实有负面判定，发动
    if player:getHp() > 2 then
        return true
    end
    -- 如果自己血量低但有桃保命，也可发动
    if self:getCardsNum("Peach") > 0 and player:getHp() > 1 then
        return true
    end
    return false
end

-- 自伤：选择要弃置的判定牌（优先弃敌方的乐/兵）
sgs.ai_skill_cardchosen.zishang = function(self, who, flags)
    local priority = {"Indulgence", "SupplyShortage", "Lightning"}
    for _, type_name in ipairs(priority) do
        for _, judge in sgs.qlist(who:getJudgingArea()) do
            if judge:isKindOf(type_name) and self:isEnemy(who) then
                return judge:getEffectiveId()
            end
        end
    end
    -- 如果是友方的判定牌，弃乐（对自己不利的）
    for _, type_name in ipairs(priority) do
        for _, judge in sgs.qlist(who:getJudgingArea()) do
            if judge:isKindOf(type_name) and self:isFriend(who) then
                return judge:getEffectiveId()
            end
        end
    end
    -- 默认弃第一张判定牌
    if who:getJudgingArea():length() > 0 then
        return who:getJudgingArea():at(0):getEffectiveId()
    end
    return -1
end

-- 管教 (guanjiao)：限定技，伤害被取消时摸2
sgs.ai_skill_invoke.guanjiao = function(self, data)
    local damage = data:toDamage()
    if not damage.to or damage.to:isDead() then
        return false
    end
    -- 如果伤害来源是敌人且自己受伤，发动
    if damage.from and self:isEnemy(damage.from) then
        if self:isWeak() or damage.damage >= 2 then
            return true
        end
    end
    -- 如果是自己被伤害取消（如通过其他技能），且自己需要牌，发动
    if damage.to == self.player and self:getOverflow() < 0 then
        return true
    end
    return false
end

-- ==================== 使用优先级配置 ====================

sgs.ai_use_priority["HuashengCard"] = function(self, card)
    -- 濒死时高优先级，出牌阶段中等
    if self.room:getCurrentDyingPlayer() then
        return 10
    end
    return 1.0
end

sgs.ai_use_value["HuashengCard"] = function(self, card)
    local value = 6
    if self.player:isWounded() then
        value = value + 4
    end
    if self:isWeak() then
        value = value + 6
    end
    if self.player:getHandcardNum() > 3 then
        value = value - 2
    end
    return value
end

-- ==================== 血溢：AI 出牌阶段主动使用 ====================
sgs.ai_fill_skill.huasheng = function(self, inclusive)
    if self.player:getMark("huasheng_count") >= 3 then
        return nil
    end
    if self.player:getMark("huasheng_used_this_round") > 0 then
        return nil
    end
    if self.player:isKongcheng() then
        return nil
    end
    -- 判断是否有必要发动（自己或队友受伤）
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
    if not need_heal then
        return nil
    end
    -- 选择一张价值最低的手牌作为消耗
    local handcards = sgs.QList2Table(self.player:getHandcards())
    self:sortByKeepValue(handcards)
    if #handcards > 0 then
        local card = handcards[1]
        return sgs.Card_Parse("@HuashengCard=" .. card:getEffectiveId())
    end
    return nil
end
