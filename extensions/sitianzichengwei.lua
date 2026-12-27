-- 司天紫成·注略篇 魏将扩展（全部30将，对应文档编号 魏001-魏053 中的 30 名存在武将）
-- 依据：司天紫成mod_docs/魏将文档.docx、司天紫成mod_docs/魏将技能对照.md、司天紫成mod_docs/魏将技能复用核对.md
-- 说明：按“魏将技能复用核对.md”执行——功能对应的官方技能一律复用（addSkill "官方ID"），
--       没有官方版本或官方行为不符的（反馈/裸衣/解围/骁果/恂恂/护援/横江/镇军/称象/仁心）以 stzc_zlp_ 前缀自写。

local sitianzicheng_wei = sgs.Package("sitianzicheng_wei", sgs.Package_GeneralPack)

----------------------------------------------------------------------
-- 本地工具
----------------------------------------------------------------------

-- 视作技能筛选时拿不到玩家参数，enabled_at_play 里先记下当前玩家；
-- 若未被调用则退回 sgs.Self（无 GUI 的 -selftest 下为 nil，直接判否避免崩溃）。
local view_ctx = { player = nil }
local function current_view_player()
    local p = view_ctx.player
    if not p then p = sgs.Self end
    return p
end

----------------------------------------------------------------------
-- 魏001 代天匡汉 曹操 4HP
-- 奸雄/护驾 复用官方 jianxiong/hujia
----------------------------------------------------------------------

stzc_zlp_wei001 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei001$", "wei", 4)

stzc_zlp_wei001:addSkill("jianxiong")

stzc_zlp_wei001:addSkill("hujia")

----------------------------------------------------------------------
-- 魏002 难测冢虎 司马懿 3HP
-- 鬼才 复用官方；反馈为改版，自写（OL 式观看整个区域）
----------------------------------------------------------------------

stzc_zlp_wei002 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei002", "wei", 3)

-- 反馈：当你受到1点伤害后，你可以观看伤害来源的整个区域并获得其一张牌（OL 式）。
stzc_zlp_fankui = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fankui",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            local from = damage.from
            if not from or from:isDead() or from:getCards("hej"):length() < 1 then break end
            if not room:askForSkillInvoke(player, self:objectName(), data) then break end
            -- 观看伤害来源的整个区域（handcard_visible = true）并获得其中一张
            local id = room:askForCardChosen(player, from, "hej", self:objectName(),
                true, sgs.Card_MethodGet)
            if id < 0 then break end
            room:obtainCard(player, id, self:objectName(), false)
        end
        return false
    end,
})

stzc_zlp_wei002:addSkill(stzc_zlp_fankui)
stzc_zlp_wei002:addSkill("guicai")

----------------------------------------------------------------------
-- 魏003 苍心蕴烈 夏侯惇 4HP
-- 刚烈 复用官方 ganglie
----------------------------------------------------------------------

stzc_zlp_wei003 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei003", "wei", 4)

stzc_zlp_wei003:addSkill("ganglie")

----------------------------------------------------------------------
-- 魏004 征云裂川 张辽 4HP
-- 突袭 复用官方 tenyeartuxi（任意张）
----------------------------------------------------------------------

stzc_zlp_wei004 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei004", "wei", 4)

stzc_zlp_wei004:addSkill("tenyeartuxi")

----------------------------------------------------------------------
-- 魏005 虎臂当骑 许褚 4HP
-- 裸衣：文档为出牌阶段弃装备牌或红色基本牌，自写
----------------------------------------------------------------------

stzc_zlp_wei005 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei005", "wei", 4)

-- 裸衣：出牌阶段开始时，你可以弃置一张装备牌或红色基本牌，然后本回合你使用【杀】或【决斗】对目标角色造成伤害时，此伤害+1。
stzc_zlp_luoyi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_luoyi",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Play then return false end
        if player:getMark("stzc_zlp_luoyi-Clear") > 0 then return false end
        local has_equip = false
        for _, c in sgs.qlist(player:getCards("he")) do
            if c:isKindOf("EquipCard") and player:canDiscard(player, c:getId()) then
                has_equip = true
                break
            end
        end
        local has_red = false
        for _, c in sgs.qlist(player:getHandcards()) do
            if c:isRed() and c:isKindOf("BasicCard") and player:canDiscard(player, c:getId()) then
                has_red = true
                break
            end
        end
        if not has_equip and not has_red then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local choice
        if has_equip and has_red then
            choice = room:askForChoice(player, self:objectName(),
                "stzc_zlp_luoyi_equip+stzc_zlp_luoyi_red", data)
        elseif has_equip then
            choice = "stzc_zlp_luoyi_equip"
        else
            choice = "stzc_zlp_luoyi_red"
        end
        local card
        if choice == "stzc_zlp_luoyi_equip" then
            card = room:askForCard(player, "EquipCard", "@stzc_zlp_luoyi_equip",
                data, sgs.Card_MethodDiscard)
        else
            card = room:askForCard(player, "BasicCard|red", "@stzc_zlp_luoyi_red",
                data, sgs.Card_MethodDiscard)
        end
        if not card then return false end
        room:throwCard(card, self:objectName(), player)
        room:addPlayerMark(player, "stzc_zlp_luoyi-Clear", 1)
        return false
    end,
})

stzc_zlp_wei005:addSkill(stzc_zlp_luoyi)

----------------------------------------------------------------------
-- 魏006 夭亡奇佐 郭嘉 3HP
-- 天妒/遗计 复用官方 tiandu/tenyearyiji
----------------------------------------------------------------------

stzc_zlp_wei006 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei006", "wei", 3)

stzc_zlp_wei006:addSkill("tiandu")

stzc_zlp_wei006:addSkill("tenyearyiji")

----------------------------------------------------------------------
-- 魏007 雅瑄贮阁 甄姬 3HP
-- 倾国/洛神 复用官方 qingguo/luoshen
----------------------------------------------------------------------

stzc_zlp_wei007 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei007", "wei", 3, false)

stzc_zlp_wei007:addSkill("luoshen")

stzc_zlp_wei007:addSkill("qingguo")

----------------------------------------------------------------------
-- 魏008 飞豹踏魂 夏侯渊 4HP
-- 神速 复用官方 tenyearshensu（界版三项选择）
----------------------------------------------------------------------

stzc_zlp_wei008 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei008", "wei", 4)

stzc_zlp_wei008:addSkill("tenyearshensu")

----------------------------------------------------------------------
-- 魏009 邦梁国柱 张郃 4HP
-- 巧变 复用官方 qiaobian
----------------------------------------------------------------------

stzc_zlp_wei009 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei009", "wei", 4)

stzc_zlp_wei009:addSkill("qiaobian")

----------------------------------------------------------------------
-- 魏010 风堪亚夫 徐晃 4HP
-- 断粮/截辎 复用官方 tenyearduanliang/tenyearjiezi
----------------------------------------------------------------------

stzc_zlp_wei010 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei010", "wei", 4)

stzc_zlp_wei010:addSkill("tenyearduanliang")

stzc_zlp_wei010:addSkill("tenyearjiezi")

----------------------------------------------------------------------
-- 魏011 天将临城 曹仁 4HP
-- 据守 复用官方 tenyearjushou；解围为 tenyearjiewei 前半截，自写
----------------------------------------------------------------------

stzc_zlp_wei011 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei011", "wei", 4)

-- 解围：你可以将装备区里的牌当【无懈可击】使用。
stzc_zlp_jiewei = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_jiewei",
    filter_pattern = ".|.|.|equipped",
    response_pattern = "nullification",
    view_filter = function(self, to_select)
        local me = current_view_player()
        if not me then return false end
        return to_select:isEquipped() and to_select:isKindOf("EquipCard")
            and not me:isJilei(to_select)
    end,
    view_as = function(self, card)
        local nullification = sgs.Sanguosha:cloneCard("nullification", card:getSuit(), card:getNumber())
        if not nullification then return nil end
        nullification:addSubcard(card:getId())
        nullification:setSkillName(self:objectName())
        return nullification
    end,
    enabled_at_play = function(self, player)
        return false
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == "nullification"
    end,
    enabled_at_nullification = function(self, player)
        return not player:getEquips():isEmpty()
    end,
})

stzc_zlp_wei011:addSkill("tenyearjushou")

stzc_zlp_wei011:addSkill(stzc_zlp_jiewei)

----------------------------------------------------------------------
-- 魏012 天戟佑军 典韦 4HP
-- 强袭 复用官方 mobileqiangxi
----------------------------------------------------------------------

stzc_zlp_wei012 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei012", "wei", 4)

stzc_zlp_wei012:addSkill("mobileqiangxi")

----------------------------------------------------------------------
-- 魏013 君远香留 荀彧 3HP
-- 驱虎/节命 复用官方 quhu/jieming
----------------------------------------------------------------------

stzc_zlp_wei013 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei013", "wei", 3)

stzc_zlp_wei013:addSkill("quhu")

stzc_zlp_wei013:addSkill("jieming")

----------------------------------------------------------------------
-- 魏014 承命易天 曹丕 3HP
-- 行殇/放逐/颂威 复用官方 xingshang/fangzhu/songwei
----------------------------------------------------------------------

stzc_zlp_wei014 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei014$", "wei", 3)

stzc_zlp_wei014:addSkill("xingshang")

stzc_zlp_wei014:addSkill("fangzhu")

stzc_zlp_wei014:addSkill("songwei")

----------------------------------------------------------------------
-- 魏015 国勋一搏 邓艾 4HP
-- 屯田/凿险 复用官方 tuntian/zaoxian（官方凿险觉醒自动获得急袭）
----------------------------------------------------------------------

stzc_zlp_wei015 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei015", "wei", 4)

stzc_zlp_wei015:addSkill("tuntian")

stzc_zlp_wei015:addSkill("zaoxian")

----------------------------------------------------------------------
-- 魏016 摧砦折锋 乐进 4HP
-- 骁果：文档为十周年版（含回血部分），引擎内骁果为国战版，自写
----------------------------------------------------------------------

stzc_zlp_wei016 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei016", "wei", 4)

-- 骁果：其他角色的结束阶段，你可以弃置一张基本牌并对其造成1点伤害，
--       然后其可以弃置其装备区里的一张牌并回复1点体力。
stzc_zlp_xiaoguo = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xiaoguo",
    events = {sgs.EventPhaseStart},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        for _, yuejin in sgs.qlist(room:getOtherPlayers(player)) do
            if not yuejin:isAlive() or not yuejin:hasSkill(self:objectName()) then continue end
            if not yuejin:canDiscard(yuejin, "h") then continue end
            local card = room:askForCard(yuejin, "BasicCard", "@stzc_zlp_xiaoguo",
                data, sgs.Card_MethodDiscard)
            if not card then continue end
            room:throwCard(card, self:objectName(), yuejin, yuejin)
            if player:isAlive() and yuejin:isAlive() then
                room:damage(sgs.DamageStruct(self:objectName(), yuejin, player, 1))
            end
            if player:isAlive() and not player:getEquips():isEmpty() then
                local eq = room:askForCard(player, ".|.|.|equipped", "@stzc_zlp_xiaoguo_discard",
                    data, sgs.Card_MethodDiscard, yuejin)
                if eq then
                    room:throwCard(eq, self:objectName(), player, yuejin)
                    if player:isAlive() then
                        room:recover(player, sgs.RecoverStruct(yuejin, nil, 1, self:objectName()))
                    end
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei016:addSkill(stzc_zlp_xiaoguo)

----------------------------------------------------------------------
-- 魏017 恂恂长者 李典 3HP
-- 恂恂 自写（双将模式结算考虑）；忘隙 复用官方 wangxi
----------------------------------------------------------------------

stzc_zlp_wei017 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei017", "wei", 3)

-- 恂恂：摸牌阶段开始时，你可以观看牌堆顶的四张牌，然后将其中两张牌置于牌堆顶，其余的牌置于牌堆底。
stzc_zlp_xunxun = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xunxun",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Draw then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local ids = room:getNCards(4)
        if ids:length() < 1 then return false end
        room:fillAG(ids, player)
        local top = sgs.IntList()
        for i = 1, 2 do
            if ids:length() < 1 then break end
            local id = room:askForAG(player, ids, false, self:objectName())
            if id < 0 then break end
            ids:removeOne(id)
            top:append(id)
        end
        room:clearAG(player)
        if top:length() > 0 then
            room:askForGuanxing(player, top, sgs.Room_GuanxingUpOnly)
        end
        if ids:length() > 0 then
            room:askForGuanxing(player, ids, sgs.Room_GuanxingDownOnly)
        end
        return false
    end,
})

stzc_zlp_wei017:addSkill(stzc_zlp_xunxun)
stzc_zlp_wei017:addSkill("wangxi")

----------------------------------------------------------------------
-- 魏018 福将擎君 曹洪 4HP
-- 护援：与国战护援不同（文档允许任意牌），自写
----------------------------------------------------------------------

stzc_zlp_wei018 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei018", "wei", 4)

-- 护援：结束阶段，你可以将一张牌交给一名其他角色并展示之，若此牌为装备牌，其可以使用之，
--       且你可以弃置一名角色区域里的一张牌。
stzc_zlp_huyuan = sgs.CreateTriggerSkill({
    name = "stzc_zlp_huyuan",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:isNude() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local id = room:askForCardChosen(player, player, "he", self:objectName(),
            true, sgs.Card_MethodNone)
        if id < 0 then return false end
        local card = sgs.Sanguosha:getCard(id)
        if not card then return false end
        local to = room:askForPlayerChosen(player, room:getOtherPlayers(player),
            self:objectName(), "@stzc_zlp_huyuan", false, true)
        if not to then return false end
        room:showCard(player, id, to)
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
            player:objectName(), to:objectName(), self:objectName(), "")
        room:moveCardTo(card, player, to, sgs.Player_PlaceHand, reason, true)
        if card:isKindOf("EquipCard") and to:isAlive()
            and room:getCardOwner(id) == to and not to:isLocked(card) then
            if room:askForSkillInvoke(to, self:objectName(), data) then
                room:useCard(sgs.CardUseStruct(card, to, to))
            end
        end
        if player:isAlive() then
            local candidates = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getAlivePlayers()) do
                if p:getCardCount(true, true) > 0 then
                    candidates:append(p)
                end
            end
            if not candidates:isEmpty() then
                local victim = room:askForPlayerChosen(player, candidates, self:objectName(),
                    "@stzc_zlp_huyuan_discard", true, true)
                if victim then
                    local did = room:askForCardChosen(player, victim, "hej", self:objectName(),
                        false, sgs.Card_MethodDiscard)
                    if did >= 0 then
                        room:throwCard(did, victim, player)
                    end
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei018:addSkill(stzc_zlp_huyuan)

----------------------------------------------------------------------
-- 魏020 策佚名传 荀攸 3HP
-- 奇策 复用官方 qice；智愚 复用官方 zhiyu
----------------------------------------------------------------------

stzc_zlp_wei020 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei020", "wei", 3)

stzc_zlp_wei020:addSkill("qice")
stzc_zlp_wei020:addSkill("zhiyu")

----------------------------------------------------------------------
-- 魏023 仗气横江 臧霸 4HP
-- 横江：HMomentum 版改“摸X张牌”，自写（无“弃牌摸1”分支）
----------------------------------------------------------------------

stzc_zlp_wei023 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei023", "wei", 4)

-- 横江：当你受到1点伤害后，你可以令当前回合角色本回合手牌上限-1。
--       然后若该角色于本回合的弃牌阶段内没有弃置牌，你于回合结束时摸X张牌（X为你本回合内发动此技能的次数）。
stzc_zlp_hengjiang = sgs.CreateTriggerSkill({
    name = "stzc_zlp_hengjiang",
    events = {sgs.Damaged, sgs.CardsMoveOneTime, sgs.EventPhaseChanging},
    global = true,
    can_trigger = function(self, target)
        return target ~= nil
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.EventPhaseChanging then
            if data:toPhaseChange().to ~= sgs.Player_NotActive then return false end
            for _, p in sgs.qlist(room:getAllPlayers()) do
                if p:getMark("stzc_zlp_hengjiang_use-Clear") > 0 then
                    room:sendCompulsoryTriggerLog(p, self:objectName())
                    local zangba = room:findPlayerBySkillName(self:objectName())
                    if zangba and zangba:isAlive() then
                        local tag = player:getTag("stzc_zlp_hengjiang_discard")
                        if not (tag and tag:toBool()) then
                            zangba:drawCards(p:getMark("stzc_zlp_hengjiang_use-Clear"), self:objectName())
                        end
                    end
                end
            end
            player:setTag("stzc_zlp_hengjiang_discard", sgs.QVariant(false))
        elseif event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.from and move.from:objectName() == player:objectName()
                and player:getPhase() == sgs.Player_Discard
                and (move.reason.m_reason & sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD
                and move.card_ids:length() > 0 then
                player:setTag("stzc_zlp_hengjiang_discard", sgs.QVariant(true))
            end
        elseif player:hasTurn() and player:hasSkill(self:objectName()) then
            local damage = data:toDamage()
            local current = room:getCurrent()
            if not current or current:isDead() then return false end
            for i = 1, damage.damage do
                if not player:isAlive() then break end
                if not room:askForSkillInvoke(player, self:objectName(), data) then break end
                room:addPlayerMark(player, "stzc_zlp_hengjiang_use-Clear", 1)
                room:addMaxCards(current, -1, true)
            end
        end
        return false
    end,
})

stzc_zlp_wei023:addSkill(stzc_zlp_hengjiang)

----------------------------------------------------------------------
-- 魏024 难终良将 于禁 4HP
-- 镇军：文档为定制版本，自写
----------------------------------------------------------------------

stzc_zlp_wei024 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei024", "wei", 4)

-- 镇军：出牌阶段开始时，你可以将一张手牌交给一名其他角色，令其使用一张非黑色的【杀】：
--       若其执行，你摸一张牌；若其不执行，你可以对其造成1点伤害。
stzc_zlp_zhenjun = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zhenjun",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Play then return false end
        if player:getHandcardNum() < 1 then return false end
        local others = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() then others:append(p) end
        end
        if others:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local id = room:askForCardChosen(player, player, "h", self:objectName(),
            true, sgs.Card_MethodNone)
        if id < 0 then return false end
        local card = sgs.Sanguosha:getCard(id)
        if not card then return false end
        local to = room:askForPlayerChosen(player, others, self:objectName(),
            "@stzc_zlp_zhenjun", false, true)
        if not to then return false end
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
            player:objectName(), to:objectName(), self:objectName(), "")
        room:moveCardTo(card, player, to, sgs.Player_PlaceHand, reason, false)
        local executed = false
        if to:isAlive() then
            local slash = room:askForCard(to, "Slash|red", "@stzc_zlp_zhenjun_slash",
                data, sgs.Card_MethodNone)
            if slash and not slash:isBlack() and to:isAlive() then
                local targets = sgs.SPlayerList()
                for _, p in sgs.qlist(room:getOtherPlayers(to)) do
                    if p:isAlive() and to:canSlash(p, slash, true) then
                        targets:append(p)
                    end
                end
                if not targets:isEmpty() then
                    local target = room:askForPlayerChosen(to, targets, self:objectName(),
                        "@stzc_zlp_zhenjun_target", true, true)
                    if target then
                        room:useCard(sgs.CardUseStruct(slash, to, target))
                        executed = true
                    end
                end
            end
        end
        if not player:isAlive() then return false end
        if executed then
            player:drawCards(1, self:objectName())
        elseif to:isAlive() and room:askForSkillInvoke(player, self:objectName(), data) then
            room:damage(sgs.DamageStruct(self:objectName(), player, to, 1))
        end
        return false
    end,
})

stzc_zlp_wei024:addSkill(stzc_zlp_zhenjun)

----------------------------------------------------------------------
-- 魏026 凌风壮笔 曹植 3HP
-- 落英/酒诗 复用官方 luoying/jiushi
----------------------------------------------------------------------

stzc_zlp_wei026 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei026", "wei", 3)

stzc_zlp_wei026:addSkill("luoying")

stzc_zlp_wei026:addSkill("jiushi")

----------------------------------------------------------------------
-- 魏027 潜德仪代 张春华 3HP
-- 伤逝/绝情 复用官方 shangshi/jueqing
----------------------------------------------------------------------

stzc_zlp_wei027 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei027", "wei", 3, false)

stzc_zlp_wei027:addSkill("shangshi")

stzc_zlp_wei027:addSkill("jueqing")

----------------------------------------------------------------------
-- 魏028 谋谟自图 钟会 4HP
-- 权计/自立 复用官方 quanji/zili（官方 zili 觉醒自动获得 paiyi）
----------------------------------------------------------------------

stzc_zlp_wei028 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei028", "wei", 4)

stzc_zlp_wei028:addSkill("quanji")

stzc_zlp_wei028:addSkill("zili")

----------------------------------------------------------------------
-- 魏029 黄须威虎 曹彰 4HP
-- 将驰 复用官方 tenyearjiangchi
----------------------------------------------------------------------

stzc_zlp_wei029 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei029", "wei", 4)

stzc_zlp_wei029:addSkill("tenyearjiangchi")

----------------------------------------------------------------------
-- 魏030 巾帼决意 王异 3HP
-- 贞烈 复用官方 zhenlie；秘计 复用 secondmiji（逐字一致）
----------------------------------------------------------------------

stzc_zlp_wei030 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei030", "wei", 3, false)

stzc_zlp_wei030:addSkill("zhenlie")

stzc_zlp_wei030:addSkill("secondmiji")

----------------------------------------------------------------------
-- 魏031 禀仁天植 曹冲 3HP
-- 称象/仁心均为文档改版，自写
----------------------------------------------------------------------

stzc_zlp_wei031 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei031", "wei", 3)

-- 称象：摸牌阶段，你可以改为亮出牌堆顶的四张牌，然后你获得其中的任意张点数之和不大于13的牌。
stzc_zlp_chengxiang = sgs.CreateTriggerSkill({
    name = "stzc_zlp_chengxiang",
    events = {sgs.DrawNCards},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local draw = data:toDraw()
        if draw.reason ~= "draw_phase" then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        draw.num = 0
        data:setValue(draw)
        local ids = room:getNCards(4)
        if ids:length() < 1 then return false end
        room:fillAG(ids, player)
        local taken = sgs.IntList()
        while ids:length() > 0 do
            local sum = 0
            for _, tid in sgs.qlist(taken) do
                sum = sum + sgs.Sanguosha:getCard(tid):getNumber()
            end
            local avail = sgs.IntList()
            for _, tid in sgs.qlist(ids) do
                if sum + sgs.Sanguosha:getCard(tid):getNumber() <= 13 then
                    avail:append(tid)
                end
            end
            if avail:length() < 1 then break end
            local id = room:askForAG(player, avail, true, self:objectName(), "@stzc_zlp_chengxiang_get")
            if id < 0 then break end
            ids:removeOne(id)
            taken:append(id)
        end
        room:clearAG(player)
        for _, id in sgs.qlist(taken) do
            if player:isAlive() then
                room:obtainCard(player, id, self:objectName(), true)
            end
        end
        for _, id in sgs.qlist(ids) do
            room:throwCard(id, self:objectName(), player, player)
        end
        return false
    end,
})

-- 仁心：当一名角色处于濒死状态时，你可以将一张装备牌当【桃】使用。
stzc_zlp_renxin = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_renxin",
    filter_pattern = "EquipCard",
    response_pattern = "peach",
    view_filter = function(self, to_select)
        local me = current_view_player()
        if not me then return false end
        return to_select:isKindOf("EquipCard") and not me:isJilei(to_select)
    end,
    view_as = function(self, card)
        if not card:isKindOf("EquipCard") then return nil end
        local peach = sgs.Sanguosha:cloneCard("peach", card:getSuit(), card:getNumber())
        if not peach then return nil end
        peach:addSubcard(card:getId())
        peach:setSkillName(self:objectName())
        return peach
    end,
    enabled_at_play = function(self, player)
        return false
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern:find("peach", 1, true) ~= nil
    end,
})

stzc_zlp_wei031:addSkill(stzc_zlp_chengxiang)
stzc_zlp_wei031:addSkill(stzc_zlp_renxin)

----------------------------------------------------------------------
-- 魏042 渊才旷风 杨修 3HP
-- 啖酪/鸡肋 复用官方 tenyeardanlao/tenyearjilei
----------------------------------------------------------------------

stzc_zlp_wei042 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei042", "wei", 3)

stzc_zlp_wei042:addSkill("tenyeardanlao")

stzc_zlp_wei042:addSkill("tenyearjilei")

----------------------------------------------------------------------
-- 魏049 仁者必勇 曹昂 4HP
-- 慷忾 复用官方 kangkai
----------------------------------------------------------------------

stzc_zlp_wei049 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei049", "wei", 4)

stzc_zlp_wei049:addSkill("kangkai")

----------------------------------------------------------------------
-- 魏053 经行合一 王基 3HP
-- 奇制 复用官方 qizhi；进趋 复用 jinqu（逐字一致）
----------------------------------------------------------------------

stzc_zlp_wei053 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei053", "wei", 3)

stzc_zlp_wei053:addSkill("qizhi")

stzc_zlp_wei053:addSkill("jinqu")

----------------------------------------------------------------------
-- 注册全局技能与关联技能
----------------------------------------------------------------------

sitianzicheng_wei:insertRelatedSkills("stzc_zlp_luoyi", "#stzc_zlp_luoyi-buff")

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng_wei"] = "司天紫成·注略篇 魏将包",

    -- 魏001 曹操
    ["stzc_zlp_wei001"] = "曹操",
    ["#stzc_zlp_wei001"] = "代天匡汉",

    -- 魏002 司马懿
    ["stzc_zlp_wei002"] = "司马懿",
    ["#stzc_zlp_wei002"] = "难测冢虎",
    ["stzc_zlp_fankui"] = "反馈",
    [":stzc_zlp_fankui"] = "当你受到1点伤害后，你可以观看伤害来源的手牌并获得其一张牌。",

    -- 魏003 夏侯惇
    ["stzc_zlp_wei003"] = "夏侯惇",
    ["#stzc_zlp_wei003"] = "苍心蕴烈",

    -- 魏004 张辽
    ["stzc_zlp_wei004"] = "张辽",
    ["#stzc_zlp_wei004"] = "征云裂川",

    -- 魏005 许褚
    ["stzc_zlp_wei005"] = "许褚",
    ["#stzc_zlp_wei005"] = "虎臂当骑",
    ["stzc_zlp_luoyi"] = "裸衣",
    [":stzc_zlp_luoyi"] = "出牌阶段开始时，你可以弃置一张装备牌或红色基本牌，然后本回合你使用【杀】或【决斗】对目标角色造成伤害时，此伤害+1。",
    ["stzc_zlp_luoyi_equip"] = "弃置一张装备牌",
    ["stzc_zlp_luoyi_red"] = "弃置一张红色基本牌",
    ["@stzc_zlp_luoyi_equip"] = "裸衣：请弃置一张装备牌",
    ["@stzc_zlp_luoyi_red"] = "裸衣：请弃置一张红色基本牌",

    -- 魏006 郭嘉
    ["stzc_zlp_wei006"] = "郭嘉",
    ["#stzc_zlp_wei006"] = "夭亡奇佐",

    -- 魏007 甄姬
    ["stzc_zlp_wei007"] = "甄姬",
    ["#stzc_zlp_wei007"] = "雅瑄贮阁",

    -- 魏008 夏侯渊
    ["stzc_zlp_wei008"] = "夏侯渊",
    ["#stzc_zlp_wei008"] = "飞豹踏魂",

    -- 魏009 张郃
    ["stzc_zlp_wei009"] = "张郃",
    ["#stzc_zlp_wei009"] = "邦梁国柱",

    -- 魏010 徐晃
    ["stzc_zlp_wei010"] = "徐晃",
    ["#stzc_zlp_wei010"] = "风堪亚夫",

    -- 魏011 曹仁
    ["stzc_zlp_wei011"] = "曹仁",
    ["#stzc_zlp_wei011"] = "天将临城",
    ["stzc_zlp_jiewei"] = "解围",
    [":stzc_zlp_jiewei"] = "你可以将装备区里的牌当【无懈可击】使用。",

    -- 魏012 典韦
    ["stzc_zlp_wei012"] = "典韦",
    ["#stzc_zlp_wei012"] = "天戟佑军",

    -- 魏013 荀彧
    ["stzc_zlp_wei013"] = "荀彧",
    ["#stzc_zlp_wei013"] = "君远香留",

    -- 魏014 曹丕
    ["stzc_zlp_wei014"] = "曹丕",
    ["#stzc_zlp_wei014"] = "承命易天",

    -- 魏015 邓艾
    ["stzc_zlp_wei015"] = "邓艾",
    ["#stzc_zlp_wei015"] = "国勋一搏",

    -- 魏016 乐进
    ["stzc_zlp_wei016"] = "乐进",
    ["#stzc_zlp_wei016"] = "摧砦折锋",
    ["stzc_zlp_xiaoguo"] = "骁果",
    [":stzc_zlp_xiaoguo"] = "其他角色的结束阶段，你可以弃置一张基本牌并对其造成1点伤害，然后其可以弃置其装备区里的一张牌并回复1点体力。",
    ["@stzc_zlp_xiaoguo"] = "骁果：你可以弃置一张基本牌，对该角色造成1点伤害",
    ["@stzc_zlp_xiaoguo_discard"] = "骁果：你可以弃置装备区里的一张牌并回复1点体力",

    -- 魏017 李典
    ["stzc_zlp_wei017"] = "李典",
    ["#stzc_zlp_wei017"] = "恂恂长者",
    ["stzc_zlp_xunxun"] = "恂恂",
    [":stzc_zlp_xunxun"] = "摸牌阶段开始时，你可以观看牌堆顶的四张牌，然后将其中两张牌置于牌堆顶，其余的牌置于牌堆底。",

    -- 魏018 曹洪
    ["stzc_zlp_wei018"] = "曹洪",
    ["#stzc_zlp_wei018"] = "福将擎君",
    ["stzc_zlp_huyuan"] = "护援",
    [":stzc_zlp_huyuan"] = "结束阶段，你可以将一张牌交给一名其他角色并展示之，若此牌为装备牌，其可以使用之，且你可以弃置一名角色区域里的一张牌。",
    ["@stzc_zlp_huyuan"] = "护援：请选择一名其他角色，你将一张牌交给之",
    ["@stzc_zlp_huyuan_discard"] = "护援：请选择一名角色，弃置其区域里的一张牌",

    -- 魏020 荀攸
    ["stzc_zlp_wei020"] = "荀攸",
    ["#stzc_zlp_wei020"] = "策佚名传",

    -- 魏023 臧霸
    ["stzc_zlp_wei023"] = "臧霸",
    ["#stzc_zlp_wei023"] = "仗气横江",
    ["stzc_zlp_hengjiang"] = "横江",
    [":stzc_zlp_hengjiang"] = "当你受到1点伤害后，你可以令当前回合角色本回合手牌上限-1。然后若该角色于本回合的弃牌阶段内没有弃置牌，你于回合结束时摸X张牌（X为你本回合内发动此技能的次数）。",

    -- 魏024 于禁
    ["stzc_zlp_wei024"] = "于禁",
    ["#stzc_zlp_wei024"] = "难终良将",
    ["stzc_zlp_zhenjun"] = "镇军",
    [":stzc_zlp_zhenjun"] = "出牌阶段开始时，你可以将一张手牌交给一名其他角色，令其使用一张非黑色的【杀】：若其执行，你摸一张牌；若其不执行，你可以对其造成1点伤害。",
    ["@stzc_zlp_zhenjun"] = "镇军：请选择一名其他角色，你将一张手牌交给之",
    ["@stzc_zlp_zhenjun_slash"] = "镇军：请使用一张非黑色的【杀】",
    ["@stzc_zlp_zhenjun_target"] = "镇军：请选择【杀】的目标",

    -- 魏026 曹植
    ["stzc_zlp_wei026"] = "曹植",
    ["#stzc_zlp_wei026"] = "凌风壮笔",

    -- 魏027 张春华
    ["stzc_zlp_wei027"] = "张春华",
    ["#stzc_zlp_wei027"] = "潜德仪代",

    -- 魏028 钟会
    ["stzc_zlp_wei028"] = "钟会",
    ["#stzc_zlp_wei028"] = "谋谟自图",

    -- 魏029 曹彰
    ["stzc_zlp_wei029"] = "曹彰",
    ["#stzc_zlp_wei029"] = "黄须威虎",

    -- 魏030 王异
    ["stzc_zlp_wei030"] = "王异",
    ["#stzc_zlp_wei030"] = "巾帼决意",

    -- 魏031 曹冲
    ["stzc_zlp_wei031"] = "曹冲",
    ["#stzc_zlp_wei031"] = "禀仁天植",
    ["stzc_zlp_chengxiang"] = "称象",
    [":stzc_zlp_chengxiang"] = "摸牌阶段，你可以改为亮出牌堆顶的四张牌，然后你获得其中的任意张点数之和不大于13的牌。",
    ["@stzc_zlp_chengxiang_get"] = "称象：你可以获得一张牌（点数之和不能大于13）",
    ["stzc_zlp_renxin"] = "仁心",
    [":stzc_zlp_renxin"] = "当一名角色处于濒死状态时，你可以将一张装备牌当【桃】使用。",

    -- 魏042 杨修
    ["stzc_zlp_wei042"] = "杨修",
    ["#stzc_zlp_wei042"] = "渊才旷风",

    -- 魏049 曹昂
    ["stzc_zlp_wei049"] = "曹昂",
    ["#stzc_zlp_wei049"] = "仁者必勇",

    -- 魏053 王基
    ["stzc_zlp_wei053"] = "王基",
    ["#stzc_zlp_wei053"] = "经行合一",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
stzc_zlp_wei_keepalive = {
    stzc_zlp_fankui,
    stzc_zlp_luoyi,
    stzc_zlp_jiewei,
    stzc_zlp_xiaoguo,
    stzc_zlp_xunxun,
    stzc_zlp_huyuan,
    stzc_zlp_hengjiang,
    stzc_zlp_zhenjun,
    stzc_zlp_chengxiang, stzc_zlp_renxin,
}

return {sitianzicheng_wei}
