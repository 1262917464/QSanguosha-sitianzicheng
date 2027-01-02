-- 司天紫成·注略篇 吴将扩展（全部30将，本文件含第一批6将+其余24将）
-- 依据：司天紫成mod_docs/吴将文档.docx
-- 说明：与原版逐字一致的技能直接复用引擎已有技能对象；改版/新技能以 stzc_zlp_ 前缀自写。

local sitianzicheng_wu = sgs.Package("sitianzicheng_wu", sgs.Package_GeneralPack)

----------------------------------------------------------------------
-- 本地工具
----------------------------------------------------------------------

-- 场上存活角色中的势力数（种类数）
local function alive_kingdom_count(player)
    local seen, n = {}, 0
    for _, p in sgs.qlist(player:getAliveSiblings(true)) do
        local k = p:getKingdom()
        if not seen[k] then
            seen[k] = true
            n = n + 1
        end
    end
    return n
end

-- 注略篇·护盾：见 extensions/sitianzicheng.lua 中的 stzc_hudun
local function gain_hudun(room, player, n)
    if n <= 0 or not player or player:isDead() then return end
    room:addPlayerMark(player, "@Hudun", n)
    local log = sgs.LogMessage()
    log.type = "#GetHudun"
    log.from = player
    log.arg = tostring(n)
    room:sendLog(log)
end

-- 包装任意绑定对象为 QVariant（供 setTag 等使用）
local function to_qvariant(value)
    local data = sgs.QVariant()
    data:setValue(value)
    return data
end

----------------------------------------------------------------------
-- 吴001 雄略命世 孙权 4HP
----------------------------------------------------------------------

stzc_zlp_sunquan = sgs.General(sitianzicheng_wu, "stzc_zlp_sunquan$", "wu", 4)

-- 制衡：出牌阶段限一次，你可以弃置至多X张牌（X为势力数），摸等量的牌。
stzc_zlp_zhiheng_card = sgs.CreateSkillCard({
    name = "stzc_zlp_zhihengCard",
    will_throw = true,
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local n = self:subcardsLength()
        if n > 0 and source:isAlive() then
            source:drawCards(n, "stzc_zlp_zhiheng")
        end
    end,
})

-- 视作技能筛选时拿不到玩家参数,enabled_at_play 里先记下当前玩家;
-- 若未被调用则退回 sgs.Self(无 GUI 的 -selftest 下为 nil,直接判否避免崩溃)。
local view_ctx = { player = nil }
local function current_view_player()
    local p = view_ctx.player
    if not p then p = sgs.Self end
    return p
end

stzc_zlp_zhiheng = sgs.CreateViewAsSkill({
    name = "stzc_zlp_zhiheng",
    n = 999,
    -- 响应模式：供神司马懿“极略”弃“忍”发动（与官方制衡的 @@zhiheng 同构）
    response_pattern = "@@stzc_zlp_zhiheng",
    view_filter = function(self, selected, to_select)
        local me = current_view_player()
        if not me then return false end
        if #selected >= alive_kingdom_count(me) then return false end
        return not me:isJilei(to_select)
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local sc = stzc_zlp_zhiheng_card:clone()
        for _, c in ipairs(cards) do
            sc:addSubcard(c)
        end
        sc:setSkillName("stzc_zlp_zhiheng")
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_zhihengCard") >= 1 then return false end
        if not player:canDiscard(player, "he") then return false end
        view_ctx.player = player
        return true
    end,
    enabled_at_response = function(self, player, pattern)
        if pattern ~= "@@stzc_zlp_zhiheng" then return false end
        if player:usedTimes("#stzc_zlp_zhihengCard") >= 1 then return false end
        if not player:canDiscard(player, "he") then return false end
        view_ctx.player = player
        return true
    end,
})

-- 救援：主公技，其他吴势力角色于其出牌阶段可以对你使用【桃】；
--       其他吴势力角色对处于濒死状态的你使用【桃】回复的体力+1。
stzc_zlp_jiuyuan_use_card = sgs.CreateSkillCard({
    name = "stzc_zlp_jiuyuanCard",
    target_fixed = false,
    will_throw = false,
    filter = function(self, targets, to_select, source)
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and to_select:hasLordSkill("stzc_zlp_jiuyuan")
            and to_select:isWounded()
            and not source:isProhibited(to_select, self)
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    about_to_use = function(self, room, use)
        local id = self:getSubcards():first()
        local c = sgs.Sanguosha:getCard(id)
        if c and use.to:length() == 1 then
            room:useCard(sgs.CardUseStruct(c, use.from, use.to:first()))
        end
    end,
})

stzc_zlp_jiuyuan_use = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_jiuyuan_use",
    view_filter = function(self, to_select)
        return to_select:isKindOf("Peach")
    end,
    view_as = function(self, card)
        if not card:isKindOf("Peach") then return nil end
        local sc = stzc_zlp_jiuyuan_use_card:clone()
        sc:addSubcard(card)
        sc:setSkillName("stzc_zlp_jiuyuan_use")
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:getKingdom() ~= "wu" then return false end
        local has_peach = false
        for _, c in sgs.qlist(player:getHandcards()) do
            if c:isKindOf("Peach") then
                has_peach = true
                break
            end
        end
        if not has_peach then return false end
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if p:hasLordSkill("stzc_zlp_jiuyuan") and p:isWounded() then
                return true
            end
        end
        return false
    end,
})

-- 其他吴势力角色于其出牌阶段获得“救援”的使用权（出牌阶段开始挂上、结束卸下）
stzc_zlp_jiuyuan_rule = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jiuyuan_rule",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.EventPhaseProceeding, sgs.EventPhaseEnd},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.EventPhaseProceeding then
            if player:getPhase() ~= sgs.Player_Play then return false end
            if player:getKingdom() ~= "wu" then return false end
            if player:hasSkill("stzc_zlp_jiuyuan_use", true) then return false end
            for _, p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:isAlive() and p:hasLordSkill("stzc_zlp_jiuyuan") then
                    room:attachSkillToPlayer(player, "stzc_zlp_jiuyuan_use")
                    break
                end
            end
        elseif event == sgs.EventPhaseEnd then
            if player:getPhase() == sgs.Player_Play and player:hasSkill("stzc_zlp_jiuyuan_use", true) then
                room:detachSkillFromPlayer(player, "stzc_zlp_jiuyuan_use", true, true)
            end
        end
        return false
    end,
})

stzc_zlp_jiuyuan = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jiuyuan$",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.PreHpRecover},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasLordSkill(self)
    end,
    on_trigger = function(self, event, player, data, room)
        local rec = data:toRecover()
        if not rec.card or not rec.card:isKindOf("Peach") then return false end
        if not rec.who or rec.who:objectName() == player:objectName() then return false end
        if rec.who:getKingdom() ~= "wu" then return false end
        if not player:hasFlag("Global_Dying") then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        rec.recover = rec.recover + 1
        data:setValue(rec)
        return false
    end,
})

stzc_zlp_sunquan:addSkill(stzc_zlp_zhiheng)
stzc_zlp_sunquan:addSkill(stzc_zlp_jiuyuan)

----------------------------------------------------------------------
-- 吴002 孤楫击川 甘宁 4HP
----------------------------------------------------------------------

stzc_zlp_ganning = sgs.General(sitianzicheng_wu, "stzc_zlp_ganning", "wu", 4)

-- 勇进：与官方 tenyearyongjin 行为一致（依次移动场上至多三张装备牌），直接复用。
stzc_zlp_ganning:addSkill("qixi")
stzc_zlp_ganning:addSkill("tenyearyongjin")

----------------------------------------------------------------------
-- 吴004 奋身出命 黄盖 4HP
----------------------------------------------------------------------

stzc_zlp_huanggai = sgs.General(sitianzicheng_wu, "stzc_zlp_huanggai", "wu", 4)

-- 苦肉：出牌阶段限一次，你可以弃置一张牌并失去1点体力，然后摸三张牌。
--       若如此做，本回合你可以额外使用一张【杀】。
stzc_zlp_kuru_card = sgs.CreateSkillCard({
    name = "stzc_zlp_kuruCard",
    target_fixed = true,
    will_throw = true,
    on_use = function(self, room, source, targets)
        room:loseHp(source, 1, true, source, "stzc_zlp_kuru")
        if source:isAlive() then
            source:drawCards(3, "stzc_zlp_kuru")
            room:addPlayerMark(source, "stzc_zlp_kuru_slash-Clear", 1)
        end
    end,
})

stzc_zlp_kuru = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_kuru",
    view_filter = function(self, to_select)
        local me = current_view_player()
        if not me then return false end
        return not me:isJilei(to_select)
    end,
    view_as = function(self, card)
        local sc = stzc_zlp_kuru_card:clone()
        sc:addSubcard(card)
        sc:setSkillName("stzc_zlp_kuru")
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_kuruCard") >= 1 then return false end
        view_ctx.player = player
        return true
    end,
})

stzc_zlp_kuru_slash = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_kuru_slash",
    pattern = "Slash",
    residue_func = function(self, from, card, to)
        if from:hasSkill("stzc_zlp_kuru", true)
            and from:getMark("stzc_zlp_kuru_slash-Clear") > 0 then
            return 1
        end
        return 0
    end,
})

stzc_zlp_huanggai:addSkill(stzc_zlp_kuru)
stzc_zlp_huanggai:addSkill(stzc_zlp_kuru_slash)

----------------------------------------------------------------------
-- 吴008 辛神虎魄 孙尚香 3HP
----------------------------------------------------------------------

stzc_zlp_sunshangxiang = sgs.General(sitianzicheng_wu, "stzc_zlp_sunshangxiang", "wu", 3, false)

-- 枭姬：当你失去装备区里的牌后，你可以摸两张牌。（按次结算：一次失去多张只摸两张，
--       与官方 xiaoji 的逐张结算不同，故自写）
stzc_zlp_xiaoji = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xiaoji",
    frequency = sgs.Skill_Frequent,
    events = {sgs.CardsMoveOneTime},
    on_trigger = function(self, event, player, data, room)
        local move = data:toMoveOneTime()
        if not move.from or move.from:objectName() ~= player:objectName() then return false end
        if not move.from_places:contains(sgs.Player_PlaceEquip) then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:drawCards(2, self:objectName())
        return false
    end,
})

-- 结姻：出牌阶段限一次，你可以弃置两张手牌并选择一名其他男性角色，
--       令你与其之中未受伤的角色摸一张牌，已受伤的角色回复1点体力。
stzc_zlp_jieyin_card = sgs.CreateSkillCard({
    name = "stzc_zlp_jieyinCard",
    target_fixed = false,
    will_throw = true,
    filter = function(self, targets, to_select, source)
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and to_select:isMale()
            and not source:isProhibited(to_select, self)
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        for _, p in ipairs({source, to}) do
            if p:isAlive() and not p:isWounded() then
                p:drawCards(1, "stzc_zlp_jieyin")
            end
        end
        for _, p in ipairs({source, to}) do
            if p:isAlive() and p:isWounded() then
                room:recover(p, sgs.RecoverStruct(source, self, 1, "stzc_zlp_jieyin"))
            end
        end
    end,
})

stzc_zlp_jieyin = sgs.CreateViewAsSkill({
    name = "stzc_zlp_jieyin",
    n = 2,
    view_filter = function(self, selected, to_select)
        local me = current_view_player()
        if not me then return false end
        return not to_select:isEquipped() and not me:isJilei(to_select)
    end,
    view_as = function(self, cards)
        if #cards ~= 2 then return nil end
        local sc = stzc_zlp_jieyin_card:clone()
        for _, c in ipairs(cards) do
            sc:addSubcard(c)
        end
        sc:setSkillName("stzc_zlp_jieyin")
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_jieyinCard") >= 1 then return false end
        if player:getHandcardNum() < 2 then return false end
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if p:isMale() then
                view_ctx.player = player
                return true
            end
        end
        return false
    end,
})

stzc_zlp_sunshangxiang:addSkill(stzc_zlp_xiaoji)
stzc_zlp_sunshangxiang:addSkill(stzc_zlp_jieyin)

----------------------------------------------------------------------
-- 吴009 挽天孤赤 孙坚 4HP
----------------------------------------------------------------------

stzc_zlp_sunjian = sgs.General(sitianzicheng_wu, "stzc_zlp_sunjian", "wu", 4)

-- 武烈：限定技，结束阶段，你可以令至多X名其他角色各获得1枚“护盾”（X为你的体力值），
--       然后你失去等量的体力。
stzc_zlp_wulie = sgs.CreateTriggerSkill({
    name = "stzc_zlp_wulie",
    frequency = sgs.Skill_Limited,
    limit_mark = "@stzc_zlp_wulie_mark",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:getMark("@stzc_zlp_wulie_mark") < 1 then return false end
        local x = player:getHp()
        if x < 1 then return false end
        local others = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() then others:append(p) end
        end
        if others:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:doSuperLightbox(player, self:objectName())
        room:removePlayerMark(player, "@stzc_zlp_wulie_mark")
        local chosen = room:askForPlayersChosen(player, others, self:objectName(),
            0, math.min(x, others:length()), "stzc_zlp_wulie_choose", true, true)
        local cnt = chosen:length()
        if cnt > 0 then
            for _, p in sgs.qlist(chosen) do
                gain_hudun(room, p, 1)
            end
            room:loseHp(player, cnt, true, player, "stzc_zlp_wulie")
        end
        return false
    end,
})

stzc_zlp_sunjian:addSkill("yinghun")
stzc_zlp_sunjian:addSkill(stzc_zlp_wulie)

----------------------------------------------------------------------
-- 吴010 霸王临东 孙策 4HP
----------------------------------------------------------------------

-- 魂姿：觉醒技，准备阶段，若你的体力值为1，你减1点体力上限，获得“英姿”和“英魂”。
--       描述与官方 hunzi 一致，但觉醒获得的是“注略英姿”（stzc_zlp_yingzi），故自写；
--       同时设置 mark "hunzi"，供官方制霸（zhiba）判定“已发动过魂姿”。
stzc_zlp_hunzi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_hunzi",
    frequency = sgs.Skill_Wake,
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if player:getHp() ~= 1 then return false end
        if player:getMark(self:objectName()) > 0 then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        room:setPlayerMark(player, self:objectName(), 1)
        room:doSuperLightbox(player, self:objectName())
        room:setPlayerMark(player, "hunzi", 1)
        room:loseMaxHp(player, 1, self:objectName())
        if not player:isDead() then
            if not player:hasSkill("stzc_zlp_yingzi", true) then
                room:acquireSkill(player, "stzc_zlp_yingzi")
            end
            if not player:hasSkill("yinghun", true) then
                room:acquireSkill(player, "yinghun")
            end
        end
        return false
    end,
})

stzc_zlp_sunce = sgs.General(sitianzicheng_wu, "stzc_zlp_sunce$", "wu", 4)
stzc_zlp_sunce:addSkill("jiang")
stzc_zlp_sunce:addSkill(stzc_zlp_hunzi)
stzc_zlp_sunce:addSkill("zhiba")

----------------------------------------------------------------------
-- 吴003 千帆隐渡 吕蒙 3HP（涉猎/攻心 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_lvmeng = sgs.General(sitianzicheng_wu, "stzc_zlp_lvmeng", "wu", 3)
stzc_zlp_lvmeng:addSkill("shelie")
stzc_zlp_lvmeng:addSkill("gongxin")

----------------------------------------------------------------------
-- 吴005 文武筹略 周瑜 3HP
----------------------------------------------------------------------

stzc_zlp_zhouyu = sgs.General(sitianzicheng_wu, "stzc_zlp_zhouyu", "wu", 3)

-- 英姿：锁定技，摸牌阶段，你额外摸一张牌；你的手牌上限+X（X为你已损失的体力值）。
stzc_zlp_yingzi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_yingzi",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.DrawNCards},
    on_trigger = function(self, event, player, data, room)
        local draw = data:toDraw()
        if draw.reason ~= "draw_phase" then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        draw.num = draw.num + 1
        data:setValue(draw)
        return false
    end,
})

stzc_zlp_yingzi_max = sgs.CreateMaxCardsSkill({
    name = "#stzc_zlp_yingzi_max",
    extra_func = function(self, target)
        if target and target:isAlive() and target:hasSkill("stzc_zlp_yingzi", true) then
            return target:getLostHp()
        end
        return 0
    end,
})

-- 反间：出牌阶段限一次，你可以展示一张手牌并交给一名其他角色，
--       其选择一项：展示手牌并弃置其所有与此牌花色相同的牌；或失去1点体力。
stzc_zlp_fanjian_card = sgs.CreateSkillCard({
    name = "stzc_zlp_fanjianCard",
    target_fixed = false,
    will_throw = false,
    filter = function(self, targets, to_select, source)
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and not source:isProhibited(to_select, self)
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        local id = self:getSubcards():first()
        local c = sgs.Sanguosha:getCard(id)
        if not c then return end
        room:showCard(source, id)
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
            source:objectName(), to:objectName(), "stzc_zlp_fanjian", "")
        room:moveCardTo(c, source, to, sgs.Player_PlaceHand, reason, false)
        if not (source:isAlive() and to:isAlive()) then return end
        local choice = room:askForChoice(to, "stzc_zlp_fanjian", "show+losehp")
        if choice == "losehp" then
            room:loseHp(to, 1, true, source, "stzc_zlp_fanjian")
        else
            room:showAllCards(to)
            local to_throw = sgs.IntList()
            for _, h in sgs.qlist(to:getHandcards()) do
                if h:getSuit() == c:getSuit() then
                    to_throw:append(h:getEffectiveId())
                end
            end
            if to_throw:length() > 0 then
                room:throwCard(to_throw, "stzc_zlp_fanjian", to, source)
            end
        end
    end,
})

stzc_zlp_fanjian = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_fanjian",
    view_filter = function(self, to_select)
        local me = current_view_player()
        if not me then return false end
        return not to_select:isEquipped() and not me:isJilei(to_select)
    end,
    view_as = function(self, card)
        local sc = stzc_zlp_fanjian_card:clone()
        sc:addSubcard(card)
        sc:setSkillName("stzc_zlp_fanjian")
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_fanjianCard") >= 1 then return false end
        if player:getHandcardNum() < 1 then return false end
        view_ctx.player = player
        return true
    end,
})

stzc_zlp_zhouyu:addSkill(stzc_zlp_yingzi)
stzc_zlp_zhouyu:addSkill(stzc_zlp_fanjian)

----------------------------------------------------------------------
-- 吴006 青灯燃蘅 大乔 3HP（流离与原版一致复用；国色复用逐字一致的 nosguose）
----------------------------------------------------------------------

stzc_zlp_daqiao = sgs.General(sitianzicheng_wu, "stzc_zlp_daqiao", "wu", 3, false)
stzc_zlp_daqiao:addSkill("nosguose")
stzc_zlp_daqiao:addSkill("liuli")

----------------------------------------------------------------------
-- 吴007 雄略儒身 陆逊 3HP
----------------------------------------------------------------------

stzc_zlp_luxun = sgs.General(sitianzicheng_wu, "stzc_zlp_luxun", "wu", 3)

-- 度势：出牌阶段开始时，你可以选择至多一半角色（向下取整），
--       令这些角色各摸两张牌，然后各弃置两张牌。
stzc_zlp_dushi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_dushi",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Play then return false end
        local n = math.floor(room:alivePlayerCount() / 2)
        if n < 1 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local chosen = room:askForPlayersChosen(player, room:getAlivePlayers(), self:objectName(),
            0, n, "stzc_zlp_dushi_choose", true, true)
        for _, p in sgs.qlist(chosen) do
            if p:isAlive() then
                p:drawCards(2, self:objectName())
                if p:isAlive() and p:getCardCount(true, true) > 0 then
                    room:askForDiscard(p, self:objectName(), 2, 2, false, true)
                end
            end
        end
        return false
    end,
})

stzc_zlp_luxun:addSkill("nosqianxun")
stzc_zlp_luxun:addSkill(stzc_zlp_dushi)

----------------------------------------------------------------------
-- 吴011 紫星祈月 小乔 3HP（红颜与原版一致复用；天香自写）
----------------------------------------------------------------------

-- 天香：当你受到伤害时，你可以弃置一张红桃手牌，将此伤害转移给一名其他角色，
--       然后你选择一项：令其摸一张牌；或令其摸X张牌（X为其已损失的体力值）。
--       与官方 tianxiang（固定摸X）不同，故自写。转移走引擎 TransferDamage 通道：
--       DamageInflicted 里设 TransferDamage 标记并返回 true（视为防止原伤害），
--       由 room 递归结算转移伤害，DamageComplete（transfer_reason 匹配）后询问摸牌数。
stzc_zlp_tianxiang = sgs.CreateTriggerSkill({
    name = "stzc_zlp_tianxiang",
    events = {sgs.DamageInflicted, sgs.DamageComplete},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.DamageInflicted then
            -- 不用 include_lose=true：默认 hasSkill 会走 correctSkillValidity，
            -- 被“技能无效”（如注略篇马超铁骑）封印时天香应当不可发动
            if not player:hasSkill(self:objectName()) then return false end
            if player:getHandcardNum() < 1 then return false end
            local hongyan = player:hasSkill("hongyan", true)
            local has_heart = false
            for _, c in sgs.qlist(player:getHandcards()) do
                local suit = c:getSuit()
                if suit == sgs.Card_Heart or (hongyan and suit == sgs.Card_Spade) then
                    has_heart = true
                    break
                end
            end
            if not has_heart then return false end
            if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
            local card = room:askForCard(player, ".|heart|.|hand",
                "@stzc_zlp_tianxiang-discard", data, sgs.Card_MethodNone)
            if not card then return false end
            local candidates = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:isAlive() and not player:isProhibited(p, card) then
                    candidates:append(p)
                end
            end
            if candidates:isEmpty() then return false end
            local target = room:askForPlayerChosen(player, candidates, self:objectName(),
                "stzc_zlp_tianxiang_choose", false, true)
            if not target then return false end
            room:throwCard(card:getEffectiveId(), self:objectName(), player, player)
            local damage = data:toDamage()
            damage.to = target
            damage.transfer = true
            damage.transfer_reason = "stzc_zlp_tianxiang"
            player:setTag("TransferDamage", to_qvariant(damage))
            return true
        else
            local damage = data:toDamage()
            if not damage.transfer or damage.transfer_reason ~= "stzc_zlp_tianxiang" then return false end
            local owner = room:findPlayerBySkillName(self:objectName())
            if not owner or not owner:isAlive() then return false end
            local choice = room:askForChoice(owner, self:objectName(),
                "stzc_zlp_tianxiang_draw1+stzc_zlp_tianxiang_drawx", data)
            if choice == "stzc_zlp_tianxiang_draw1" then
                player:drawCards(1, self:objectName())
            else
                player:drawCards(player:getLostHp(), self:objectName())
            end
        end
        return false
    end,
})

stzc_zlp_xiaoqiao = sgs.General(sitianzicheng_wu, "stzc_zlp_xiaoqiao", "wu", 3, false)
stzc_zlp_xiaoqiao:addSkill(stzc_zlp_tianxiang)
stzc_zlp_xiaoqiao:addSkill("hongyan")

----------------------------------------------------------------------
-- 吴012 笃魂烈魄 太史慈 4HP（天义 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_taishici = sgs.General(sitianzicheng_wu, "stzc_zlp_taishici", "wu", 4)
stzc_zlp_taishici:addSkill("tianyi")

----------------------------------------------------------------------
-- 吴013 名誉之痕 周泰 4HP
----------------------------------------------------------------------

stzc_zlp_zhoutai = sgs.General(sitianzicheng_wu, "stzc_zlp_zhoutai", "wu", 4)

-- 不屈：当你处于濒死状态时，你可以亮出牌堆顶一张牌，若此牌与你武将牌上所有牌的点数均不同，
--       你将之置于你的武将牌上并回复1点体力。
stzc_zlp_buqu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_buqu",
    events = {sgs.AskForPeaches},
    on_trigger = function(self, event, player, data, room)
        -- AskForPeaches 会对每个潜在救角色各触发一次，必须校验濒死者是自己
        local dying = data:toDying()
        if not dying.who or dying.who:objectName() ~= player:objectName() then return false end
        if player:getHp() > 0 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local id = room:drawCard()
        local card = sgs.Sanguosha:getCard(id)
        local same = false
        for _, pid in sgs.qlist(player:getPile("stzc_zlp_buqu_pile")) do
            if sgs.Sanguosha:getCard(pid):getNumber() == card:getNumber() then
                same = true
                break
            end
        end
        if same then
            room:throwCard(id, self:objectName(), player, player)
        else
            player:addToPile("stzc_zlp_buqu_pile", id, true)
            if player:isAlive() then
                room:recover(player, sgs.RecoverStruct(player, nil, 1, self:objectName()))
            end
        end
        return false
    end,
})

-- 奋激：一名角色的结束阶段，若其没有手牌，你可以令其摸两张牌，然后你失去1点体力。
stzc_zlp_fenji = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fenji",
    events = {sgs.EventPhaseStart},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:getHandcardNum() > 0 then return false end
        for _, zhoutai in sgs.qlist(room:getOtherPlayers(player)) do
            if zhoutai:isAlive() and zhoutai:hasSkill(self:objectName()) and zhoutai:getHp() > 0 then
                if room:askForSkillInvoke(zhoutai, self:objectName(), data) then
                    player:drawCards(2, self:objectName())
                    room:loseHp(zhoutai, 1, true, zhoutai, self:objectName())
                end
            end
        end
        return false
    end,
})

stzc_zlp_zhoutai:addSkill(stzc_zlp_buqu)
stzc_zlp_zhoutai:addSkill(stzc_zlp_fenji)

----------------------------------------------------------------------
-- 吴014 踏刃倾谈 鲁肃 3HP（好施/缔盟 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_lusu = sgs.General(sitianzicheng_wu, "stzc_zlp_lusu", "wu", 3)
stzc_zlp_lusu:addSkill("haoshi")
stzc_zlp_lusu:addSkill("dimeng")

----------------------------------------------------------------------
-- 吴015 经天纬地 张昭&张纮 3HP（固政与原版一致复用；直谏自写）
----------------------------------------------------------------------

-- 直谏：出牌阶段，你可以将手牌中的装备牌赠予其他角色，然后摸一张牌。
--       “赠予”可替换其原装备（原装备置入弃牌堆），但只能用手牌中的装备牌
--       （官方 zhijian 不能替换、olzhijian 不限手牌，均不符，故自写）。
stzc_zlp_zhijian_card = sgs.CreateSkillCard({
    name = "stzc_zlp_zhijianCard",
    will_throw = false,
    handling_method = sgs.Card_MethodNone,
    filter = function(self, targets, to_select, source)
        if #targets > 0 or to_select:objectName() == source:objectName() then return false end
        local ids = self:getSubcards()
        if ids:length() ~= 1 then return false end
        local c = sgs.Sanguosha:getCard(ids:first())
        if not c or not c:isKindOf("EquipCard") then return false end
        local loc = c:getRealCard():toEquipCard():location()
        if not to_select:hasEquipArea(loc) then return false end
        return not source:isProhibited(to_select, c)
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        local id = self:getSubcards():first()
        local c = sgs.Sanguosha:getCard(id)
        if not c then return end
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECYCLE,
            source:objectName(), to:objectName(), "stzc_zlp_zhijian", "")
        local moves = sgs.CardsMoveList()
        local loc = c:getRealCard():toEquipCard():location()
        local old = to:getEquip(loc)
        if old then
            moves:append(sgs.CardsMoveStruct(old:getId(), nil, sgs.Player_DiscardPile, reason))
        end
        moves:append(sgs.CardsMoveStruct(id, to, sgs.Player_PlaceEquip, reason))
        room:moveCardsAtomic(moves, true)
        if source:isAlive() then
            source:drawCards(1, "stzc_zlp_zhijian")
        end
    end,
})

stzc_zlp_zhijian = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_zhijian",
    filter_pattern = "EquipCard|.|.|hand",
    view_as = function(self, card)
        local sc = stzc_zlp_zhijian_card:clone()
        sc:addSubcard(card)
        sc:setSkillName("stzc_zlp_zhijian")
        return sc
    end,
    enabled_at_play = function(self, player)
        for _, c in sgs.qlist(player:getHandcards()) do
            if c:isKindOf("EquipCard") then return true end
        end
        return false
    end,
})

stzc_zlp_zhangzhang = sgs.General(sitianzicheng_wu, "stzc_zlp_zhangzhang", "wu", 3)
stzc_zlp_zhangzhang:addSkill(stzc_zlp_zhijian)
stzc_zlp_zhangzhang:addSkill("guzheng")

----------------------------------------------------------------------
-- 吴016 雪径怒舞 丁奉 4HP（短兵/奋迅 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_dingfeng = sgs.General(sitianzicheng_wu, "stzc_zlp_dingfeng", "wu", 4)
stzc_zlp_dingfeng:addSkill("duanbing")
stzc_zlp_dingfeng:addSkill("fenxun")

----------------------------------------------------------------------
-- 吴018 一力维盟 诸葛瑾 3HP
----------------------------------------------------------------------

stzc_zlp_zhugejin = sgs.General(sitianzicheng_wu, "stzc_zlp_zhugejin", "wu", 3)

-- 缓释：当一名角色的判定牌生效前，你可以令其观看你的一张牌，然后其可以令你打出此牌代替判定牌。
stzc_zlp_huanshi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_huanshi",
    events = {sgs.AskForRetrial},
    on_trigger = function(self, event, player, data, room)
        local judge = data:toJudge()
        if player:getHandcardNum() < 1 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local id = room:askForCardChosen(player, player, "h", self:objectName(), true, sgs.Card_MethodNone)
        if id < 0 then return false end
        room:showCard(player, id, judge.who)
        local choice = room:askForChoice(judge.who, "stzc_zlp_huanshi", "use+cancel")
        if choice == "use" then
            room:retrial(sgs.Sanguosha:getCard(id), player, judge, self:objectName())
        end
        return false
    end,
})

-- 弘援：摸牌阶段，你可以少摸一张牌，令至多两名其他角色各摸一张牌。
stzc_zlp_hongyuan = sgs.CreateTriggerSkill({
    name = "stzc_zlp_hongyuan",
    events = {sgs.DrawNCards, sgs.AfterDrawNCards},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.DrawNCards then
            local draw = data:toDraw()
            if draw.reason ~= "draw_phase" then return false end
            if draw.num < 2 then return false end
            if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
            player:setFlags("stzc_zlp_hongyuan")
            draw.num = draw.num - 1
            data:setValue(draw)
        else
            if player:hasFlag("stzc_zlp_hongyuan") then
                player:setFlags("-stzc_zlp_hongyuan")
                local chosen = room:askForPlayersChosen(player, room:getOtherPlayers(player),
                    self:objectName(), 0, 2, "stzc_zlp_hongyuan_choose", true, true)
                for _, p in sgs.qlist(chosen) do
                    if p:isAlive() then
                        p:drawCards(1, self:objectName())
                    end
                end
            end
        end
        return false
    end,
})

-- 明哲：与原版一致，复用（在 addSkill 处引用）
stzc_zlp_zhugejin:addSkill(stzc_zlp_huanshi)
stzc_zlp_zhugejin:addSkill(stzc_zlp_hongyuan)
stzc_zlp_zhugejin:addSkill("mingzhe")

----------------------------------------------------------------------
-- 吴020 大江升壁 徐盛 4HP
----------------------------------------------------------------------

stzc_zlp_xusheng = sgs.General(sitianzicheng_wu, "stzc_zlp_xusheng", "wu", 4)

-- 疑城：当一名角色成为【杀】的目标后，你可以令其摸一张牌，
--       若如此做，当其使用【闪】抵消此【杀】后，其弃置一张牌。
stzc_zlp_yicheng = sgs.CreateTriggerSkill({
    name = "stzc_zlp_yicheng",
    events = {sgs.TargetSpecified},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then return false end
        if not use.from or use.from:objectName() ~= player:objectName() then return false end
        for _, to in sgs.qlist(use.to) do
            if to:isAlive() and to:objectName() ~= player:objectName()
                and to:getMark("stzc_zlp_yicheng_pending-Clear") <= 0
                and not use.from:isProhibited(to, use.card)
                and room:askForSkillInvoke(player, self:objectName(), data) then
                room:doAnimate(1, player:objectName(), to:objectName())
                to:drawCards(1, self:objectName())
                room:addPlayerMark(to, "stzc_zlp_yicheng_pending-Clear", 1)
            end
        end
        return false
    end,
})

stzc_zlp_yicheng_effect = sgs.CreateTriggerSkill({
    name = "stzc_zlp_yicheng_effect",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.CardResponded},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local res = data:toCardResponse()
        if not res.m_isUse or not res.m_card then return false end
        if not res.m_card:isKindOf("Jink") then return false end
        if player:getMark("stzc_zlp_yicheng_pending-Clear") <= 0 then return false end
        room:removePlayerMark(player, "stzc_zlp_yicheng_pending-Clear")
        if player:isAlive() and player:getCardCount(true, true) > 0 then
            room:askForDiscard(player, "stzc_zlp_yicheng", 1, 1, false, true)
        end
        return false
    end,
})

stzc_zlp_xusheng:addSkill(stzc_zlp_yicheng)

----------------------------------------------------------------------
-- 吴021 烈风国士 凌统 4HP
----------------------------------------------------------------------

stzc_zlp_lingtong = sgs.General(sitianzicheng_wu, "stzc_zlp_lingtong", "wu", 4)

-- 旋风：当你失去装备区里的牌后，或若你于弃牌阶段弃置了不少于两张牌，
--       你可以依次弃置任意名角色共计至多两张牌。
local function stzc_zlp_xuanfeng_invoke(self, room, player, data)
    local candidates = sgs.SPlayerList()
    for _, p in sgs.qlist(room:getOtherPlayers(player)) do
        if p:getCardCount(true, true) > 0 then candidates:append(p) end
    end
    if candidates:isEmpty() then return end
    if not room:askForSkillInvoke(player, self:objectName(), data) then return end
    for _ = 1, 2 do
        if player:isDead() then break end
        local valid = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:getCardCount(true, true) > 0 then valid:append(p) end
        end
        if valid:isEmpty() then break end
        local to = room:askForPlayerChosen(player, valid, self:objectName(),
            "stzc_zlp_xuanfeng_choose", true, true)
        if not to then break end
        local id = room:askForCardChosen(player, to, "he", self:objectName(), false, sgs.Card_MethodDiscard)
        if id >= 0 then
            room:throwCard(id, to, player)
        end
    end
end

stzc_zlp_xuanfeng = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xuanfeng",
    events = {sgs.CardsMoveOneTime, sgs.EventPhaseEnd},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.from and move.from:objectName() == player:objectName()
                and move.from_places:contains(sgs.Player_PlaceEquip) then
                stzc_zlp_xuanfeng_invoke(self, room, player, data)
            end
        elseif player:getPhase() == sgs.Player_Discard
            and player:getMark("stzc_zlp_xuanfeng_dcnt-Clear") >= 2 then
            stzc_zlp_xuanfeng_invoke(self, room, player, data)
        end
        return false
    end,
})

stzc_zlp_xuanfeng_count = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xuanfeng_count",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.CardsMoveOneTime},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local move = data:toMoveOneTime()
        if move.from and move.from:isAlive()
            and move.from:objectName() == player:objectName()
            and player:getPhase() == sgs.Player_Discard
            and move.to_place == sgs.Player_DiscardPile
            and move.card_ids:length() > 0 then
            room:addPlayerMark(player, "stzc_zlp_xuanfeng_dcnt-Clear", move.card_ids:length())
        end
        return false
    end,
})

stzc_zlp_lingtong:addSkill(stzc_zlp_xuanfeng)

----------------------------------------------------------------------
-- 吴022 牦节雁翎 吕范 3HP
----------------------------------------------------------------------

stzc_zlp_lvfan = sgs.General(sitianzicheng_wu, "stzc_zlp_lvfan", "wu", 3)

-- 调度：出牌阶段限一次，你可以令一名装备区里有牌的角色摸一张牌，然后你移动其装备区里的一张牌。
stzc_zlp_diandu_card = sgs.CreateSkillCard({
    name = "stzc_zlp_dianduCard",
    target_fixed = false,
    will_throw = false,
    filter = function(self, targets, to_select, source)
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and not to_select:getEquips():isEmpty()
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        to:drawCards(1, "stzc_zlp_diandu")
        if source:isAlive() and to:isAlive() then
            local froms = sgs.SPlayerList()
            froms:append(to)
            room:moveField(source, "stzc_zlp_diandu", true, "e", froms)
        end
    end,
})

stzc_zlp_diandu = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_diandu",
    view_as = function(self)
        return stzc_zlp_diandu_card:clone()
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_dianduCard") >= 1 then return false end
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if not p:getEquips():isEmpty() then return true end
        end
        return false
    end,
})

-- 典财：其他角色的出牌阶段结束时，若你于此阶段失去了至少X张牌（X为你的体力值），
--       你可以摸牌至体力上限。
stzc_zlp_diancai = sgs.CreateTriggerSkill({
    name = "stzc_zlp_diancai",
    events = {sgs.CardsMoveOneTime, sgs.EventPhaseEnd},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardsMoveOneTime then
            local current = room:getCurrent()
            if not current or current:getPhase() ~= sgs.Player_Play then return false end
            if current:objectName() == player:objectName() then return false end
            if not player:isAlive() or not player:hasSkill(self:objectName()) then return false end
            local move = data:toMoveOneTime()
            if move.from and move.from:objectName() == player:objectName()
                and move.card_ids:length() > 0 then
                room:addPlayerMark(player, "stzc_zlp_diancai_cnt-Clear", move.card_ids:length())
            end
        elseif player:getPhase() == sgs.Player_Play then
            -- player 为出牌阶段结束者；EventPhaseEnd 只以阶段结束者触发一次，
            -- 此处需反查技能拥有者（吕范）结算，不能直接用 player 的状态。
            local lvfan = room:findPlayerBySkillName(self:objectName())
            if not lvfan or not lvfan:isAlive() then return false end
            if lvfan:objectName() == player:objectName() then return false end
            local n = lvfan:getMark("stzc_zlp_diancai_cnt-Clear")
            if n < 1 or n < lvfan:getHp() then return false end
            local rest = lvfan:getMaxHp() - lvfan:getHandcardNum()
            if rest <= 0 then return false end
            if room:askForSkillInvoke(lvfan, self:objectName(), data) then
                lvfan:drawCards(rest, self:objectName())
            end
        end
        return false
    end,
})

stzc_zlp_lvfan:addSkill(stzc_zlp_diandu)
stzc_zlp_lvfan:addSkill(stzc_zlp_diancai)

----------------------------------------------------------------------
-- 吴023 壮怀激烈 陈武&董袭 4HP
----------------------------------------------------------------------

stzc_zlp_chenwudongxi = sgs.General(sitianzicheng_wu, "stzc_zlp_chenwudongxi", "wu", 4)

-- 断绁：出牌阶段限一次，你可以横置一名其他角色的武将牌，
--       然后若你的武将牌未横置，则横置之并刷新此技能。
stzc_zlp_duanxie_card = sgs.CreateSkillCard({
    name = "stzc_zlp_duanxieCard",
    target_fixed = false,
    will_throw = false,
    handling_method = sgs.Card_MethodNone,
    filter = function(self, targets, to_select, source)
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and not to_select:isChained()
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        source:setFlags("-stzc_zlp_duanxie_refresh")
        room:setPlayerChained(to, true)
        if source:isAlive() and not source:isChained() then
            room:setPlayerChained(source, true)
            source:setFlags("stzc_zlp_duanxie_refresh")
        end
    end,
})

stzc_zlp_duanxie = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_duanxie",
    view_as = function(self)
        return stzc_zlp_duanxie_card:clone()
    end,
    enabled_at_play = function(self, player)
        if player:hasFlag("stzc_zlp_duanxie_refresh") then return true end
        return player:usedTimes("#stzc_zlp_duanxieCard") < 1
    end,
})

-- 奋命：结束阶段，若你处于连环状态，你可以弃置所有处于连环状态的角色各一张牌。
stzc_zlp_fenming = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fenming",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if not player:isChained() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if p:isChained() and p:getCardCount(true, true) > 0 and player:isAlive() then
                local id = room:askForCardChosen(player, p, "he", self:objectName(), false, sgs.Card_MethodDiscard)
                if id >= 0 then
                    room:throwCard(id, p, player)
                end
            end
        end
        return false
    end,
})

stzc_zlp_chenwudongxi:addSkill(stzc_zlp_duanxie)
stzc_zlp_chenwudongxi:addSkill(stzc_zlp_fenming)

----------------------------------------------------------------------
-- 吴024 霖沐一方 吴国太 3HP（甘露/补益 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_wuguotai = sgs.General(sitianzicheng_wu, "stzc_zlp_wuguotai", "wu", 3, false)
stzc_zlp_wuguotai:addSkill("ganlu")
stzc_zlp_wuguotai:addSkill("buyi")

----------------------------------------------------------------------
-- 吴026 宠冠后庭 步练师 3HP
----------------------------------------------------------------------

stzc_zlp_bulianshi = sgs.General(sitianzicheng_wu, "stzc_zlp_bulianshi", "wu", 3, false)

-- 安恤：出牌阶段限一次，你可以选择两名手牌数不相等的其他角色，
--       令其中手牌较多的角色将一张手牌交给手牌较少的角色，
--       然后若这些角色手牌数相等，你摸一张牌或回复1点体力。
stzc_zlp_anxu_card = sgs.CreateSkillCard({
    name = "stzc_zlp_anxuCard",
    target_fixed = false,
    will_throw = false,
    filter = function(self, targets, to_select, source)
        if #targets >= 2 then return false end
        if to_select:objectName() == source:objectName() then return false end
        if to_select:getHandcardNum() < 1 then return false end
        for _, t in ipairs(targets) do
            if t:getHandcardNum() == to_select:getHandcardNum() then return false end
        end
        return true
    end,
    feasible = function(self, targets)
        return #targets == 2
    end,
    on_use = function(self, room, source, targets)
        local a, b = targets[1], targets[2]
        if not a or not b then return end
        local more, less
        if a:getHandcardNum() > b:getHandcardNum() then
            more, less = a, b
        else
            more, less = b, a
        end
        local id = room:askForCardChosen(more, more, "h", "stzc_zlp_anxu", true, sgs.Card_MethodNone)
        if id >= 0 then
            local c = sgs.Sanguosha:getCard(id)
            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
                more:objectName(), less:objectName(), "stzc_zlp_anxu", "")
            room:moveCardTo(c, more, less, sgs.Player_PlaceHand, reason, false)
        end
        if source:isAlive() and more:isAlive() and less:isAlive()
            and more:getHandcardNum() == less:getHandcardNum() then
            local choice = room:askForChoice(source, "stzc_zlp_anxu", "draw+recover")
            if choice == "draw" then
                source:drawCards(1, "stzc_zlp_anxu")
            else
                room:recover(source, sgs.RecoverStruct(source, nil, 1, "stzc_zlp_anxu"))
            end
        end
    end,
})

stzc_zlp_anxu = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_anxu",
    view_as = function(self)
        return stzc_zlp_anxu_card:clone()
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_anxuCard") >= 1 then return false end
        local seen = {}
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if p:getHandcardNum() > 0 then
                if seen[p:getHandcardNum()] then return true end
                seen[p:getHandcardNum()] = true
            end
        end
        return false
    end,
})

-- 追忆：与原版一致，复用
stzc_zlp_bulianshi:addSkill(stzc_zlp_anxu)
stzc_zlp_bulianshi:addSkill("zhuiyi")

----------------------------------------------------------------------
-- 吴028 摧锋冒刃 韩当 4HP
----------------------------------------------------------------------

stzc_zlp_handang = sgs.General(sitianzicheng_wu, "stzc_zlp_handang", "wu", 4)

-- 弓骑：出牌阶段限一次，你可以弃置一张牌，令你本回合攻击范围无限。
--       若此牌为装备牌，你弃置一名其他角色的一张牌。
stzc_zlp_gongji_card = sgs.CreateSkillCard({
    name = "stzc_zlp_gongjiCard",
    target_fixed = false,
    will_throw = true,
    filter = function(self, targets, to_select, source)
        local ids = self:getSubcards()
        if ids:length() ~= 1 then return false end
        local c = sgs.Sanguosha:getCard(ids:first())
        if not c or not c:isKindOf("EquipCard") then return false end
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and to_select:getCardCount(true, true) > 0
            and source:canDiscard(to_select, "he")
    end,
    feasible = function(self, targets)
        local ids = self:getSubcards()
        if ids:length() ~= 1 then return false end
        local c = sgs.Sanguosha:getCard(ids:first())
        if c and c:isKindOf("EquipCard") then return #targets == 1 end
        return #targets == 0
    end,
    on_use = function(self, room, source, targets)
        room:addPlayerMark(source, "stzc_zlp_gongji-Clear", 1)
        local ids = self:getSubcards()
        local c = sgs.Sanguosha:getCard(ids:first())
        if c and c:isKindOf("EquipCard") and #targets == 1 and source:isAlive() then
            local to = targets[1]
            local id = room:askForCardChosen(source, to, "he", "stzc_zlp_gongji", false, sgs.Card_MethodDiscard)
            if id >= 0 then
                room:throwCard(id, to, source)
            end
        end
    end,
})

stzc_zlp_gongji = sgs.CreateViewAsSkill({
    name = "stzc_zlp_gongji",
    n = 1,
    view_filter = function(self, selected, to_select)
        local me = current_view_player()
        if not me then return false end
        return #selected == 0 and not me:isJilei(to_select)
    end,
    view_as = function(self, cards)
        if #cards ~= 1 then return nil end
        local sc = stzc_zlp_gongji_card:clone()
        sc:addSubcard(cards[1])
        sc:setSkillName("stzc_zlp_gongji")
        return sc
    end,
    enabled_at_play = function(self, player)
        if player:getMark("stzc_zlp_gongji-Clear") > 0 then return false end
        if not player:canDiscard(player, "he") then return false end
        view_ctx.player = player
        return true
    end,
})

stzc_zlp_gongji_range = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_gongji_range",
    pattern = "Slash",
    distance_limit_func = function(self, from, card, to)
        if from:getMark("stzc_zlp_gongji-Clear") > 0 then return 1000 end
        return 0
    end,
})

-- 解烦：与原版一致，复用
stzc_zlp_handang:addSkill(stzc_zlp_gongji)
stzc_zlp_handang:addSkill("jiefan")

----------------------------------------------------------------------
-- 吴029 锋刃斩虎 潘璋&马忠 4HP（夺刀/暗箭 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_panzhangmazhong = sgs.General(sitianzicheng_wu, "stzc_zlp_panzhangmazhong", "wu", 4)
stzc_zlp_panzhangmazhong:addSkill("duodao")
stzc_zlp_panzhangmazhong:addSkill("anjian")

----------------------------------------------------------------------
-- 吴030 古狂之格 虞翻 3HP（纵玄/直言 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_yufan = sgs.General(sitianzicheng_wu, "stzc_zlp_yufan", "wu", 3)
stzc_zlp_yufan:addSkill("zongxuan")
stzc_zlp_yufan:addSkill("zhiyan")

----------------------------------------------------------------------
-- 吴032 温润之磬 顾雍 3HP（慎行/秉一 与原版一致，复用）
----------------------------------------------------------------------

stzc_zlp_guyong = sgs.General(sitianzicheng_wu, "stzc_zlp_guyong", "wu", 3)
stzc_zlp_guyong:addSkill("shenxing")
stzc_zlp_guyong:addSkill("bingyi")

----------------------------------------------------------------------
-- 吴033 肆行盛荼 孙鲁班 3HP
----------------------------------------------------------------------

stzc_zlp_sunluban = sgs.General(sitianzicheng_wu, "stzc_zlp_sunluban", "wu", 3, false)

-- 谮毁：当你使用【杀】或黑色普通锦囊牌指定唯一目标时，
--       你可以令另一名能成为此牌目标的其他角色选择一项：
--       交给你一张牌，然后代替你成为此牌的使用者；或成为此牌的额外目标。
stzc_zlp_zenhui = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zenhui",
    events = {sgs.TargetSpecified},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card or not use.from or use.from:objectName() ~= player:objectName() then return false end
        local is_black_trick = use.card:isNDTrick() and use.card:isBlack()
        if not (use.card:isKindOf("Slash") or is_black_trick) then return false end
        if use.to:length() ~= 1 then return false end
        local target = use.to:first()
        local candidates = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:objectName() ~= target:objectName()
                and not use.from:isProhibited(p, use.card) then
                candidates:append(p)
            end
        end
        if candidates:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local chosen = room:askForPlayersChosen(player, candidates, self:objectName(),
            1, 1, "stzc_zlp_zenhui_choose", true, true)
        if chosen:isEmpty() then return false end
        local chooser = chosen:first()
        local choice = room:askForChoice(chooser, self:objectName(), "give+beadd")
        if choice == "give" then
            if chooser:getCardCount(true, true) > 0 then
                local id = room:askForCardChosen(chooser, chooser, "he", self:objectName(), false, sgs.Card_MethodNone)
                if id >= 0 then
                    local c = sgs.Sanguosha:getCard(id)
                    local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
                        chooser:objectName(), player:objectName(), self:objectName(), "")
                    room:moveCardTo(c, chooser, player, sgs.Player_PlaceHand, reason, false)
                end
            end
            use.from = chooser
            data:setValue(use)
        else
            use.to:append(chooser)
            room:sortByActionOrder(use.to)
            data:setValue(use)
        end
        return false
    end,
})

-- 骄矜：当你受到其他男性角色造成的伤害时，你可以弃置一张装备牌，防止此伤害。
stzc_zlp_jiaojin = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jiaojin",
    events = {sgs.DamageInflicted},
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if not damage.from or damage.from:objectName() == player:objectName() then return false end
        if not damage.from:isMale() then return false end
        if player:getEquips():isEmpty() or not player:canDiscard(player, "e") then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local id = room:askForCardChosen(player, player, "e", self:objectName(), false, sgs.Card_MethodDiscard)
        if id >= 0 then
            room:throwCard(id, player, player)
            return true
        end
        return false
    end,
})

stzc_zlp_sunluban:addSkill(stzc_zlp_zenhui)
stzc_zlp_sunluban:addSkill(stzc_zlp_jiaojin)

----------------------------------------------------------------------
-- 吴041 杀身成仁 祖茂 4HP
----------------------------------------------------------------------

stzc_zlp_zumao = sgs.General(sitianzicheng_wu, "stzc_zlp_zumao", "wu", 4)

-- 引兵：结束阶段，你可以将任意张非基本牌置于你的武将牌上；
--       当你受到【杀】或【决斗】造成的伤害后，你移去一张“引兵”牌。
stzc_zlp_yinbing = sgs.CreateTriggerSkill({
    name = "stzc_zlp_yinbing",
    events = {sgs.EventPhaseStart, sgs.Damaged},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Finish then return false end
            if player:getHandcardNum() < 1 then return false end
            if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
            while player:isAlive() and player:getHandcardNum() > 0 do
                local card = room:askForCard(player, "TrickCard|EquipCard|.|.|hand",
                    "@stzc_zlp_yinbing-put", data, sgs.Card_MethodNone)
                if not card then break end
                player:addToPile("stzc_zlp_yinbing_pile", card:getEffectiveId(), true)
            end
        else
            local damage = data:toDamage()
            if not damage.card then return false end
            if not (damage.card:isKindOf("Slash") or damage.card:isKindOf("Duel")) then return false end
            local pile = player:getPile("stzc_zlp_yinbing_pile")
            if pile:isEmpty() then return false end
            room:throwCard(pile:first(), self:objectName(), player, player)
        end
        return false
    end,
})

-- 绝地：锁定技，准备阶段，你选择一项：
--       令一名体力值不大于你的其他角色获得所有“引兵”牌，然后其回复1点体力并摸等量的牌；
--       或移去所有“引兵”牌，你将手牌摸至体力上限。
stzc_zlp_juedi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_juedi",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        local pile = player:getPile("stzc_zlp_yinbing_pile")
        local n = pile:length()
        if n < 1 then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        local candidates = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:getHp() <= player:getHp() then
                candidates:append(p)
            end
        end
        local choice = "discard"
        if not candidates:isEmpty() then
            choice = room:askForChoice(player, self:objectName(), "give+discard", data)
        end
        if choice == "give" then
            local to = room:askForPlayerChosen(player, candidates, self:objectName(),
                "stzc_zlp_juedi_choose", false, true)
            if to then
                for _, id in sgs.qlist(player:getPile("stzc_zlp_yinbing_pile")) do
                    local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
                        player:objectName(), to:objectName(), self:objectName(), "")
                    room:moveCardTo(sgs.Sanguosha:getCard(id), player, to,
                        sgs.Player_PlaceHand, reason, false)
                end
                if to:isAlive() then
                    room:recover(to, sgs.RecoverStruct(player, nil, 1, self:objectName()))
                    to:drawCards(n, self:objectName())
                end
            end
        else
            for _, id in sgs.qlist(player:getPile("stzc_zlp_yinbing_pile")) do
                room:throwCard(id, self:objectName(), player, player)
            end
            local rest = player:getMaxHp() - player:getHandcardNum()
            if rest > 0 then
                player:drawCards(rest, self:objectName())
            end
        end
        return false
    end,
})

stzc_zlp_zumao:addSkill(stzc_zlp_yinbing)
stzc_zlp_zumao:addSkill(stzc_zlp_juedi)

----------------------------------------------------------------------
-- 吴043 矩步凋芳 孙鲁育 3HP
----------------------------------------------------------------------

stzc_zlp_sunluyu = sgs.General(sitianzicheng_wu, "stzc_zlp_sunluyu", "wu", 3, false)

-- 魅步：每轮限一次，其他角色的出牌阶段开始时，若你不在其攻击范围内，
--       你可以令其本回合锦囊牌视为【杀】，若如此做，本回合你视为在其攻击范围内。
stzc_zlp_meibu_filter = sgs.CreateFilterSkill({
    name = "#stzc_zlp_meibu-filter",
    view_filter = function(self, to_select)
        return to_select:getTypeId() == sgs.Card_TypeTrick
    end,
    view_as = function(self, originalCard)
        local slash = sgs.Sanguosha:cloneCard("slash", originalCard:getSuit(), originalCard:getNumber())
        if not slash then return nil end
        slash:setSkillName("_stzc_zlp_meibu")
        return slash
    end,
})

stzc_zlp_meibu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_meibu",
    events = {sgs.EventPhaseStart, sgs.EventPhaseChanging, sgs.RoundStart},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.RoundStart then
            for _, p in sgs.qlist(room:getAllPlayers()) do
                if p:getMark("stzc_zlp_meibu_round") > 0 then
                    room:setPlayerMark(p, "stzc_zlp_meibu_round", 0)
                end
            end
            return false
        elseif event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Play then return false end
            for _, sunluyu in sgs.qlist(room:getOtherPlayers(player)) do
                if sunluyu:isAlive() and sunluyu:hasSkill(self:objectName())
                    and sunluyu:getMark("stzc_zlp_meibu_round") <= 0
                    and not player:inMyAttackRange(sunluyu)
                    and room:askForSkillInvoke(sunluyu, self:objectName(), data) then
                    room:addPlayerMark(sunluyu, "stzc_zlp_meibu_round", 1)
                    if not player:hasSkill("#stzc_zlp_meibu-filter", true) then
                        room:acquireSkill(player, "#stzc_zlp_meibu-filter", false)
                        room:filterCards(player, player:getCards("he"), false, "#stzc_zlp_meibu-filter")
                    end
                    room:insertAttackRangePair(player, sunluyu)
                    player:setFlags("stzc_zlp_meibu_on")
                end
            end
        else
            local change = data:toPhaseChange()
            if change.to ~= sgs.Player_NotActive then return false end
            if player:hasFlag("stzc_zlp_meibu_on") then
                player:setFlags("-stzc_zlp_meibu_on")
                local s = room:findPlayerBySkillName(self:objectName())
                if s then
                    room:removeAttackRangePair(player, s)
                end
                room:detachSkillFromPlayer(player, "#stzc_zlp_meibu-filter", false, true)
                room:filterCards(player, player:getCards("he"), true, "#stzc_zlp_meibu-filter")
            end
        end
        return false
    end,
})

-- 穆穆：结束阶段，若你本回合没有对其他角色使用过牌，你可以选择一项：
--       弃置场上一张武器牌，然后摸一张牌；或获得场上一张防具牌，然后使用之。
stzc_zlp_mumu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_mumu",
    events = {sgs.CardUsed, sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardUsed then
            local use = data:toCardUse()
            if not use.from or use.from:objectName() ~= player:objectName() then return false end
            for _, to in sgs.qlist(use.to) do
                if to:objectName() ~= player:objectName() then
                    room:addPlayerMark(player, "stzc_zlp_mumu_used-Clear", 1)
                    break
                end
            end
            return false
        end
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:getMark("stzc_zlp_mumu_used-Clear") > 0 then return false end
        local weapon_players, armor_players = sgs.SPlayerList(), sgs.SPlayerList()
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if p:getWeapon() and player:canDiscard(p, p:getWeapon():getEffectiveId()) then
                weapon_players:append(p)
            end
            if p:getArmor() then
                armor_players:append(p)
            end
        end
        if weapon_players:isEmpty() and armor_players:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local choices = {}
        if not weapon_players:isEmpty() then table.insert(choices, "weapon") end
        if not armor_players:isEmpty() then table.insert(choices, "armor") end
        local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
        if choice == "weapon" then
            local victim = room:askForPlayerChosen(player, weapon_players, self:objectName(),
                "stzc_zlp_mumu_weapon", false, true)
            if victim and victim:getWeapon() then
                room:throwCard(victim:getWeapon(), victim, player)
                player:drawCards(1, self:objectName())
            end
        else
            local victim = room:askForPlayerChosen(player, armor_players, self:objectName(),
                "stzc_zlp_mumu_armor", false, true)
            if victim and victim:getArmor() then
                local equip = sgs.Sanguosha:getCard(victim:getArmor():getEffectiveId())
                player:obtainCard(equip, true)
                if player:isAlive() then
                    room:useCard(sgs.CardUseStruct(equip, player, player))
                end
            end
        end
        return false
    end,
})

stzc_zlp_sunluyu:addSkill(stzc_zlp_meibu)
stzc_zlp_sunluyu:addSkill(stzc_zlp_mumu)

----------------------------------------------------------------------
-- 注册全局技能
----------------------------------------------------------------------

sitianzicheng_wu:addSkills(stzc_zlp_jiuyuan_rule)
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_kuru", "#stzc_zlp_kuru_slash")
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_yingzi", "#stzc_zlp_yingzi_max")
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_yicheng", "stzc_zlp_yicheng_effect")
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_xuanfeng", "stzc_zlp_xuanfeng_count")
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_gongji", "#stzc_zlp_gongji_range")
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_meibu", "#stzc_zlp_meibu-filter")
sitianzicheng_wu:addSkills(stzc_zlp_yingzi_max)
sitianzicheng_wu:addSkills(stzc_zlp_yicheng_effect)
sitianzicheng_wu:addSkills(stzc_zlp_xuanfeng_count)
sitianzicheng_wu:addSkills(stzc_zlp_gongji_range)
sitianzicheng_wu:addSkills(stzc_zlp_meibu_filter)

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng_wu"] = "吴将包",

    -- 吴001 孙权
    ["stzc_zlp_sunquan"] = "孙权",
    ["#stzc_zlp_sunquan"] = "雄略命世",
    ["stzc_zlp_zhiheng"] = "制衡",
    [":stzc_zlp_zhiheng"] = "出牌阶段限一次，你可以弃置至多X张牌（X为势力数），摸等量的牌。",
    ["stzc_zlp_zhihengCard"] = "制衡",
    ["stzc_zlp_jiuyuan"] = "救援",
    [":stzc_zlp_jiuyuan"] = "主公技，其他吴势力角色于其出牌阶段可以对你使用【桃】；其他吴势力角色对处于濒死状态的你使用【桃】回复的体力+1。",
    ["stzc_zlp_jiuyuanCard"] = "救援",

    -- 吴002 甘宁
    ["stzc_zlp_ganning"] = "甘宁",
    ["#stzc_zlp_ganning"] = "孤楫击川",
    ["tenyearyongjinMark"] = "勇进",

    -- 吴004 黄盖
    ["stzc_zlp_huanggai"] = "黄盖",
    ["#stzc_zlp_huanggai"] = "奋身出命",
    ["stzc_zlp_kuru"] = "苦肉",
    [":stzc_zlp_kuru"] = "出牌阶段限一次，你可以弃置一张牌并失去1点体力，然后摸三张牌。若如此做，本回合你可以额外使用一张【杀】。",
    ["stzc_zlp_kuruCard"] = "苦肉",

    -- 吴008 孙尚香
    ["stzc_zlp_sunshangxiang"] = "孙尚香",
    ["#stzc_zlp_sunshangxiang"] = "辛神虎魄",
    ["stzc_zlp_xiaoji"] = "枭姬",
    [":stzc_zlp_xiaoji"] = "当你失去装备区里的牌后，你可以摸两张牌。",
    ["stzc_zlp_jieyin"] = "结姻",
    [":stzc_zlp_jieyin"] = "出牌阶段限一次，你可以弃置两张手牌并选择一名其他男性角色，令你与其之中未受伤的角色摸一张牌，已受伤的角色回复1点体力。",
    ["stzc_zlp_jieyinCard"] = "结姻",

    -- 吴009 孙坚
    ["stzc_zlp_sunjian"] = "孙坚",
    ["#stzc_zlp_sunjian"] = "挽天孤赤",
    ["stzc_zlp_wulie"] = "武烈",
    [":stzc_zlp_wulie"] = "限定技，结束阶段，你可以令至多X名其他角色各获得1枚“护盾”（X为你的体力值），然后你失去等量的体力。",
    ["stzc_zlp_wulie_choose"] = "武烈：请选择至多X名其他角色（每名角色各获得1枚“护盾”）",

    -- 吴010 孙策
    ["stzc_zlp_sunce"] = "孙策",
    ["#stzc_zlp_sunce"] = "霸王临东",
    ["stzc_zlp_hunzi"] = "魂姿",
    [":stzc_zlp_hunzi"] = "觉醒技，准备阶段，若你的体力值为1，你减1点体力上限，获得“英姿”和“英魂”。",

    -- 吴003 吕蒙
    ["stzc_zlp_lvmeng"] = "吕蒙",
    ["#stzc_zlp_lvmeng"] = "千帆隐渡",

    -- 吴005 周瑜
    ["stzc_zlp_zhouyu"] = "周瑜",
    ["#stzc_zlp_zhouyu"] = "文武筹略",
    ["stzc_zlp_yingzi"] = "英姿",
    [":stzc_zlp_yingzi"] = "锁定技，摸牌阶段，你额外摸一张牌；你的手牌上限+X（X为你已损失的体力值）。",
    ["stzc_zlp_fanjian"] = "反间",
    [":stzc_zlp_fanjian"] = "出牌阶段限一次，你可以展示一张手牌并交给一名其他角色，其选择一项：展示手牌并弃置其所有与此牌花色相同的牌；或失去1点体力。",
    ["stzc_zlp_fanjianCard"] = "反间",

    -- 吴006 大乔
    ["stzc_zlp_daqiao"] = "大乔",
    ["#stzc_zlp_daqiao"] = "青灯燃蘅",

    -- 吴007 陆逊
    ["stzc_zlp_luxun"] = "陆逊",
    ["#stzc_zlp_luxun"] = "雄略儒身",
    ["stzc_zlp_dushi"] = "度势",
    [":stzc_zlp_dushi"] = "出牌阶段开始时，你可以选择至多一半角色（向下取整），令这些角色各摸两张牌，然后各弃置两张牌。",
    ["stzc_zlp_dushi_choose"] = "度势：请选择至多一半角色（向下取整），这些角色各摸两张牌，然后各弃置两张牌",

    -- 吴011 小乔
    ["stzc_zlp_xiaoqiao"] = "小乔",
    ["#stzc_zlp_xiaoqiao"] = "紫星祈月",
    ["stzc_zlp_tianxiang"] = "天香",
    [":stzc_zlp_tianxiang"] = "当你受到伤害时，你可以弃置一张红桃手牌，将此伤害转移给一名其他角色，然后你选择一项：令其摸一张牌；或令其摸X张牌（X为其已损失的体力值）。",
    ["@stzc_zlp_tianxiang-discard"] = "天香：请弃置一张红桃手牌",
    ["stzc_zlp_tianxiang_choose"] = "天香：请选择一名其他角色，将伤害转移给其",
    ["stzc_zlp_tianxiang_draw1"] = "令其摸一张牌",
    ["stzc_zlp_tianxiang_drawx"] = "令其摸X张牌",

    -- 吴012 太史慈
    ["stzc_zlp_taishici"] = "太史慈",
    ["#stzc_zlp_taishici"] = "笃魂烈魄",

    -- 吴013 周泰
    ["stzc_zlp_zhoutai"] = "周泰",
    ["#stzc_zlp_zhoutai"] = "名誉之痕",
    ["stzc_zlp_buqu"] = "不屈",
    [":stzc_zlp_buqu"] = "当你处于濒死状态时，你可以亮出牌堆顶一张牌，若此牌与你武将牌上所有牌的点数均不同，你将之置于你的武将牌上并回复1点体力。",
    ["stzc_zlp_fenji"] = "奋激",
    [":stzc_zlp_fenji"] = "一名角色的结束阶段，若其没有手牌，你可以令其摸两张牌，然后你失去1点体力。",

    -- 吴014 鲁肃
    ["stzc_zlp_lusu"] = "鲁肃",
    ["#stzc_zlp_lusu"] = "踏刃倾谈",

    -- 吴015 张昭&张纮
    ["stzc_zlp_zhangzhang"] = "张昭&张纮",
    ["#stzc_zlp_zhangzhang"] = "经天纬地",
    ["stzc_zlp_zhijian"] = "直谏",
    [":stzc_zlp_zhijian"] = "出牌阶段，你可以将手牌中的装备牌赠予其他角色，然后摸一张牌。",
    ["stzc_zlp_zhijianCard"] = "直谏",

    -- 吴016 丁奉
    ["stzc_zlp_dingfeng"] = "丁奉",
    ["#stzc_zlp_dingfeng"] = "雪径怒舞",

    -- 吴018 诸葛瑾
    ["stzc_zlp_zhugejin"] = "诸葛瑾",
    ["#stzc_zlp_zhugejin"] = "一力维盟",
    ["stzc_zlp_huanshi"] = "缓释",
    [":stzc_zlp_huanshi"] = "当一名角色的判定牌生效前，你可以令其观看你的一张牌，然后其可以令你打出此牌代替判定牌。",
    ["stzc_zlp_hongyuan"] = "弘援",
    [":stzc_zlp_hongyuan"] = "摸牌阶段，你可以少摸一张牌，令至多两名其他角色各摸一张牌。",
    ["stzc_zlp_hongyuan_choose"] = "弘援：请选择至多两名其他角色，这些角色各摸一张牌",

    -- 吴020 徐盛
    ["stzc_zlp_xusheng"] = "徐盛",
    ["#stzc_zlp_xusheng"] = "大江升壁",
    ["stzc_zlp_yicheng"] = "疑城",
    [":stzc_zlp_yicheng"] = "当一名角色成为【杀】的目标后，你可以令其摸一张牌，若如此做，当其使用【闪】抵消此【杀】后，其弃置一张牌。",

    -- 吴021 凌统
    ["stzc_zlp_lingtong"] = "凌统",
    ["#stzc_zlp_lingtong"] = "烈风国士",
    ["stzc_zlp_xuanfeng"] = "旋风",
    [":stzc_zlp_xuanfeng"] = "当你失去装备区里的牌后，或若你于弃牌阶段弃置了不少于两张牌，你可以依次弃置任意名角色共计至多两张牌。",
    ["stzc_zlp_xuanfeng_choose"] = "旋风：请选择一名角色，弃置其一张牌（至多两次）",

    -- 吴022 吕范
    ["stzc_zlp_lvfan"] = "吕范",
    ["#stzc_zlp_lvfan"] = "牦节雁翎",
    ["stzc_zlp_diandu"] = "调度",
    [":stzc_zlp_diandu"] = "出牌阶段限一次，你可以令一名装备区里有牌的角色摸一张牌，然后你移动其装备区里的一张牌。",
    ["stzc_zlp_dianduCard"] = "调度",
    ["stzc_zlp_diancai"] = "典财",
    [":stzc_zlp_diancai"] = "其他角色的出牌阶段结束时，若你于此阶段失去了至少X张牌（X为你的体力值），你可以摸牌至体力上限。",

    -- 吴023 陈武&董袭
    ["stzc_zlp_chenwudongxi"] = "陈武&董袭",
    ["#stzc_zlp_chenwudongxi"] = "壮怀激烈",
    ["stzc_zlp_duanxie"] = "断绁",
    [":stzc_zlp_duanxie"] = "出牌阶段限一次，你可以横置一名其他角色的武将牌，然后若你的武将牌未横置，则横置之并刷新此技能。",
    ["stzc_zlp_duanxieCard"] = "断绁",
    ["stzc_zlp_fenming"] = "奋命",
    [":stzc_zlp_fenming"] = "结束阶段，若你处于连环状态，你可以弃置所有处于连环状态的角色各一张牌。",

    -- 吴024 吴国太
    ["stzc_zlp_wuguotai"] = "吴国太",
    ["#stzc_zlp_wuguotai"] = "霖沐一方",

    -- 吴026 步练师
    ["stzc_zlp_bulianshi"] = "步练师",
    ["#stzc_zlp_bulianshi"] = "宠冠后庭",
    ["stzc_zlp_anxu"] = "安恤",
    [":stzc_zlp_anxu"] = "出牌阶段限一次，你可以选择两名手牌数不相等的其他角色，令其中手牌较多的角色将一张手牌交给手牌较少的角色，然后若这些角色手牌数相等，你摸一张牌或回复1点体力。",
    ["stzc_zlp_anxuCard"] = "安恤",

    -- 吴028 韩当
    ["stzc_zlp_handang"] = "韩当",
    ["#stzc_zlp_handang"] = "摧锋冒刃",
    ["stzc_zlp_gongji"] = "弓骑",
    [":stzc_zlp_gongji"] = "出牌阶段限一次，你可以弃置一张牌，令你本回合攻击范围无限。若此牌为装备牌，你弃置一名其他角色的一张牌。",
    ["stzc_zlp_gongjiCard"] = "弓骑",

    -- 吴029 潘璋&马忠
    ["stzc_zlp_panzhangmazhong"] = "潘璋&马忠",
    ["#stzc_zlp_panzhangmazhong"] = "锋刃斩虎",

    -- 吴030 虞翻
    ["stzc_zlp_yufan"] = "虞翻",
    ["#stzc_zlp_yufan"] = "古狂之格",

    -- 吴032 顾雍
    ["stzc_zlp_guyong"] = "顾雍",
    ["#stzc_zlp_guyong"] = "温润之磬",

    -- 吴033 孙鲁班
    ["stzc_zlp_sunluban"] = "孙鲁班",
    ["#stzc_zlp_sunluban"] = "肆行盛荼",
    ["stzc_zlp_zenhui"] = "谮毁",
    [":stzc_zlp_zenhui"] = "当你使用【杀】或黑色普通锦囊牌指定唯一目标时，你可以令另一名能成为此牌目标的其他角色选择一项：交给你一张牌，然后代替你成为此牌的使用者；或成为此牌的额外目标。",
    ["stzc_zlp_zenhui_choose"] = "谮毁：请选择一名能成为此牌目标的其他角色",
    ["stzc_zlp_jiaojin"] = "骄矜",
    [":stzc_zlp_jiaojin"] = "当你受到其他男性角色造成的伤害时，你可以弃置一张装备牌，防止此伤害。",

    -- 吴041 祖茂
    ["stzc_zlp_zumao"] = "祖茂",
    ["#stzc_zlp_zumao"] = "杀身成仁",
    ["stzc_zlp_yinbing"] = "引兵",
    [":stzc_zlp_yinbing"] = "结束阶段，你可以将任意张非基本牌置于你的武将牌上；当你受到【杀】或【决斗】造成的伤害后，你移去一张“引兵”牌。",
    ["@stzc_zlp_yinbing-put"] = "引兵：请选择一张非基本牌置于武将牌上（可连续选择或取消结束）",
    ["stzc_zlp_juedi"] = "绝地",
    [":stzc_zlp_juedi"] = "锁定技，准备阶段，你选择一项：令一名体力值不大于你的其他角色获得所有“引兵”牌，然后其回复1点体力并摸等量的牌；或移去所有“引兵”牌，你将手牌摸至体力上限。",
    ["stzc_zlp_juedi_choose"] = "绝地：请选择一名体力值不大于你的其他角色",

    -- 吴043 孙鲁育
    ["stzc_zlp_sunluyu"] = "孙鲁育",
    ["#stzc_zlp_sunluyu"] = "矩步凋芳",
    ["stzc_zlp_meibu"] = "魅步",
    [":stzc_zlp_meibu"] = "每轮限一次，其他角色的出牌阶段开始时，若你不在其攻击范围内，你可以令其本回合锦囊牌视为【杀】，若如此做，本回合你视为在其攻击范围内。",
    ["stzc_zlp_mumu"] = "穆穆",
    [":stzc_zlp_mumu"] = "结束阶段，若你本回合没有对其他角色使用过牌，你可以选择一项：弃置场上一张武器牌，然后摸一张牌；或获得场上一张防具牌，然后使用之。",
    ["stzc_zlp_mumu_weapon"] = "穆穆：请选择一名角色，弃置其装备区的武器牌",
    ["stzc_zlp_mumu_armor"] = "穆穆：请选择一名角色，获得其装备区的防具牌",

    -- 限定技标记
    ["stzc_zlp_wulie_mark"] = "武烈",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
stzc_zlp_keepalive = {
    stzc_zlp_zhiheng_card, stzc_zlp_zhiheng,
    stzc_zlp_jiuyuan_use_card, stzc_zlp_jiuyuan_use, stzc_zlp_jiuyuan_rule, stzc_zlp_jiuyuan,
    stzc_zlp_xiaoji,
    stzc_zlp_kuru_card, stzc_zlp_kuru, stzc_zlp_kuru_slash,
    stzc_zlp_jieyin_card, stzc_zlp_jieyin,
    stzc_zlp_wulie,
    stzc_zlp_yingzi, stzc_zlp_yingzi_max,
    stzc_zlp_hunzi,
    stzc_zlp_tianxiang,
    stzc_zlp_fanjian_card, stzc_zlp_fanjian,
    stzc_zlp_dushi,
    stzc_zlp_buqu, stzc_zlp_fenji,
    stzc_zlp_huanshi, stzc_zlp_hongyuan,
    stzc_zlp_yicheng, stzc_zlp_yicheng_effect,
    stzc_zlp_xuanfeng, stzc_zlp_xuanfeng_count,
    stzc_zlp_diandu_card, stzc_zlp_diandu, stzc_zlp_diancai,
    stzc_zlp_zhijian_card, stzc_zlp_zhijian,
    stzc_zlp_duanxie_card, stzc_zlp_duanxie, stzc_zlp_fenming,
    stzc_zlp_anxu_card, stzc_zlp_anxu,
    stzc_zlp_gongji_card, stzc_zlp_gongji, stzc_zlp_gongji_range,
    stzc_zlp_zenhui, stzc_zlp_jiaojin,
    stzc_zlp_yinbing, stzc_zlp_juedi,
    stzc_zlp_meibu_filter, stzc_zlp_meibu, stzc_zlp_mumu,
}

return {sitianzicheng_wu}
