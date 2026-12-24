-- 司天紫成·注略篇 吴将扩展（第一批：孙权、甘宁、黄盖、孙尚香、孙坚、孙策）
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

-- 勇进：限定技，出牌阶段，你可以依次移动场上至多三张装备牌。
stzc_zlp_yongjin_card = sgs.CreateSkillCard({
    name = "stzc_zlp_yongjinCard",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        room:doSuperLightbox(source, "stzc_zlp_yongjin")
        room:removePlayerMark(source, "@stzc_zlp_yongjin_mark")
        for i = 0, 2 do
            if source:isDead() then break end
            if room:moveField(source, "stzc_zlp_yongjin", i == 0, "e") < 0 then break end
        end
    end,
})

stzc_zlp_yongjin = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_yongjin",
    frequency = sgs.Skill_Limited,
    limit_mark = "@stzc_zlp_yongjin_mark",
    view_as = function(self)
        return stzc_zlp_yongjin_card:clone()
    end,
    enabled_at_play = function(self, player)
        if player:getMark("@stzc_zlp_yongjin_mark") <= 0 then return false end
        for _, p in sgs.qlist(player:getAliveSiblings(true)) do
            if not p:getEquips():isEmpty() then return true end
        end
        return false
    end,
})

stzc_zlp_ganning:addSkill("qixi")
stzc_zlp_ganning:addSkill(stzc_zlp_yongjin)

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

stzc_zlp_sunshangxiang:addSkill("xiaoji")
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
-- 吴010 霸王临东 孙策 4HP（山包原版，一字不改）
----------------------------------------------------------------------

stzc_zlp_sunce = sgs.General(sitianzicheng_wu, "stzc_zlp_sunce$", "wu", 4)
stzc_zlp_sunce:addSkill("jiang")
stzc_zlp_sunce:addSkill("hunzi")
stzc_zlp_sunce:addSkill("zhiba")

----------------------------------------------------------------------
-- 注册全局技能
----------------------------------------------------------------------

sitianzicheng_wu:addSkills(stzc_zlp_jiuyuan_rule)
sitianzicheng_wu:insertRelatedSkills("stzc_zlp_kuru", "#stzc_zlp_kuru_slash")

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng_wu"] = "司天紫成·吴将",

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
    ["stzc_zlp_yongjin"] = "勇进",
    [":stzc_zlp_yongjin"] = "限定技，出牌阶段，你可以依次移动场上至多三张装备牌。",
    ["stzc_zlp_yongjinCard"] = "勇进",

    -- 吴004 黄盖
    ["stzc_zlp_huanggai"] = "黄盖",
    ["#stzc_zlp_huanggai"] = "奋身出命",
    ["stzc_zlp_kuru"] = "苦肉",
    [":stzc_zlp_kuru"] = "出牌阶段限一次，你可以弃置一张牌并失去1点体力，然后摸三张牌。若如此做，本回合你可以额外使用一张【杀】。",
    ["stzc_zlp_kuruCard"] = "苦肉",

    -- 吴008 孙尚香
    ["stzc_zlp_sunshangxiang"] = "孙尚香",
    ["#stzc_zlp_sunshangxiang"] = "辛神虎魄",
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

    -- 限定技标记
    ["stzc_zlp_yongjin_mark"] = "勇进",
    ["stzc_zlp_wulie_mark"] = "武烈",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
stzc_zlp_keepalive = {
    stzc_zlp_zhiheng_card, stzc_zlp_zhiheng,
    stzc_zlp_jiuyuan_use_card, stzc_zlp_jiuyuan_use, stzc_zlp_jiuyuan_rule, stzc_zlp_jiuyuan,
    stzc_zlp_yongjin_card, stzc_zlp_yongjin,
    stzc_zlp_kuru_card, stzc_zlp_kuru, stzc_zlp_kuru_slash,
    stzc_zlp_jieyin_card, stzc_zlp_jieyin,
    stzc_zlp_wulie,
}

return {sitianzicheng_wu}
