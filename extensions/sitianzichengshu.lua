-- 司天紫成·注略篇 蜀将扩展（全部30将）
-- 依据：司天紫成mod_docs/蜀将文档.docx；对照表：蜀将技能对照.md
-- 说明：与引擎符合的技能直接复用原 ID；改版/新技能以 stzc_zlp_ 前缀自写。

local sitianzicheng_shu = sgs.Package("sitianzicheng_shu", sgs.Package_GeneralPack)

----------------------------------------------------------------------
-- 本地工具
----------------------------------------------------------------------

-- 场上存活角色中的势力数（种类数）
local function alive_kingdom_count(player)
    local seen, n = {}, 0
    for _, p in sgs.qlist(player:getAliveSiblings(true)) do
        local k = p:getKingdom()
        if not seen[k] then seen[k] = true; n = n + 1 end
    end
    return n
end

local function can_discard_any(player)
    return player and player:canDiscard(player, "he")
end

----------------------------------------------------------------------
-- 自写技能实现
----------------------------------------------------------------------

-- 通用：铁骑/烈弓的「不能使用【闪】响应此【杀】」
-- 实现：ProhibitSkill 无法拦截【闪】响应（引擎只对选目标/CardEffected 调用 ProhibitSkill，
--       【闪】响应走独立的 JinkEffect 事件），改为对目标设置 use/response 的 jink 牌限制，
--       并在【杀】结算结束（CardFinished）时统一清除限制与烈弓“乘势”标记
stzc_zlp_slash_clear = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_slash_clear",
    global = true,
    events = {sgs.CardFinished},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then return false end
        for _, to in sgs.qlist(use.to) do
            if to:getMark("stzc_zlp_tieji_noflash-Clear") > 0 then
                room:setPlayerMark(to, "stzc_zlp_tieji_noflash-Clear", 0)
                room:removePlayerCardLimitation(to, "use,response", "jink")
            end
            if to:getMark("stzc_zlp_liegong_noflash-Clear") > 0 then
                room:setPlayerMark(to, "stzc_zlp_liegong_noflash-Clear", 0)
                room:removePlayerCardLimitation(to, "use,response", "jink")
            end
            if to:hasFlag("stzc_zlp_liegong_dmg") then
                to:setFlags("-stzc_zlp_liegong_dmg")
            end
        end
        return false
    end,
})

-- 铁骑：封印技能（含锁定技）的无效化技能，按目标身上的标记生效
stzc_zlp_tieji_invalid = sgs.CreateInvaliditySkill({
    name = "#stzc_zlp_tieji_invalid",
    skill_valid = function(self, player, skill)
        if player:getMark("stzc_zlp_tieji_seal-Clear") <= 0 then return true end
        if skill:objectName():find("stzc_zlp_tieji") then return true end
        return false
    end,
})

-- 烈弓：乘势伤害 +1 的伤害结算
stzc_zlp_liegong_damage = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_liegong_damage",
    global = true,
    events = {sgs.DamageInflicted},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasFlag("stzc_zlp_liegong_dmg")
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.from or not damage.from:hasSkill("stzc_zlp_liegong") then return false end
        if not damage.card or not damage.card:isKindOf("Slash") then return false end
        if damage.to:objectName() ~= player:objectName() then return false end
        player:setFlags("-stzc_zlp_liegong_dmg")
        room:sendCompulsoryTriggerLog(damage.from, "stzc_zlp_liegong")
        damage.damage = damage.damage + 1
        data:setValue(damage)
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀003 万军夺气 张飞
----------------------------------------------------------------------

-- 咆哮：锁定技，你使用【杀】无次数限制；当你于回合内使用第二张【杀】时，你摸一张牌。
stzc_zlp_paoxiao_slash = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_paoxiao_slash",
    pattern = "Slash",
    residue_func = function(self, from, card, to)
        if from:hasSkill("stzc_zlp_paoxiao") then return 1000 end
        return 0
    end,
})

stzc_zlp_paoxiao = sgs.CreateTriggerSkill({
    name = "stzc_zlp_paoxiao",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.CardUsed},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.from or use.from:objectName() ~= player:objectName() then return false end
        if not use.card:isKindOf("Slash") then return false end
        -- "回合内"仅限自己回合的活跃阶段，回合外（如借刀）使用的【杀】不计数
        if player:getPhase() == sgs.Player_NotActive then return false end
        room:addPlayerMark(player, "stzc_zlp_paoxiao_cnt-Clear", 1)
        if player:getMark("stzc_zlp_paoxiao_cnt-Clear") == 2 then
            room:sendCompulsoryTriggerLog(player, self:objectName())
            player:drawCards(1, self:objectName())
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀004 云霄一羽 诸葛亮
----------------------------------------------------------------------

-- 观星：准备阶段，你可以观看牌堆顶X张牌（X为角色数且至多为5至少为3），
--       将其中任意张牌以任意顺序置于牌堆顶，其余的牌以任意顺序置于牌堆底。
stzc_zlp_guanxing = sgs.CreateTriggerSkill({
    name = "stzc_zlp_guanxing",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local x = math.min(5, math.max(3, room:getAlivePlayers():length()))
        room:askForGuanxing(player, room:getNCards(x))
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀005 神击将胆 赵云
----------------------------------------------------------------------

-- 救主：当一名其他角色处于濒死状态时，若你的体力值大于1，
--       你可以弃置一张牌并失去1点体力，然后令该角色回复1点体力。
stzc_zlp_jiuzhu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jiuzhu",
    global = true,
    events = {sgs.Dying},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local dying = data:toDying()
        local victim = dying.who
        if not victim or victim:isDead() then return false end
        for _, savior in sgs.qlist(room:getAlivePlayers()) do
            if savior:hasSkill(self:objectName()) and savior:objectName() ~= victim:objectName()
                and savior:getHp() > 1 and savior:canDiscard(savior, "he") then
                if room:askForSkillInvoke(savior, self:objectName(), data) then
                    room:askForDiscard(savior, self:objectName(), 1, 1, false, true)
                    room:loseHp(savior, 1, true, savior, self:objectName())
                    if savior:isAlive() and not victim:isDead() then
                        room:recover(victim, sgs.RecoverStruct(savior, nil, 1, self:objectName()))
                    end
                    return victim:getHp() > 0
                end
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀006 锦狮飏虓 马超
----------------------------------------------------------------------

-- 铁骑：当你使用【杀】指定一名目标角色后，你可以令其本回合内技能无效（含锁定技），
--       然后你进行判定：除非该角色弃置一张与判定结果花色相同的牌，
--       否则其不能使用【闪】抵消此【杀】。
stzc_zlp_tieji = sgs.CreateTriggerSkill({
    name = "stzc_zlp_tieji",
    events = {sgs.TargetSpecified},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasSkill(self:objectName())
    end,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then return false end
        for _, p in sgs.qlist(use.to) do
            if not player:isAlive() then break end
            if room:askForSkillInvoke(player, self:objectName(), data) then
                room:addPlayerMark(p, "stzc_zlp_tieji_seal-Clear", 1)
                local judge = sgs.JudgeStruct()
                judge.pattern = "."
                judge.reason = self:objectName()
                judge.who = player
                room:judge(judge)
                local suit = judge.card:getSuitString()
                local discarded = room:askForCard(p, ".|" .. suit, "@stzc_zlp_tieji_discard",
                    data, sgs.Card_MethodDiscard)
                if not discarded then
                    room:setPlayerCardLimitation(p, "use,response", "jink", false)
                    room:addPlayerMark(p, "stzc_zlp_tieji_noflash-Clear", 1)
                    local log = sgs.LogMessage()
                    log.type = "#NoJink"
                    log.from = p
                    room:sendLog(log)
                end
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀007 心纳璇玑 黄月英
----------------------------------------------------------------------

-- 集智：当你使用一张非转化且非虚拟的锦囊牌时，你可以摸一张牌。
stzc_zlp_jizhi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jizhi",
    events = {sgs.CardUsed},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.from or use.from:objectName() ~= player:objectName() then return false end
        if not use.card:isKindOf("TrickCard") then return false end
        if use.card:isVirtualCard() or use.card:getSkillName() ~= "" then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:drawCards(1, self:objectName())
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀008 神弓定军 黄忠
----------------------------------------------------------------------

-- 烈弓：当你于出牌阶段内使用【杀】指定目标后，若其满足以下任意一项，
--       你可以令其不能使用【闪】响应此【杀】：
--       1.其手牌数不小于你的体力值；2.其手牌数不大于你的攻击范围。
--       乘势：满足全部分支条件时，此【杀】对其造成的伤害+1（与强命整体发动）。
stzc_zlp_liegong = sgs.CreateTriggerSkill({
    name = "stzc_zlp_liegong",
    events = {sgs.TargetSpecified},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasSkill(self:objectName())
    end,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then return false end
        if use.from:getPhase() ~= sgs.Player_Play then return false end
        for _, p in sgs.qlist(use.to) do
            local c1 = p:getHandcardNum() >= player:getHp()
            local c2 = p:getHandcardNum() <= player:getAttackRange()
            if (c1 or c2) and room:askForSkillInvoke(player, self:objectName(), data) then
                room:setPlayerCardLimitation(p, "use,response", "jink", false)
                room:addPlayerMark(p, "stzc_zlp_liegong_noflash-Clear", 1)
                local log = sgs.LogMessage()
                log.type = "#NoJink"
                log.from = p
                room:sendLog(log)
                if c1 and c2 then
                    p:setFlags("stzc_zlp_liegong_dmg")
                end
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀010 傲凤翔天 庞统
----------------------------------------------------------------------

-- 连环：你可以将一张梅花手牌当【铁索连环】使用或重铸；
--       你使用【铁索连环】可以额外选择一个目标。
stzc_zlp_lianhuan = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_lianhuan",
    view_filter = function(self, to_select)
        return to_select:getSuit() == sgs.Card_Club and (not sgs.Self or not sgs.Self:isJilei(to_select))
    end,
    view_as = function(self, card)
        local c = sgs.Sanguosha:cloneCard("iron_chain", card:getSuit(), card:getNumber())
        if not c then return nil end
        c:addSubcard(card)
        c:setSkillName(self:objectName())
        return c
    end,
    enabled_at_play = function(self, player)
        return true
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == "iron_chain"
    end,
})

stzc_zlp_lianhuan_extra = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_lianhuan_extra",
    pattern = "IronChain",
    extra_target_func = function(self, from, card)
        if from:hasSkill("stzc_zlp_lianhuan") then return 1 end
        return 0
    end,
})

----------------------------------------------------------------------
-- 蜀011 高卧苍龙 诸葛亮
----------------------------------------------------------------------

-- 火计：你可以将一张红色牌当【火攻】使用。
stzc_zlp_huoji = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_huoji",
    view_filter = function(self, to_select)
        return to_select:isRed() and (not sgs.Self or not sgs.Self:isJilei(to_select))
    end,
    view_as = function(self, card)
        local c = sgs.Sanguosha:cloneCard("fire_attack", card:getSuit(), card:getNumber())
        if not c then return nil end
        c:addSubcard(card)
        c:setSkillName(self:objectName())
        return c
    end,
    enabled_at_play = function(self, player)
        return true
    end,
})

----------------------------------------------------------------------
-- 蜀011 高卧苍龙 诸葛亮（续）
----------------------------------------------------------------------

-- 看破：你可以将一张黑色牌当【无懈可击】使用。
stzc_zlp_kanpo = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_kanpo",
    view_filter = function(self, to_select)
        return to_select:isBlack() and (not sgs.Self or not sgs.Self:isJilei(to_select))
    end,
    view_as = function(self, card)
        local c = sgs.Sanguosha:cloneCard("nullification", card:getSuit(), card:getNumber())
        if not c then return nil end
        c:addSubcard(card)
        c:setSkillName(self:objectName())
        return c
    end,
    enabled_at_play = function(self, player)
        return false
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == "nullification"
    end,
    enabled_at_nullification = function(self, player)
        return true
    end,
})

----------------------------------------------------------------------
-- 蜀012 忠志难归 姜维
----------------------------------------------------------------------

-- 志继：觉醒技，准备阶段，若你没有手牌，你摸两张牌或回复1点体力，
--       然后减1点体力上限，获得“观星”（注略篇版本）。
stzc_zlp_zhiji = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zhiji",
    frequency = sgs.Skill_Wake,
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if player:getHandcardNum() > 0 then return false end
        if player:getMark(self:objectName()) > 0 then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        room:setPlayerMark(player, self:objectName(), 1)
        local choice = room:askForChoice(player, self:objectName(),
            "stzc_zlp_zhiji_draw+stzc_zlp_zhiji_recover", data)
        if choice == "stzc_zlp_zhiji_draw" then
            player:drawCards(2, self:objectName())
        else
            room:recover(player, sgs.RecoverStruct(player, nil, 1, self:objectName()))
        end
        room:loseMaxHp(player, 1, self:objectName())
        if not player:hasSkill("stzc_zlp_guanxing", true) then
            room:acquireSkill(player, "stzc_zlp_guanxing")
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀013 仁嗣德昭 刘禅
----------------------------------------------------------------------

-- 放权：若你未于出牌阶段内对其他角色使用过牌，则回合结束时，
--       你可以弃置一张手牌，令一名其他角色获得一个额外的回合。
stzc_zlp_fangquan = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fangquan",
    events = {sgs.CardUsed, sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardUsed then
            local use = data:toCardUse()
            if not use.from or use.from:objectName() ~= player:objectName() then return false end
            if player:getPhase() ~= sgs.Player_Play then return false end
            for _, to in sgs.qlist(use.to) do
                if to:objectName() ~= player:objectName() then
                    room:addPlayerMark(player, "stzc_zlp_fangquan_used-Clear", 1)
                    break
                end
            end
            return false
        end
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:getMark("stzc_zlp_fangquan_used-Clear") > 0 then return false end
        if player:getHandcardNum() < 1 then return false end
        local others = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() then others:append(p) end
        end
        if others:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local card = room:askForCard(player, ".|.|.|hand", "@stzc_zlp_fangquan",
            data, sgs.Card_MethodDiscard)
        if not card then return false end
        local to = room:askForPlayerChosen(player, others, self:objectName(),
            "stzc_zlp_fangquan_choose", false, true)
        if to then to:gainAnExtraTurn() end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀014 酋臂拢土 孟获
----------------------------------------------------------------------

-- 再起：摸牌阶段，若你已受伤，你可以改为亮出牌堆顶X张牌（X为你已损失的体力值+1），
--       回复等同于其中红桃牌数量的体力，获得其余的牌。
stzc_zlp_zaiqi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zaiqi",
    events = {sgs.DrawNCards},
    on_trigger = function(self, event, player, data, room)
        if not player:isWounded() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local x = player:getMaxHp() - player:getHp() + 1
        local ids = room:getNCards(x, false)
        room:moveCardsAtomic(sgs.CardsMoveStruct(ids, nil, sgs.Player_PlaceTable,
            sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TURNOVER, player:objectName(),
                self:objectName(), "")), true)
        room:getThread():delay()
        room:getThread():delay()
        local hearts, others = sgs.IntList(), sgs.IntList()
        for _, id in sgs.qlist(ids) do
            if sgs.Sanguosha:getCard(id):getSuit() == sgs.Card_Heart then
                hearts:append(id)
            else
                others:append(id)
            end
        end
        if hearts:length() > 0 then
            room:recover(player, sgs.RecoverStruct(player, nil, hearts:length(), self:objectName()))
            room:throwCard(sgs.DummyCard(hearts),
                sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_NATURAL_ENTER, player:objectName(),
                    self:objectName(), ""), nil)
        end
        if others:length() > 0 then
            room:obtainCard(player, sgs.DummyCard(others))
        end
        -- data 是 DrawStruct 的 QVariant，不能用整数覆盖（会令 C++ 读回默认构造的 who=nil 并崩溃）
        local draw = data:toDraw()
        draw.num = 0
        data:setValue(draw)
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀018 社稷股肱 蒋琬＆费祎
----------------------------------------------------------------------

-- 生息：弃牌阶段开始时，若你于本回合内未造成过伤害，你可以摸两张牌。
stzc_zlp_shengxi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_shengxi",
    events = {sgs.DamageCaused, sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.DamageCaused then
            local damage = data:toDamage()
            if damage.from and damage.from:objectName() == player:objectName() then
                room:addPlayerMark(player, "stzc_zlp_shengxi_dmg-Clear", 1)
            end
            return false
        end
        if player:getPhase() ~= sgs.Player_Discard then return false end
        if player:getMark("stzc_zlp_shengxi_dmg-Clear") > 0 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:drawCards(2, self:objectName())
        return false
    end,
})

-- 守成：每回合限一次，当一名角色于其回合外失去最后的手牌后，
--       你可以令其摸两张牌。
stzc_zlp_shoucheng = sgs.CreateTriggerSkill({
    name = "stzc_zlp_shoucheng",
    global = true,
    events = {sgs.CardsMoveOneTime},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local move = data:toMoveOneTime()
        if not move.from or not move.from:isAlive() then return false end
        if move.from:getPhase() ~= sgs.Player_NotActive then return false end
        if not move.from_places:contains(sgs.Player_PlaceHand) then return false end
        if move.from:getHandcardNum() ~= 0 then return false end
        local victim = move.from
        for _, owner in sgs.qlist(room:getAlivePlayers()) do
            if owner:hasSkill(self:objectName())
                and owner:getMark("stzc_zlp_shoucheng-Clear") <= 0 then
                if room:askForSkillInvoke(owner, self:objectName(), data) then
                    room:addPlayerMark(owner, "stzc_zlp_shoucheng-Clear", 1)
                    if victim:isAlive() then victim:drawCards(2, self:objectName()) end
                    break
                end
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀020 五溪蛮王 沙摩柯
----------------------------------------------------------------------

-- 蒺藜：当你于出牌阶段内使用或打出第X张牌时，你可以摸X张牌（X为你的攻击范围）。
stzc_zlp_jili = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jili",
    global = true,
    events = {sgs.CardUsed, sgs.CardResponded},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasSkill(self:objectName())
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Play then return false end
        local card
        if event == sgs.CardUsed then
            card = data:toCardUse().card
        else
            card = data:toCardResponse().m_card
        end
        if not card or card:isKindOf("SkillCard") then return false end
        local x = player:getAttackRange()
        if x < 1 then return false end
        room:addPlayerMark(player, "stzc_zlp_jili_cnt-Clear", 1)
        if player:getMark("stzc_zlp_jili_cnt-Clear") == x then
            if room:askForSkillInvoke(player, self:objectName(), data) then
                player:drawCards(x, self:objectName())
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀026 将门虎子 关兴＆张苞
----------------------------------------------------------------------

-- 父魂：你可以将两张手牌当【杀】使用或打出；
--       当你于出牌阶段内以此法造成伤害后，本回合内你视为拥有“武圣”和“咆哮”（注略篇）。
stzc_zlp_fuhun = sgs.CreateViewAsSkill({
    name = "stzc_zlp_fuhun",
    n = 2,
    view_filter = function(self, selected, to_select)
        if #selected >= 2 then return false end
        return not to_select:isEquipped() and (not sgs.Self or not sgs.Self:isJilei(to_select))
    end,
    view_as = function(self, cards)
        if #cards ~= 2 then return nil end
        local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        if not slash then return nil end
        for _, c in ipairs(cards) do slash:addSubcard(c) end
        slash:setSkillName(self:objectName())
        return slash
    end,
    enabled_at_play = function(self, player)
        return player:getHandcardNum() >= 2
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == "slash" and player:getHandcardNum() >= 2
    end,
})

stzc_zlp_fuhun_effect = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_fuhun_effect",
    global = true,
    events = {sgs.Damage},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        local source = damage.from
        if not source or not source:hasSkill("stzc_zlp_fuhun") then return false end
        if source:getPhase() ~= sgs.Player_Play then return false end
        if not damage.card or damage.card:getSkillName() ~= "stzc_zlp_fuhun" then return false end
        if source:getMark("stzc_zlp_fuhun_on-Clear") > 0 then return false end
        room:addPlayerMark(source, "stzc_zlp_fuhun_on-Clear", 1)
        if not source:hasSkill("wusheng", true) then
            room:attachSkillToPlayer(source, "wusheng")
            source:setFlags("stzc_zlp_fuhun_wusheng")
        end
        if not source:hasSkill("stzc_zlp_paoxiao", true) then
            room:attachSkillToPlayer(source, "stzc_zlp_paoxiao")
            source:setFlags("stzc_zlp_fuhun_paoxiao")
        end
        return false
    end,
})

stzc_zlp_fuhun_clear = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_fuhun_clear",
    global = true,
    events = {sgs.EventPhaseEnd},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() == sgs.Player_Finish and player:getMark("stzc_zlp_fuhun_on-Clear") > 0 then
            if player:hasFlag("stzc_zlp_fuhun_wusheng") then
                player:setFlags("-stzc_zlp_fuhun_wusheng")
                room:detachSkillFromPlayer(player, "wusheng", true, true)
            end
            if player:hasFlag("stzc_zlp_fuhun_paoxiao") then
                player:setFlags("-stzc_zlp_fuhun_paoxiao")
                room:detachSkillFromPlayer(player, "stzc_zlp_paoxiao", true, true)
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀027 常青纵沙 廖化
----------------------------------------------------------------------

-- 当先：回合开始时，你执行一个额外的出牌阶段；
--       每回合限一次，当你需要使用或打出【杀】时，你可以失去1点体力并视为使用或打出之。
--       此虚拟【杀】占用出牌阶段的使用次数，且受距离限制。
stzc_zlp_dangxian = sgs.CreateTriggerSkill({
    name = "stzc_zlp_dangxian",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_RoundStart then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        player:insertPhase(sgs.Player_Play)
        return false
    end,
})

stzc_zlp_dangxian_slash = sgs.CreateViewAsSkill({
    name = "stzc_zlp_dangxian_slash",
    n = 0,
    view_filter = function(self, selected, to_select)
        return false
    end,
    view_as = function(self, cards)
        local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        if not slash then return nil end
        slash:setSkillName("stzc_zlp_dangxian_slash")
        return slash
    end,
    enabled_at_play = function(self, player)
        return player:getHp() >= 2 and player:getMark("stzc_zlp_dangxian_slash-Clear") <= 0
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == "slash" and player:getHp() >= 2
            and player:getMark("stzc_zlp_dangxian_slash-Clear") <= 0
    end,
})

stzc_zlp_dangxian_lose = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_dangxian_lose",
    global = true,
    events = {sgs.CardUsed, sgs.CardResponded},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local card
        if event == sgs.CardUsed then
            card = data:toCardUse().card
        else
            card = data:toCardResponse().m_card
        end
        if not card or card:getSkillName() ~= "stzc_zlp_dangxian_slash" then return false end
        if player:getMark("stzc_zlp_dangxian_slash-Clear") > 0 then return false end
        room:addPlayerMark(player, "stzc_zlp_dangxian_slash-Clear", 1)
        room:loseHp(player, 1, true, player, "stzc_zlp_dangxian")
        return false
    end,
})

-- 伏枥：限定技，当你处于濒死状态时，你可以将体力回复至X点且将手牌摸至X张
--       （X为势力数），然后你翻面。
stzc_zlp_fuli = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fuli",
    frequency = sgs.Skill_Limited,
    limit_mark = "@stzc_zlp_fuli_mark",
    events = {sgs.Dying},
    on_trigger = function(self, event, player, data, room)
        local dying = data:toDying()
        if not dying.who or dying.who:objectName() ~= player:objectName() then return false end
        if player:getMark("@stzc_zlp_fuli_mark") < 1 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:removePlayerMark(player, "@stzc_zlp_fuli_mark")
        local x = alive_kingdom_count(player)
        if player:getHp() < x then
            room:recover(player, sgs.RecoverStruct(player, nil, x - player:getHp(), self:objectName()))
        end
        if player:getHandcardNum() < x then
            player:drawCards(x - player:getHandcardNum(), self:objectName())
        end
        player:turnOver()
        return true
    end,
})

----------------------------------------------------------------------
-- 蜀030 螟蛉之悲 刘封
----------------------------------------------------------------------

-- 陷嗣：准备阶段，你可以将一张牌置于武将牌上，称为“逆”，
--       然后弃置至多两名角色的各一张牌；其他角色可以将一张“逆”当【杀】对你使用。
stzc_zlp_xiansi_card = sgs.CreateSkillCard({
    name = "stzc_zlp_xiansiCard",
    target_fixed = false,
    will_throw = false,
    filter = function(self, targets, to_select, source)
        if #targets > 0 then return false, 0 end
        return to_select:hasSkill("stzc_zlp_xiansi")
            and to_select:getPile("stzc_zlp_ni"):length() > 0
            and to_select:objectName() ~= source:objectName()
            and source:canSlash(to_select), 0
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local owner = targets[1]
        if not owner or owner:getPile("stzc_zlp_ni"):isEmpty() then return end
        if not source:canSlash(owner) then return end
        local id = owner:getPile("stzc_zlp_ni"):first()
        local ni = sgs.Sanguosha:getCard(id)
        local slash = sgs.Sanguosha:cloneCard("slash", ni:getSuit(), ni:getNumber())
        if not slash then return end
        slash:setSkillName("stzc_zlp_xiansi")
        room:throwCard(id, "stzc_zlp_xiansi", owner, source)
        room:useCard(sgs.CardUseStruct(slash, source, owner))
    end,
})

stzc_zlp_xiansi_use = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_xiansi_use",
    view_as = function(self)
        return stzc_zlp_xiansi_card:clone()
    end,
    enabled_at_play = function(self, player)
        for _, p in sgs.qlist(player:getAliveSiblings(true)) do
            if p:hasSkill("stzc_zlp_xiansi") and p:getPile("stzc_zlp_ni"):length() > 0 then
                return true
            end
        end
        return false
    end,
})

stzc_zlp_xiansi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xiansi",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local id = room:askForCardChosen(player, player, "he", self:objectName(), true, sgs.Card_MethodNone)
        if id < 0 then return false end
        player:addToPile("stzc_zlp_ni", id, true)
        local candidates = room:getOtherPlayers(player)
        local chosen = room:askForPlayersChosen(player, candidates, self:objectName(),
            0, 2, "stzc_zlp_xiansi_choose", true, true)
        for _, victim in sgs.qlist(chosen) do
            if victim:isAlive() then
                local cid = room:askForCardChosen(player, victim, "he", self:objectName(),
                    true, sgs.Card_MethodDiscard)
                if cid >= 0 then
                    room:throwCard(cid, self:objectName(), victim, player)
                end
            end
        end
        return false
    end,
})

stzc_zlp_xiansi_rule = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_xiansi_rule",
    global = true,
    events = {sgs.GameStart, sgs.EventAcquireSkill},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.EventAcquireSkill and data:toString() ~= "stzc_zlp_xiansi" then return false end
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if not p:hasSkill("stzc_zlp_xiansi", true) and not p:hasSkill("stzc_zlp_xiansi_use", true) then
                room:attachSkillToPlayer(p, "stzc_zlp_xiansi_use")
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀035 采缘撷睦 夏侯氏
----------------------------------------------------------------------

-- 血祭：出牌阶段限一次，你可以弃置一张红色牌，对至多X名其他角色各造成1点伤害
--       （X为你已损失的体力值），然后这些角色各摸一张牌。
stzc_zlp_xueji_card = sgs.CreateSkillCard({
    name = "stzc_zlp_xuejiCard",
    target_fixed = false,
    will_throw = true,
    filter = function(self, targets, to_select, source)
        local x = source:getMaxHp() - source:getHp()
        return #targets < x and to_select:objectName() ~= source:objectName()
            and not source:isProhibited(to_select, self), 0
    end,
    feasible = function(self, targets)
        return #targets >= 1
    end,
    on_use = function(self, room, source, targets)
        for _, to in ipairs(targets) do
            if to:isAlive() then
                room:damage(sgs.DamageStruct(self:objectName(), source, to, 1, sgs.DamageStruct_Normal))
            end
        end
        for _, to in ipairs(targets) do
            if to:isAlive() then to:drawCards(1, self:objectName()) end
        end
    end,
})

stzc_zlp_xueji = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_xueji",
    view_filter = function(self, to_select)
        return to_select:isRed() and (not sgs.Self or not sgs.Self:isJilei(to_select))
    end,
    view_as = function(self, card)
        local sc = stzc_zlp_xueji_card:clone()
        sc:addSubcard(card)
        sc:setSkillName(self:objectName())
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_xuejiCard") >= 1 then return false end
        return player:isWounded() and can_discard_any(player)
    end,
})

----------------------------------------------------------------------
-- 蜀039 虎息登远 关银屏（甚贤部分）
----------------------------------------------------------------------

-- 甚贤：其他角色的回合结束时，若此回合内有其他角色因弃置而失去过基本牌，
--       你可以摸一张牌（每名其他角色的回合至多摸一张）。
stzc_zlp_shenxian = sgs.CreateTriggerSkill({
    name = "stzc_zlp_shenxian",
    global = true,
    events = {sgs.CardsMoveOneTime, sgs.EventPhaseEnd},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if not move.from or not move.from:isAlive() then return false end
            if (move.reason.m_reason & sgs.CardMoveReason_S_MASK_BASIC_REASON)
                ~= sgs.CardMoveReason_S_REASON_DISCARD then return false end
            if not move.from_places:contains(sgs.Player_PlaceHand) then return false end
            for _, id in sgs.qlist(move.card_ids) do
                local c = sgs.Sanguosha:getCard(id)
                if c and c:isKindOf("BasicCard") then
                    room:addPlayerMark(move.from, "stzc_zlp_shenxian_flag-Clear", 1)
                    break
                end
            end
            return false
        end
        if player:getPhase() ~= sgs.Player_Finish then return false end
        for _, owner in sgs.qlist(room:getAlivePlayers()) do
            if owner:hasSkill(self:objectName()) and owner:objectName() ~= player:objectName() then
                local found = false
                for _, p in sgs.qlist(room:getAlivePlayers()) do
                    if p:objectName() ~= owner:objectName()
                        and p:getMark("stzc_zlp_shenxian_flag-Clear") > 0 then
                        found = true
                        break
                    end
                end
                if found and room:askForSkillInvoke(owner, self:objectName(), data) then
                    owner:drawCards(1, self:objectName())
                end
                break
            end
        end
        return false
    end,
})

----------------------------------------------------------------------
-- 蜀042 雄后安嗣 张星彩
----------------------------------------------------------------------

-- 枪舞：出牌阶段限一次，你可以进行判定，然后本回合你使用点数不大于判定结果的【杀】无视距离，
--       且你使用点数不小于判定结果的【杀】无视次数。
stzc_zlp_qiangwu_card = sgs.CreateSkillCard({
    name = "stzc_zlp_qiangwuCard",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local judge = sgs.JudgeStruct()
        judge.pattern = "."
        judge.reason = "stzc_zlp_qiangwu"
        judge.who = source
        room:judge(judge)
        source:setMark("stzc_zlp_qiangwu_num-Clear", judge.card:getNumber())
    end,
})

stzc_zlp_qiangwu = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_qiangwu",
    view_as = function(self)
        return stzc_zlp_qiangwu_card:clone()
    end,
    enabled_at_play = function(self, player)
        return player:usedTimes("#stzc_zlp_qiangwuCard") < 1
    end,
})

stzc_zlp_qiangwu_mod = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_qiangwu_mod",
    pattern = "Slash",
    distance_limit_func = function(self, from, card, to)
        local num = from:getMark("stzc_zlp_qiangwu_num-Clear")
        if num > 0 and from:hasSkill("stzc_zlp_qiangwu") and card:getNumber() <= num then return 1000 end
        return 0
    end,
    residue_func = function(self, from, card, to)
        local num = from:getMark("stzc_zlp_qiangwu_num-Clear")
        if num > 0 and from:hasSkill("stzc_zlp_qiangwu") and card:getNumber() >= num then return 1000 end
        return 0
    end,
})

----------------------------------------------------------------------
-- 注册全局技能
----------------------------------------------------------------------

sitianzicheng_shu:addSkills(stzc_zlp_slash_clear)
sitianzicheng_shu:addSkills(stzc_zlp_liegong_damage)
sitianzicheng_shu:addSkills(stzc_zlp_jiuzhu)
sitianzicheng_shu:addSkills(stzc_zlp_shoucheng)
sitianzicheng_shu:addSkills(stzc_zlp_jili)
sitianzicheng_shu:addSkills(stzc_zlp_fuhun_effect)
sitianzicheng_shu:addSkills(stzc_zlp_fuhun_clear)
sitianzicheng_shu:addSkills(stzc_zlp_dangxian_lose)
sitianzicheng_shu:addSkills(stzc_zlp_xiansi_use)
sitianzicheng_shu:addSkills(stzc_zlp_xiansi_rule)
sitianzicheng_shu:addSkills(stzc_zlp_shenxian)

sitianzicheng_shu:insertRelatedSkills("stzc_zlp_paoxiao", "#stzc_zlp_paoxiao_slash")
sitianzicheng_shu:insertRelatedSkills("stzc_zlp_tieji", "#stzc_zlp_tieji_invalid")
sitianzicheng_shu:insertRelatedSkills("stzc_zlp_lianhuan", "#stzc_zlp_lianhuan_extra")
sitianzicheng_shu:insertRelatedSkills("stzc_zlp_fuhun", "#stzc_zlp_fuhun_effect")
sitianzicheng_shu:insertRelatedSkills("stzc_zlp_dangxian", "stzc_zlp_dangxian_slash")
sitianzicheng_shu:insertRelatedSkills("stzc_zlp_qiangwu", "#stzc_zlp_qiangwu_mod")
sitianzicheng_shu:insertRelatedSkills("stzc_zlp_xiansi", "stzc_zlp_xiansi_use")

----------------------------------------------------------------------
-- 武将定义
----------------------------------------------------------------------

-- 蜀001 乱世大德 刘备 4HP
stzc_zlp_liubei = sgs.General(sitianzicheng_shu, "stzc_zlp_liubei$", "shu", 4)
stzc_zlp_liubei:addSkill("rende")
stzc_zlp_liubei:addSkill("jijiang")

-- 蜀002 义薄云天 关羽 4HP
stzc_zlp_guanyu = sgs.General(sitianzicheng_shu, "stzc_zlp_guanyu", "shu", 4)
stzc_zlp_guanyu:addSkill("mashu")
stzc_zlp_guanyu:addSkill("wusheng")
stzc_zlp_guanyu:addSkill("nuzhan")

-- 蜀003 万军夺气 张飞 4HP
stzc_zlp_zhangfei = sgs.General(sitianzicheng_shu, "stzc_zlp_zhangfei", "shu", 4)
stzc_zlp_zhangfei:addSkill(stzc_zlp_paoxiao)

-- 蜀004 云霄一羽 诸葛亮 3HP
stzc_zlp_zhugeliang = sgs.General(sitianzicheng_shu, "stzc_zlp_zhugeliang", "shu", 3)
stzc_zlp_zhugeliang:addSkill(stzc_zlp_guanxing)
stzc_zlp_zhugeliang:addSkill("kongcheng")

-- 蜀005 神击将胆 赵云 4HP
stzc_zlp_zhaoyun = sgs.General(sitianzicheng_shu, "stzc_zlp_zhaoyun", "shu", 4)
stzc_zlp_zhaoyun:addSkill("longdan")
stzc_zlp_zhaoyun:addSkill("stzc_zlp_jiuzhu")

-- 蜀006 锦狮飏虓 马超 4HP
stzc_zlp_machao = sgs.General(sitianzicheng_shu, "stzc_zlp_machao", "shu", 4)
stzc_zlp_machao:addSkill("mashu")
stzc_zlp_machao:addSkill(stzc_zlp_tieji)

-- 蜀007 心纳璇玑 黄月英 3HP
stzc_zlp_huangyueying = sgs.General(sitianzicheng_shu, "stzc_zlp_huangyueying", "shu", 3, false)
stzc_zlp_huangyueying:addSkill("jiqiao")
stzc_zlp_huangyueying:addSkill(stzc_zlp_jizhi)
stzc_zlp_huangyueying:addSkill("nosqicai")

-- 蜀008 神弓定军 黄忠 4HP
stzc_zlp_huangzhong = sgs.General(sitianzicheng_shu, "stzc_zlp_huangzhong", "shu", 4)
stzc_zlp_huangzhong:addSkill(stzc_zlp_liegong)

-- 蜀009 气壮云长 魏延 4HP
stzc_zlp_weiyan = sgs.General(sitianzicheng_shu, "stzc_zlp_weiyan", "shu", 4)
stzc_zlp_weiyan:addSkill("tenyearkuanggu")

-- 蜀010 傲凤翔天 庞统 3HP
stzc_zlp_pangtong = sgs.General(sitianzicheng_shu, "stzc_zlp_pangtong", "shu", 3)
stzc_zlp_pangtong:addSkill(stzc_zlp_lianhuan)
stzc_zlp_pangtong:addSkill("niepan")

-- 蜀011 高卧苍龙 诸葛亮 3HP
stzc_zlp_zhugeliang2 = sgs.General(sitianzicheng_shu, "stzc_zlp_zhugeliang2", "shu", 3)
stzc_zlp_zhugeliang2:addSkill("bazhen")
stzc_zlp_zhugeliang2:addSkill(stzc_zlp_huoji)
stzc_zlp_zhugeliang2:addSkill(stzc_zlp_kanpo)

-- 蜀012 忠志难归 姜维 4HP
stzc_zlp_jiangwei = sgs.General(sitianzicheng_shu, "stzc_zlp_jiangwei", "shu", 4)
stzc_zlp_jiangwei:addSkill("tiaoxin")
stzc_zlp_jiangwei:addSkill(stzc_zlp_zhiji)

-- 蜀013 仁嗣德昭 刘禅 3HP
stzc_zlp_liushan = sgs.General(sitianzicheng_shu, "stzc_zlp_liushan$", "shu", 3)
stzc_zlp_liushan:addSkill("xiangle")
stzc_zlp_liushan:addSkill(stzc_zlp_fangquan)
stzc_zlp_liushan:addSkill("ruoyu")

-- 蜀014 酋臂拢土 孟获 4HP
stzc_zlp_menghuo = sgs.General(sitianzicheng_shu, "stzc_zlp_menghuo", "shu", 4)
stzc_zlp_menghuo:addSkill("huoshou")
stzc_zlp_menghuo:addSkill(stzc_zlp_zaiqi)

-- 蜀015 离炎掠疆 祝融夫人 4HP
stzc_zlp_zhurongfuren = sgs.General(sitianzicheng_shu, "stzc_zlp_zhurongfuren", "shu", 4, false)
stzc_zlp_zhurongfuren:addSkill("juxiang")
stzc_zlp_zhurongfuren:addSkill("lieren")

-- 蜀016 昭汉洁璧 甘夫人 3HP
stzc_zlp_ganfuren = sgs.General(sitianzicheng_shu, "stzc_zlp_ganfuren", "shu", 3, false)
stzc_zlp_ganfuren:addSkill("shushen")
stzc_zlp_ganfuren:addSkill("shenzhi")

-- 蜀017 侠节义胆 徐庶 3HP
stzc_zlp_xushu = sgs.General(sitianzicheng_shu, "stzc_zlp_xushu", "shu", 3)
stzc_zlp_xushu:addSkill("wuyan")
stzc_zlp_xushu:addSkill("jujian")

-- 蜀018 社稷股肱 蒋琬＆费祎 3HP
stzc_zlp_jiangwanfeiyi = sgs.General(sitianzicheng_shu, "stzc_zlp_jiangwanfeiyi", "shu", 3)
stzc_zlp_jiangwanfeiyi:addSkill(stzc_zlp_shengxi)
stzc_zlp_jiangwanfeiyi:addSkill("stzc_zlp_shoucheng")

-- 蜀019 平危诛逆 马岱 4HP
stzc_zlp_madai = sgs.General(sitianzicheng_shu, "stzc_zlp_madai", "shu", 4)
stzc_zlp_madai:addSkill("mashu")
stzc_zlp_madai:addSkill("olqianxi")

-- 蜀020 五溪蛮王 沙摩柯 4HP
stzc_zlp_shamoke = sgs.General(sitianzicheng_shu, "stzc_zlp_shamoke", "shu", 4)
stzc_zlp_shamoke:addSkill("stzc_zlp_jili")

-- 蜀022 矜才负谋 马谡 3HP
stzc_zlp_masu = sgs.General(sitianzicheng_shu, "stzc_zlp_masu", "shu", 3)
stzc_zlp_masu:addSkill("sanyao")
stzc_zlp_masu:addSkill("zhiman")

-- 蜀024 乘风化翼 法正 3HP
stzc_zlp_fazheng = sgs.General(sitianzicheng_shu, "stzc_zlp_fazheng", "shu", 3)
stzc_zlp_fazheng:addSkill("enyuan")
stzc_zlp_fazheng:addSkill("xuanhuo")

-- 蜀026 将门虎子 关兴＆张苞 4HP
stzc_zlp_guanxingzhangbao = sgs.General(sitianzicheng_shu, "stzc_zlp_guanxingzhangbao", "shu", 4)
stzc_zlp_guanxingzhangbao:addSkill(stzc_zlp_fuhun)

-- 蜀027 常青纵沙 廖化 4HP
stzc_zlp_liaohua = sgs.General(sitianzicheng_shu, "stzc_zlp_liaohua", "shu", 4)
stzc_zlp_liaohua:addSkill(stzc_zlp_dangxian)
stzc_zlp_liaohua:addSkill(stzc_zlp_fuli)

-- 蜀028 忠影武翼 关平 4HP
stzc_zlp_guanping = sgs.General(sitianzicheng_shu, "stzc_zlp_guanping", "shu", 4)
stzc_zlp_guanping:addSkill("longyin")

-- 蜀030 螟蛉之悲 刘封 4HP
stzc_zlp_liufeng = sgs.General(sitianzicheng_shu, "stzc_zlp_liufeng", "shu", 4)
stzc_zlp_liufeng:addSkill(stzc_zlp_xiansi)

-- 蜀034 天陨玦崩 刘谌 4HP
stzc_zlp_liuchen = sgs.General(sitianzicheng_shu, "stzc_zlp_liuchen", "shu", 4)
stzc_zlp_liuchen:addSkill("zhanjue")

-- 蜀035 采缘撷睦 夏侯氏 3HP
stzc_zlp_xiahoushi = sgs.General(sitianzicheng_shu, "stzc_zlp_xiahoushi", "shu", 3, false)
stzc_zlp_xiahoushi:addSkill("qiaoshi")
stzc_zlp_xiahoushi:addSkill("yjyanyu")

-- 蜀039 虎息登远 关银屏 3HP
stzc_zlp_guanyinping = sgs.General(sitianzicheng_shu, "stzc_zlp_guanyinping", "shu", 3, false)
stzc_zlp_guanyinping:addSkill(stzc_zlp_xueji)
stzc_zlp_guanyinping:addSkill("huxiao")
stzc_zlp_guanyinping:addSkill("wuji")

-- 蜀042 雄后安嗣 张星彩 3HP
stzc_zlp_zhangxingcai = sgs.General(sitianzicheng_shu, "stzc_zlp_zhangxingcai", "shu", 3, false)
stzc_zlp_zhangxingcai:addSkill("stzc_zlp_shenxian")
stzc_zlp_zhangxingcai:addSkill(stzc_zlp_qiangwu)

----------------------------------------------------------------------
-- 附加技能（辅助/目标修饰/无效化）
----------------------------------------------------------------------

stzc_zlp_zhangfei:addSkill(stzc_zlp_paoxiao_slash)
stzc_zlp_machao:addSkill(stzc_zlp_tieji_invalid)
stzc_zlp_pangtong:addSkill(stzc_zlp_lianhuan_extra)
stzc_zlp_liaohua:addSkill(stzc_zlp_dangxian_slash)
stzc_zlp_zhangxingcai:addSkill(stzc_zlp_qiangwu_mod)

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng_shu"] = "司天紫成·蜀将",

    -- 蜀001 刘备
    ["stzc_zlp_liubei"] = "刘备",
    ["#stzc_zlp_liubei"] = "乱世大德",

    -- 蜀002 关羽
    ["stzc_zlp_guanyu"] = "关羽",
    ["#stzc_zlp_guanyu"] = "义薄云天",

    -- 蜀003 张飞
    ["stzc_zlp_zhangfei"] = "张飞",
    ["#stzc_zlp_zhangfei"] = "万军夺气",
    ["stzc_zlp_paoxiao"] = "咆哮",
    [":stzc_zlp_paoxiao"] = "锁定技，你使用【杀】无次数限制；当你于回合内使用第二张【杀】时，你摸一张牌。",

    -- 蜀004 诸葛亮
    ["stzc_zlp_zhugeliang"] = "诸葛亮",
    ["#stzc_zlp_zhugeliang"] = "云霄一羽",
    ["stzc_zlp_guanxing"] = "观星",
    [":stzc_zlp_guanxing"] = "准备阶段，你可以观看牌堆顶X张牌（X为角色数且至多为5至少为3），将其中任意张牌以任意顺序置于牌堆顶，其余的牌以任意顺序置于牌堆底。",

    -- 蜀005 赵云
    ["stzc_zlp_zhaoyun"] = "赵云",
    ["#stzc_zlp_zhaoyun"] = "神击将胆",
    ["stzc_zlp_jiuzhu"] = "救主",
    [":stzc_zlp_jiuzhu"] = "当一名其他角色处于濒死状态时，若你的体力值大于1，你可以弃置一张牌并失去1点体力，然后令该角色回复1点体力。",

    -- 蜀006 马超
    ["stzc_zlp_machao"] = "马超",
    ["#stzc_zlp_machao"] = "锦狮飏虓",
    ["stzc_zlp_tieji"] = "铁骑",
    [":stzc_zlp_tieji"] = "当你使用【杀】指定一名目标角色后，你可以令其本回合内技能无效，然后你进行判定：除非该角色弃置一张与判定结果花色相同的牌，否则其不能使用【闪】抵消此【杀】。",

    -- 蜀007 黄月英
    ["stzc_zlp_huangyueying"] = "黄月英",
    ["#stzc_zlp_huangyueying"] = "心纳璇玑",
    ["stzc_zlp_jizhi"] = "集智",
    [":stzc_zlp_jizhi"] = "当你使用一张非转化且非虚拟的锦囊牌时，你可以摸一张牌。",

    -- 蜀008 黄忠
    ["stzc_zlp_huangzhong"] = "黄忠",
    ["#stzc_zlp_huangzhong"] = "神弓定军",
    ["stzc_zlp_liegong"] = "烈弓",
    [":stzc_zlp_liegong"] = "当你于出牌阶段内使用【杀】指定目标后，若其满足以下任意一项，你可以令其不能使用【闪】响应此【杀】：1.其手牌数不小于你的体力值；2.其手牌数不大于你的攻击范围。乘势：此【杀】对其造成的伤害+1。",

    -- 蜀009 魏延
    ["stzc_zlp_weiyan"] = "魏延",
    ["#stzc_zlp_weiyan"] = "气壮云长",

    -- 蜀010 庞统
    ["stzc_zlp_pangtong"] = "庞统",
    ["#stzc_zlp_pangtong"] = "傲凤翔天",
    ["stzc_zlp_lianhuan"] = "连环",
    [":stzc_zlp_lianhuan"] = "你可以将一张梅花手牌当【铁索连环】使用或重铸；你使用【铁索连环】可以额外选择一个目标。",

    -- 蜀011 诸葛亮
    ["stzc_zlp_zhugeliang2"] = "诸葛亮",
    ["#stzc_zlp_zhugeliang2"] = "高卧苍龙",
    ["stzc_zlp_huoji"] = "火计",
    [":stzc_zlp_huoji"] = "你可以将一张红色牌当【火攻】使用。",
    ["stzc_zlp_kanpo"] = "看破",
    [":stzc_zlp_kanpo"] = "你可以将一张黑色牌当【无懈可击】使用。",

    -- 蜀012 姜维
    ["stzc_zlp_jiangwei"] = "姜维",
    ["#stzc_zlp_jiangwei"] = "忠志难归",
    ["stzc_zlp_zhiji"] = "志继",
    [":stzc_zlp_zhiji"] = "觉醒技，准备阶段，若你没有手牌，你摸两张牌或回复1点体力，然后减1点体力上限，获得“观星”。",

    -- 蜀013 刘禅
    ["stzc_zlp_liushan"] = "刘禅",
    ["#stzc_zlp_liushan"] = "仁嗣德昭",
    ["stzc_zlp_fangquan"] = "放权",
    [":stzc_zlp_fangquan"] = "若你未于出牌阶段内对其他角色使用过牌，则回合结束时，你可以弃置一张手牌，令一名其他角色获得一个额外的回合。",

    -- 蜀014 孟获
    ["stzc_zlp_menghuo"] = "孟获",
    ["#stzc_zlp_menghuo"] = "酋臂拢土",
    ["stzc_zlp_zaiqi"] = "再起",
    [":stzc_zlp_zaiqi"] = "摸牌阶段，若你已受伤，你可以改为亮出牌堆顶X张牌（X为你已损失的体力值+1），回复等同于其中红桃牌数量的体力，获得其余的牌。",

    -- 蜀015 祝融夫人
    ["stzc_zlp_zhurongfuren"] = "祝融夫人",
    ["#stzc_zlp_zhurongfuren"] = "离炎掠疆",

    -- 蜀016 甘夫人
    ["stzc_zlp_ganfuren"] = "甘夫人",
    ["#stzc_zlp_ganfuren"] = "昭汉洁璧",

    -- 蜀017 徐庶
    ["stzc_zlp_xushu"] = "徐庶",
    ["#stzc_zlp_xushu"] = "侠节义胆",

    -- 蜀018 蒋琬＆费祎
    ["stzc_zlp_jiangwanfeiyi"] = "蒋琬＆费祎",
    ["#stzc_zlp_jiangwanfeiyi"] = "社稷股肱",
    ["stzc_zlp_shengxi"] = "生息",
    [":stzc_zlp_shengxi"] = "弃牌阶段开始时，若你于本回合内未造成过伤害，你可以摸两张牌。",
    ["stzc_zlp_shoucheng"] = "守成",
    [":stzc_zlp_shoucheng"] = "每回合限一次，当一名角色于其回合外失去最后的手牌后，你可以令其摸两张牌。",

    -- 蜀019 马岱
    ["stzc_zlp_madai"] = "马岱",
    ["#stzc_zlp_madai"] = "平危诛逆",

    -- 蜀020 沙摩柯
    ["stzc_zlp_shamoke"] = "沙摩柯",
    ["#stzc_zlp_shamoke"] = "五溪蛮王",
    ["stzc_zlp_jili"] = "蒺藜",
    [":stzc_zlp_jili"] = "当你于出牌阶段内使用或打出第X张牌时，你可以摸X张牌（X为你的攻击范围）。",

    -- 蜀022 马谡
    ["stzc_zlp_masu"] = "马谡",
    ["#stzc_zlp_masu"] = "矜才负谋",

    -- 蜀024 法正
    ["stzc_zlp_fazheng"] = "法正",
    ["#stzc_zlp_fazheng"] = "乘风化翼",

    -- 蜀026 关兴＆张苞
    ["stzc_zlp_guanxingzhangbao"] = "关兴＆张苞",
    ["#stzc_zlp_guanxingzhangbao"] = "将门虎子",
    ["stzc_zlp_fuhun"] = "父魂",
    [":stzc_zlp_fuhun"] = "你可以将两张手牌当【杀】使用或打出；当你于出牌阶段内以此法造成伤害后，本回合内你视为拥有“武圣”和“咆哮”。",

    -- 蜀027 廖化
    ["stzc_zlp_liaohua"] = "廖化",
    ["#stzc_zlp_liaohua"] = "常青纵沙",
    ["stzc_zlp_dangxian"] = "当先",
    [":stzc_zlp_dangxian"] = "回合开始时，你执行一个额外的出牌阶段；每回合限一次，当你需要使用或打出【杀】时，你可以失去1点体力并视为使用或打出之。",
    ["stzc_zlp_fuli"] = "伏枥",
    [":stzc_zlp_fuli"] = "限定技，当你处于濒死状态时，你可以将体力回复至X点且将手牌摸至X张（X为势力数），然后你翻面。",
    ["stzc_zlp_dangxian_slash"] = "当先",
    [":stzc_zlp_dangxian_slash"] = "每回合限一次，当你需要使用或打出【杀】时，你可以失去1点体力，视为使用或打出之。",

    -- 蜀028 关平
    ["stzc_zlp_guanping"] = "关平",
    ["#stzc_zlp_guanping"] = "忠影武翼",

    -- 蜀030 刘封
    ["stzc_zlp_liufeng"] = "刘封",
    ["#stzc_zlp_liufeng"] = "螟蛉之悲",
    ["stzc_zlp_xiansi"] = "陷嗣",
    [":stzc_zlp_xiansi"] = "准备阶段，你可以将一张牌置于武将牌上，称为“逆”，然后弃置至多两名角色的各一张牌；其他角色可以将一张“逆”当【杀】对你使用。",
    ["stzc_zlp_xiansi_use"] = "陷嗣",
    [":stzc_zlp_xiansi_use"] = "你可以将刘封武将牌上的一张“逆”当【杀】对其使用。",

    -- 蜀034 刘谌
    ["stzc_zlp_liuchen"] = "刘谌",
    ["#stzc_zlp_liuchen"] = "天陨玦崩",

    -- 蜀035 夏侯氏
    ["stzc_zlp_xiahoushi"] = "夏侯氏",
    ["#stzc_zlp_xiahoushi"] = "采缘撷睦",

    -- 蜀039 关银屏
    ["stzc_zlp_guanyinping"] = "关银屏",
    ["#stzc_zlp_guanyinping"] = "虎息登远",
    ["stzc_zlp_xueji"] = "血祭",
    [":stzc_zlp_xueji"] = "出牌阶段限一次，你可以弃置一张红色牌，对至多X名其他角色各造成1点伤害（X为你已损失的体力值），然后这些角色各摸一张牌。",

    -- 蜀042 张星彩
    ["stzc_zlp_zhangxingcai"] = "张星彩",
    ["#stzc_zlp_zhangxingcai"] = "雄后安嗣",
    ["stzc_zlp_shenxian"] = "甚贤",
    [":stzc_zlp_shenxian"] = "其他角色的回合结束时，若此回合内有其他角色因弃置而失去过基本牌，你可以摸一张牌。",
    ["stzc_zlp_qiangwu"] = "枪舞",
    [":stzc_zlp_qiangwu"] = "出牌阶段限一次，你可以进行判定，然后本回合你使用点数不大于判定结果的【杀】无视距离，且你使用点数不小于判定结果的【杀】无视次数。",

    -- 交互提示与技能卡
    ["stzc_zlp_zhiji_draw"] = "摸两张牌",
    ["stzc_zlp_zhiji_recover"] = "回复1点体力",
    ["@stzc_zlp_tieji_discard"] = "铁骑：请弃置一张与判定牌花色相同的牌，否则不能使用【闪】响应此【杀】",
    ["@stzc_zlp_fangquan"] = "放权：请弃置一张手牌",
    ["stzc_zlp_fangquan_choose"] = "放权：请选择一名角色，令其获得一个额外的回合",
    ["stzc_zlp_xiansi_choose"] = "陷嗣：请选择至多两名角色，弃置其各一张牌",
    ["stzc_zlp_xiansiCard"] = "陷嗣",
    ["stzc_zlp_xuejiCard"] = "血祭",
    ["stzc_zlp_qiangwuCard"] = "枪舞",
    ["@stzc_zlp_fuli_mark"] = "伏枥",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收
stzc_zlp_keepalive = {
    stzc_zlp_slash_clear, stzc_zlp_tieji_invalid, stzc_zlp_liegong_damage,
    stzc_zlp_paoxiao, stzc_zlp_paoxiao_slash,
    stzc_zlp_guanxing, stzc_zlp_jiuzhu, stzc_zlp_tieji, stzc_zlp_jizhi, stzc_zlp_liegong,
    stzc_zlp_lianhuan, stzc_zlp_lianhuan_extra, stzc_zlp_huoji, stzc_zlp_kanpo,
    stzc_zlp_zhiji, stzc_zlp_fangquan, stzc_zlp_zaiqi, stzc_zlp_shengxi, stzc_zlp_shoucheng,
    stzc_zlp_jili,
    stzc_zlp_fuhun, stzc_zlp_fuhun_effect, stzc_zlp_fuhun_clear,
    stzc_zlp_dangxian, stzc_zlp_dangxian_slash, stzc_zlp_dangxian_lose, stzc_zlp_fuli,
    stzc_zlp_xiansi_card, stzc_zlp_xiansi_use, stzc_zlp_xiansi, stzc_zlp_xiansi_rule,
    stzc_zlp_xueji_card, stzc_zlp_xueji,
    stzc_zlp_shenxian, stzc_zlp_qiangwu_card, stzc_zlp_qiangwu, stzc_zlp_qiangwu_mod,
}

return {sitianzicheng_shu}
