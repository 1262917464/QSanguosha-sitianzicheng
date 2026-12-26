-- 司天紫成·注略篇 魏将扩展（全部30将，对应文档编号 魏001-魏053 中的 30 名存在武将）
-- 依据：司天紫成mod_docs/魏将文档.docx、司天紫成mod_docs/魏将技能对照.md
-- 说明：与官方技能逐字一致（鬼才/倾国/奇策/秘计/进趋）才复用引擎技能对象，其余一律 stzc_zlp_ 前缀自写。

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

-- 视为使用一张无距离限制的【杀】
local function stzc_zlp_shensu_slash(room, player, skill_name, prompt)
    local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_NoSuit, 0)
    if not slash then return false end
    slash:setSkillName("_" .. skill_name)
    local candidates = sgs.SPlayerList()
    for _, p in sgs.qlist(room:getOtherPlayers(player)) do
        if p:isAlive() and not player:isProhibited(p, slash) then
            candidates:append(p)
        end
    end
    if candidates:isEmpty() then return false end
    local to = room:askForPlayerChosen(player, candidates, skill_name, prompt, true, true)
    if not to then return false end
    room:useCard(sgs.CardUseStruct(slash, player, to))
    return true
end

----------------------------------------------------------------------
-- 魏001 代天匡汉 曹操 4HP
-- 奸雄/护驾 与官方行文不同，自写
----------------------------------------------------------------------

stzc_zlp_wei001 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei001$", "wei", 4)

-- 奸雄：当你受到伤害后，你可以摸一张牌，或获得造成此伤害的牌。
stzc_zlp_jianxiong = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jianxiong",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            local choices = {"draw", "cancel"}
            local card = damage.card
            if card and card:getEffectiveId() > -1
                and room:getCardOwner(card:getEffectiveId()) == nil then
                table.insert(choices, 1, "obtain")
            end
            local choice = room:askForChoice(player, self:objectName(),
                table.concat(choices, "+"), data)
            if choice == "cancel" then break end
            if choice == "obtain" then
                player:obtainCard(card)
            else
                player:drawCards(1, self:objectName())
            end
        end
        return false
    end,
})

-- 护驾：主公技，当你需要使用或打出【闪】时，你可以令其他魏势力角色依次选择是否打出一张【闪】，视为由你使用或打出之。
stzc_zlp_hujia = sgs.CreateTriggerSkill({
    name = "stzc_zlp_hujia$",
    events = {sgs.CardAsked},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasLordSkill(self)
    end,
    on_trigger = function(self, event, player, data, room)
        local patterns = data:toStringList()
        if not patterns or patterns[1] ~= "jink" then return false end
        if patterns[2] and patterns[2]:find("stzc_zlp_hujia-jink", 1, true) then return false end
        local lieges = room:getLieges("wei", player)
        if lieges:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        for _, liege in sgs.qlist(lieges) do
            if liege:isAlive() then
                local jink = room:askForCard(liege, "jink",
                    "@stzc_zlp_hujia-jink:" .. player:objectName(), ToData(player),
                    sgs.Card_MethodResponse, player, false, "", true)
                if jink then
                    room:provide(jink)
                    return true
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei001:addSkill(stzc_zlp_jianxiong)
stzc_zlp_wei001:addSkill(stzc_zlp_hujia)

----------------------------------------------------------------------
-- 魏002 难测冢虎 司马懿 3HP
-- 鬼才 与官方逐字一致，复用；反馈为改版，自写
----------------------------------------------------------------------

stzc_zlp_wei002 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei002", "wei", 3)

-- 反馈：当你受到1点伤害后，你可以观看伤害来源的手牌并获得其一张牌。
stzc_zlp_fankui = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fankui",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            local from = damage.from
            if not from or from:isDead() or from:getHandcardNum() < 1 then break end
            if not room:askForSkillInvoke(player, self:objectName(), data) then break end
            -- 观看伤害来源的手牌（handcard_visible = true）并获得其中一张
            local id = room:askForCardChosen(player, from, "h", self:objectName(),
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
-- 刚烈行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei003 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei003", "wei", 4)

-- 刚烈：当你受到1点伤害后，你可以进行判定，若结果为：红色，你对伤害来源造成1点伤害；黑色，你弃置伤害来源的一张牌。
stzc_zlp_ganglie = sgs.CreateTriggerSkill({
    name = "stzc_zlp_ganglie",
    events = {sgs.Damaged},
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            if not room:askForSkillInvoke(player, self:objectName(), data) then break end
            local judge = sgs.JudgeStruct()
            judge.pattern = "."
            judge.good = true
            judge.reason = self:objectName()
            judge.who = player
            room:judge(judge)
            local from = damage.from
            if not from or from:isDead() or not judge.card then continue end
            if judge.card:isRed() then
                room:damage(sgs.DamageStruct(self:objectName(), player, from, 1))
            elseif judge.card:isBlack() then
                if player:isAlive() and player:canDiscard(from, "he") then
                    local id = room:askForCardChosen(player, from, "he", self:objectName(),
                        false, sgs.Card_MethodDiscard)
                    if id >= 0 then
                        room:throwCard(id, from, player)
                    end
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei003:addSkill(stzc_zlp_ganglie)

----------------------------------------------------------------------
-- 魏004 征云裂川 张辽 4HP
-- 突袭：官方为固定数量，文档为“任意张”，自写
----------------------------------------------------------------------

stzc_zlp_wei004 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei004", "wei", 4)

-- 突袭：摸牌阶段，你可以少摸任意张牌并选择等量名有手牌的其他角色，你获得这些角色的各一张手牌。
stzc_zlp_tuxi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_tuxi",
    events = {sgs.DrawNCards},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local draw = data:toDraw()
        if draw.reason ~= "draw_phase" then return false end
        local n = draw.num
        if n < 1 then return false end
        local candidates = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:getHandcardNum() > 0 then
                candidates:append(p)
            end
        end
        if candidates:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local max_cnt = math.min(n, candidates:length())
        local choices = {}
        for i = 1, max_cnt do
            table.insert(choices, tostring(i))
        end
        local choice = room:askForChoice(player, self:objectName(),
            table.concat(choices, "+"), data)
        local cnt = tonumber(choice) or 0
        if cnt < 1 then return false end
        draw.num = n - cnt
        data:setValue(draw)
        local chosen = room:askForPlayersChosen(player, candidates, self:objectName(),
            cnt, cnt, "@stzc_zlp_tuxi", true, true)
        for _, p in sgs.qlist(chosen) do
            if player:isAlive() and p:isAlive() and p:getHandcardNum() > 0 then
                local id = room:askForCardChosen(player, p, "h", self:objectName(),
                    false, sgs.Card_MethodGet)
                if id >= 0 then
                    room:obtainCard(player, id, self:objectName(), false)
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei004:addSkill(stzc_zlp_tuxi)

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

-- 裸衣伤害加成
stzc_zlp_luoyi_buff = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_luoyi-buff",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.DamageCaused},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive() and target:getMark("stzc_zlp_luoyi-Clear") > 0
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if damage.chain or damage.transfer or not damage.by_user then return false end
        if damage.card and (damage.card:isKindOf("Slash") or damage.card:isKindOf("Duel")) then
            damage.damage = damage.damage + 1
            data:setValue(damage)
        end
        return false
    end,
})

stzc_zlp_wei005:addSkill(stzc_zlp_luoyi)

----------------------------------------------------------------------
-- 魏006 夭亡奇佐 郭嘉 3HP
-- 天妒行文与官方不同，自写；遗计为“任意名”改版，自写
----------------------------------------------------------------------

stzc_zlp_wei006 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei006", "wei", 3)

-- 天妒：当你的判定牌生效后，你可以获得此牌。
stzc_zlp_tiandu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_tiandu",
    events = {sgs.FinishJudge},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local judge = data:toJudge()
        if not judge.card then return false end
        if room:getCardPlace(judge.card:getEffectiveId()) ~= sgs.Player_PlaceJudge then return false end
        if not room:askForSkillInvoke(player, self:objectName(), ToData(judge.card)) then return false end
        player:obtainCard(judge.card)
        return false
    end,
})

-- 遗计：当你受到1点伤害后，你可以摸两张牌，然后你可以将至多两张手牌交给任意名其他角色。
stzc_zlp_yiji = sgs.CreateTriggerSkill({
    name = "stzc_zlp_yiji",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            if not room:askForSkillInvoke(player, self:objectName(), data) then break end
            player:drawCards(2, self:objectName())
            local given = 0
            while player:isAlive() and given < 2 and player:getHandcardNum() > 0 do
                local to = room:askForPlayerChosen(player, room:getOtherPlayers(player),
                    self:objectName(), "@stzc_zlp_yiji", true, true)
                if not to then break end
                local id = room:askForCardChosen(player, player, "h", self:objectName(),
                    true, sgs.Card_MethodNone)
                if id < 0 then break end
                local c = sgs.Sanguosha:getCard(id)
                local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
                    player:objectName(), to:objectName(), self:objectName(), "")
                room:moveCardTo(c, player, to, sgs.Player_PlaceHand, reason, false)
                given = given + 1
            end
        end
        return false
    end,
})

stzc_zlp_wei006:addSkill(stzc_zlp_tiandu)
stzc_zlp_wei006:addSkill(stzc_zlp_yiji)

----------------------------------------------------------------------
-- 魏007 雅瑄贮阁 甄姬 3HP
-- 倾国 与官方逐字一致，复用；洛神行文有差异，自写
----------------------------------------------------------------------

stzc_zlp_wei007 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei007", "wei", 3, false)

-- 洛神：准备阶段，你可以进行判定，若结果为黑色，你获得之并可以重复此流程。
stzc_zlp_luoshen = sgs.CreateTriggerSkill({
    name = "stzc_zlp_luoshen",
    events = {sgs.EventPhaseStart, sgs.FinishJudge},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Start then return false end
            while player:isAlive() do
                if not room:askForSkillInvoke(player, self:objectName(), data) then break end
                local judge = sgs.JudgeStruct()
                judge.pattern = ".|black"
                judge.good = true
                judge.reason = self:objectName()
                judge.who = player
                room:judge(judge)
                if judge:isBad() then break end
            end
        else
            local judge = data:toJudge()
            if judge.reason ~= self:objectName() then return false end
            if judge.card and judge.card:isBlack()
                and room:getCardPlace(judge.card:getEffectiveId()) == sgs.Player_PlaceJudge then
                player:obtainCard(judge.card, false)
            end
        end
        return false
    end,
})

stzc_zlp_wei007:addSkill(stzc_zlp_luoshen)
stzc_zlp_wei007:addSkill("qingguo")

----------------------------------------------------------------------
-- 魏008 飞豹踏魂 夏侯渊 4HP
-- 神速：文档为界版三项选择，自写
----------------------------------------------------------------------

stzc_zlp_wei008 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei008", "wei", 4)

-- 神速：你可以做出如下选择：1. 跳过判定阶段和摸牌阶段；2. 跳过出牌阶段并弃置一张装备牌；
--       3. 跳过弃牌阶段并翻面。你每选择一项，视为你使用一张无距离限制的【杀】。
stzc_zlp_shensu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_shensu",
    events = {sgs.EventPhaseChanging},
    on_trigger = function(self, event, player, data, room)
        local change = data:toPhaseChange()
        local to = change.to
        if to == sgs.Player_Judge then
            if player:isSkipped(sgs.Player_Judge) or player:isSkipped(sgs.Player_Draw) then return false end
            if stzc_zlp_shensu_slash(room, player, self:objectName(), "@stzc_zlp_shensu1") then
                player:skip(sgs.Player_Judge, true)
                player:skip(sgs.Player_Draw, true)
            end
        elseif to == sgs.Player_Play then
            if player:isSkipped(sgs.Player_Play) then return false end
            if not stzc_zlp_shensu_slash(room, player, self:objectName(), "@stzc_zlp_shensu2") then return false end
            local card = room:askForCard(player, "EquipCard", "@stzc_zlp_shensu_equip",
                data, sgs.Card_MethodDiscard)
            if not card then return false end
            room:throwCard(card, self:objectName(), player)
            player:skip(sgs.Player_Play, true)
        elseif to == sgs.Player_Discard then
            if player:isSkipped(sgs.Player_Discard) then return false end
            if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
            if stzc_zlp_shensu_slash(room, player, self:objectName(), "@stzc_zlp_shensu3") then
                player:skip(sgs.Player_Discard, true)
                player:turnOver()
            end
        end
        return false
    end,
})

stzc_zlp_wei008:addSkill(stzc_zlp_shensu)

----------------------------------------------------------------------
-- 魏009 邦梁国柱 张郃 4HP
-- 巧变行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei009 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei009", "wei", 4)

-- 巧变：你可以弃置一张手牌，跳过除准备阶段和结束阶段外的一个阶段，然后若你以此法：
--       跳过摸牌阶段，获得一至两名角色的各一张手牌；跳过出牌阶段，你可以移动场上的一张牌。
stzc_zlp_qiaobian = sgs.CreateTriggerSkill({
    name = "stzc_zlp_qiaobian",
    events = {sgs.EventPhaseChanging},
    on_trigger = function(self, event, player, data, room)
        local change = data:toPhaseChange()
        local to = change.to
        if to ~= sgs.Player_Judge and to ~= sgs.Player_Draw
            and to ~= sgs.Player_Play and to ~= sgs.Player_Discard then
            return false
        end
        if player:isSkipped(to) then return false end
        if player:getHandcardNum() < 1 then return false end
        local phase_str = "judge"
        if to == sgs.Player_Draw then
            phase_str = "draw"
        elseif to == sgs.Player_Play then
            phase_str = "play"
        elseif to == sgs.Player_Discard then
            phase_str = "discard"
        end
        local card = room:askForCard(player, ".|.|.|hand", "#stzc_zlp_qiaobian_" .. phase_str,
            data, sgs.Card_MethodDiscard)
        if not card then return false end
        room:throwCard(card, self:objectName(), player)
        if not player:isAlive() then return false end
        player:skip(to, true)
        if to == sgs.Player_Draw then
            local candidates = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:isAlive() and p:getHandcardNum() > 0 then
                    candidates:append(p)
                end
            end
            if candidates:isEmpty() then return false end
            local maxn = math.min(2, candidates:length())
            local chosen = room:askForPlayersChosen(player, candidates, self:objectName(),
                1, maxn, "@stzc_zlp_qiaobian_draw", true, true)
            for _, p in sgs.qlist(chosen) do
                if player:isAlive() and p:isAlive() and p:getHandcardNum() > 0 then
                    local id = room:askForCardChosen(player, p, "h", self:objectName(),
                        false, sgs.Card_MethodGet)
                    if id >= 0 then
                        room:obtainCard(player, id, self:objectName(), false)
                    end
                end
            end
        elseif to == sgs.Player_Play then
            local froms = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getAlivePlayers()) do
                if (not p:getEquips():isEmpty()) or (not p:getJudgingArea():isEmpty()) then
                    froms:append(p)
                end
            end
            if froms:isEmpty() then return false end
            local from = room:askForPlayerChosen(player, froms, self:objectName(),
                "@stzc_zlp_qiaobian_move", true, true)
            if not from then return false end
            local id = room:askForCardChosen(player, from, "ej", self:objectName())
            if id < 0 then return false end
            local c = sgs.Sanguosha:getCard(id)
            local place = room:getCardPlace(id)
            local equip_index = -1
            if place == sgs.Player_PlaceEquip then
                equip_index = c:getRealCard():toEquipCard():location()
            end
            local tos = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getAlivePlayers()) do
                if p:objectName() ~= from:objectName() then
                    if equip_index >= 0 then
                        if p:hasEquipArea(equip_index) and not p:getEquip(equip_index) then
                            tos:append(p)
                        end
                    elseif not player:isProhibited(p, c) then
                        tos:append(p)
                    end
                end
            end
            if tos:isEmpty() then return false end
            local dst = room:askForPlayerChosen(player, tos, self:objectName(),
                "@stzc_zlp_qiaobian_to", true, true)
            if not dst then return false end
            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TRANSFER,
                player:objectName(), self:objectName(), "")
            room:moveCardTo(c, from, dst, place, reason, true)
        end
        return false
    end,
})

stzc_zlp_wei009:addSkill(stzc_zlp_qiaobian)

----------------------------------------------------------------------
-- 魏010 风堪亚夫 徐晃 4HP
-- 断粮/截辎：文档为 OL 改版断粮 + 新截辎，自写
----------------------------------------------------------------------

stzc_zlp_wei010 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei010", "wei", 4)

-- 断粮：你可以将一张黑色基本牌或黑色装备牌当【兵粮寸断】使用；
--       你对手牌数不小于你的角色使用【兵粮寸断】无距离限制。
stzc_zlp_duanliang = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_duanliang",
    filter_pattern = "BasicCard,EquipCard|black",
    response_or_use = true,
    view_filter = function(self, to_select)
        local me = current_view_player()
        if not me then return false end
        if not to_select:isBlack() then return false end
        if not (to_select:isKindOf("BasicCard") or to_select:isKindOf("EquipCard")) then return false end
        return not me:isJilei(to_select)
    end,
    view_as = function(self, card)
        local shortage = sgs.Sanguosha:cloneCard("supply_shortage", card:getSuit(), card:getNumber())
        if not shortage then return nil end
        shortage:addSubcard(card:getId())
        shortage:setSkillName(self:objectName())
        return shortage
    end,
})

stzc_zlp_duanliang_target = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_duanliang-target",
    pattern = "SupplyShortage",
    distance_limit_func = function(self, from, card, to)
        if from:hasSkill("stzc_zlp_duanliang") and to and to:isAlive()
            and to:getHandcardNum() >= from:getHandcardNum() then
            return 1000
        end
        return 0
    end,
})

-- 截辎：锁定技，当其他角色跳过其摸牌阶段后，你摸一张牌。
stzc_zlp_jiezi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jiezi",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.EventPhaseSkipped},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Draw then return false end
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:hasSkill(self:objectName()) then
                room:sendCompulsoryTriggerLog(p, self:objectName())
                p:drawCards(1, self:objectName())
            end
        end
        return false
    end,
})

stzc_zlp_wei010:addSkill(stzc_zlp_duanliang)
stzc_zlp_wei010:addSkill(stzc_zlp_jiezi)

----------------------------------------------------------------------
-- 魏011 天将临城 曹仁 4HP
-- 据守/解围：文档为新版据守与界解围，自写
----------------------------------------------------------------------

stzc_zlp_wei011 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei011", "wei", 4)

-- 据守：结束阶段，你可以翻面并摸四张牌，然后弃置一张手牌，若以此法弃置的是装备牌，则你改为使用之。
stzc_zlp_jushou = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jushou",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:turnOver()
        if player:isAlive() then
            player:drawCards(4, self:objectName())
        end
        if not player:isAlive() or player:isKongcheng() then return false end
        local list = {}
        for _, c in sgs.qlist(player:getHandcards()) do
            if c:isKindOf("EquipCard") then
                if c:isAvailable(player) and not player:isCardLimited(c, sgs.Card_MethodUse) then
                    table.insert(list, c:toString())
                end
            elseif player:canDiscard(player, c:getEffectiveId()) then
                table.insert(list, c:toString())
            end
        end
        if #list == 0 then
            room:showAllCards(player)
            return false
        end
        local pattern = table.concat(list, ",")
        if not pattern:endsWith("!") then pattern = pattern .. "!" end
        local card = room:askForCard(player, pattern, "@stzc_zlp_jushou_discard",
            data, sgs.Card_MethodNone)
        if not card then
            card = sgs.Sanguosha:getCard(tonumber(list[math.random(#list)]))
        end
        if card then
            if card:isKindOf("EquipCard") then
                room:useCard(sgs.CardUseStruct(card, player))
            else
                room:throwCard(card, self:objectName(), player)
            end
        end
        return false
    end,
})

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

stzc_zlp_wei011:addSkill(stzc_zlp_jushou)
stzc_zlp_wei011:addSkill(stzc_zlp_jiewei)

----------------------------------------------------------------------
-- 魏012 天戟佑军 典韦 4HP
-- 强袭：文档为对每名角色各限一次，自写
----------------------------------------------------------------------

stzc_zlp_wei012 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei012", "wei", 4)

-- 强袭：出牌阶段对每名角色各限一次，你可以失去1点体力或弃置一张武器牌，
--       然后对攻击范围内的一名其他角色造成1点伤害。
stzc_zlp_qiangxi_card = sgs.CreateSkillCard({
    name = "stzc_zlp_qiangxiCard",
    target_fixed = false,
    will_throw = true,
    filter = function(self, targets, to_select, source)
        if #targets > 0 then return false end
        if to_select:objectName() == source:objectName() then return false end
        if to_select:getMark("stzc_zlp_qiangxi-Clear") > 0 then return false end
        return source:inMyAttackRange(to_select, self:getSubcards())
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local to = targets[1]
        if not to then return end
        if self:subcardsLength() == 0 then
            room:loseHp(source, 1, true, source, "stzc_zlp_qiangxi")
        end
        if source:isAlive() and to:isAlive() then
            room:addPlayerMark(to, "stzc_zlp_qiangxi-Clear", 1)
            room:damage(sgs.DamageStruct("stzc_zlp_qiangxi", source, to, 1))
        end
    end,
})

stzc_zlp_qiangxi = sgs.CreateViewAsSkill({
    name = "stzc_zlp_qiangxi",
    n = 1,
    view_filter = function(self, selected, to_select)
        if #selected > 0 then return false end
        local me = current_view_player()
        if not me then return false end
        return to_select:isKindOf("Weapon") and not me:isJilei(to_select)
    end,
    view_as = function(self, cards)
        if #cards > 1 then return nil end
        local sc = stzc_zlp_qiangxi_card:clone()
        for _, c in ipairs(cards) do
            sc:addSubcard(c)
        end
        sc:setSkillName(self:objectName())
        return sc
    end,
    enabled_at_play = function(self, player)
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if p:isAlive() and p:getMark("stzc_zlp_qiangxi-Clear") <= 0
                and player:inMyAttackRange(p) then
                view_ctx.player = player
                return true
            end
        end
        return false
    end,
})

stzc_zlp_wei012:addSkill(stzc_zlp_qiangxi)

----------------------------------------------------------------------
-- 魏013 君远香留 荀彧 3HP
-- 驱虎/节命行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei013 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei013", "wei", 3)

-- 驱虎：出牌阶段限一次，你可以与一名体力值大于你的角色拼点：
--       若你赢，该角色对其攻击范围内你选择的另一名角色造成1点伤害；若你没赢，该角色对你造成1点伤害。
stzc_zlp_quhu_card = sgs.CreateSkillCard({
    name = "stzc_zlp_quhuCard",
    target_fixed = false,
    will_throw = true,
    filter = function(self, targets, to_select, source)
        return #targets == 0 and to_select:objectName() ~= source:objectName()
            and to_select:getHp() > source:getHp()
            and source:canPindian(to_select)
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local tiger = targets[1]
        if not tiger then return end
        if source:pindian(tiger, "stzc_zlp_quhu") then
            local wolves = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getOtherPlayers(tiger)) do
                if tiger:isAlive() and p:isAlive() and tiger:inMyAttackRange(p) then
                    wolves:append(p)
                end
            end
            if wolves:isEmpty() then return end
            local wolf = room:askForPlayerChosen(source, wolves, "stzc_zlp_quhu",
                "@stzc_zlp_quhu_choose", true, true)
            if wolf and tiger:isAlive() and wolf:isAlive() then
                room:damage(sgs.DamageStruct("stzc_zlp_quhu", tiger, wolf))
            end
        elseif source:isAlive() then
            room:damage(sgs.DamageStruct("stzc_zlp_quhu", tiger, source))
        end
    end,
})

stzc_zlp_quhu = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_quhu",
    view_as = function(self)
        return stzc_zlp_quhu_card:clone()
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_quhuCard") >= 1 then return false end
        return player:canPindian()
    end,
})

-- 节命：当你受到1点伤害后，你可以令一名角色将手牌摸至X张（X为其体力上限且至多为5）。
stzc_zlp_jieming = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jieming",
    events = {sgs.Damaged},
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            if not room:askForSkillInvoke(player, self:objectName(), data) then break end
            local to = room:askForPlayerChosen(player, room:getAlivePlayers(),
                self:objectName(), "@stzc_zlp_jieming", true, true)
            if not to then break end
            local x = math.min(5, to:getMaxHp()) - to:getHandcardNum()
            if x > 0 then
                to:drawCards(x, self:objectName())
            end
        end
        return false
    end,
})

stzc_zlp_wei013:addSkill(stzc_zlp_quhu)
stzc_zlp_wei013:addSkill(stzc_zlp_jieming)

----------------------------------------------------------------------
-- 魏014 承命易天 曹丕 3HP
-- 行殇/放逐/颂威 与官方行文不同，自写
----------------------------------------------------------------------

stzc_zlp_wei014 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei014$", "wei", 3)

-- 行殇：当其他角色死亡时，你可以获得其所有牌。
stzc_zlp_xingshang = sgs.CreateTriggerSkill({
    name = "stzc_zlp_xingshang",
    events = {sgs.Death},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local death = data:toDeath()
        local victim = death.who
        if not victim or victim:objectName() == player:objectName() or victim:isNude() then return false end
        local ids = {}
        for _, c in sgs.qlist(victim:getHandcards()) do
            table.insert(ids, c:getEffectiveId())
        end
        for _, c in sgs.qlist(victim:getEquips()) do
            table.insert(ids, c:getEffectiveId())
        end
        if #ids == 0 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:obtainCard(player, sgs.DummyCard(ids), false)
        return false
    end,
})

-- 放逐：当你受到伤害后，你可以令一名其他角色翻面，然后该角色摸X张牌（X为你已损失的体力值）。
stzc_zlp_fangzhu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_fangzhu",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local others = room:getOtherPlayers(player)
        if others:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local to = room:askForPlayerChosen(player, others, self:objectName(),
            "@stzc_zlp_fangzhu", false, true)
        if not to then return false end
        local x = player:getLostHp()
        to:turnOver()
        if to:isAlive() and x > 0 then
            to:drawCards(x, self:objectName())
        end
        return false
    end,
})

-- 颂威：主公技，当其他魏势力角色的黑色判定牌生效后，其可以令你摸一张牌。
stzc_zlp_songwei = sgs.CreateTriggerSkill({
    name = "stzc_zlp_songwei$",
    events = {sgs.FinishJudge},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive() and target:getKingdom() == "wei"
    end,
    on_trigger = function(self, event, player, data, room)
        local judge = data:toJudge()
        if not judge.card or not judge.card:isBlack() then return false end
        local caopis = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:hasLordSkill(self) then
                caopis:append(p)
            end
        end
        while player:isAlive() and not caopis:isEmpty() do
            local caopi = room:askForPlayerChosen(player, caopis, self:objectName(),
                "@stzc_zlp_songwei", true, true)
            if not caopi then break end
            caopis:removeOne(caopi)
            caopi:drawCards(1, self:objectName())
        end
        return false
    end,
})

stzc_zlp_wei014:addSkill(stzc_zlp_xingshang)
stzc_zlp_wei014:addSkill(stzc_zlp_fangzhu)
stzc_zlp_wei014:addSkill(stzc_zlp_songwei)

----------------------------------------------------------------------
-- 魏015 国勋一搏 邓艾 4HP
-- 屯田行文与官方不同，自写；凿险自写后获得官方急袭
----------------------------------------------------------------------

stzc_zlp_wei015 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei015", "wei", 4)

-- 屯田：当你于回合外失去牌后，你可以进行判定，若判定结果不为红桃，将判定牌置于你的武将牌上，称为“田”；
--       你计算与其他角色的距离-X（X为“田”的数量）。
stzc_zlp_tuntian = sgs.CreateTriggerSkill({
    name = "stzc_zlp_tuntian",
    events = {sgs.CardsMoveOneTime, sgs.FinishJudge},
    frequency = sgs.Skill_Frequent,
    can_trigger = function(self, target)
        return target and target:isAlive() and not target:hasFlag("CurrentPlayer")
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.from and move.from:objectName() == player:objectName()
                and (move.from_places:contains(sgs.Player_PlaceHand)
                    or move.from_places:contains(sgs.Player_PlaceEquip))
                and not (move.to and move.to:objectName() == player:objectName()
                    and (move.to_place == sgs.Player_PlaceHand or move.to_place == sgs.Player_PlaceEquip))
                and room:askForSkillInvoke(player, self:objectName(), data) then
                local judge = sgs.JudgeStruct()
                judge.pattern = ".|heart"
                judge.good = false
                judge.reason = self:objectName()
                judge.who = player
                room:judge(judge)
            end
        else
            local judge = data:toJudge()
            if judge.reason == self:objectName() and judge:isGood() and judge.card
                and room:getCardPlace(judge.card:getEffectiveId()) == sgs.Player_PlaceJudge then
                player:addToPile("field", judge.card:getEffectiveId())
            end
        end
        return false
    end,
})

stzc_zlp_tuntian_dist = sgs.CreateDistanceSkill({
    name = "#stzc_zlp_tuntian-dist",
    correct_func = function(self, from, to)
        if from and from:hasSkill("stzc_zlp_tuntian") then
            return -from:getPile("field"):length()
        end
        return 0
    end,
})

-- 凿险：觉醒技，准备阶段，若“田”的数量不小于3，你减1点体力上限，获得“急袭”。
stzc_zlp_zaoxian = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zaoxian",
    frequency = sgs.Skill_Wake,
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if player:getMark(self:objectName()) > 0 then return false end
        if player:getPile("field"):length() < 3 then return false end
        room:doSuperLightbox(player, self:objectName())
        room:setPlayerMark(player, self:objectName(), 1)
        if room:changeMaxHpForAwakenSkill(player, -1, self:objectName()) then
            room:acquireSkill(player, "jixi")
        end
        return false
    end,
})

stzc_zlp_wei015:addSkill(stzc_zlp_tuntian)
stzc_zlp_wei015:addSkill(stzc_zlp_zaoxian)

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
-- 恂恂/忘隙行文与官方不同，自写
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

-- 忘隙：当你对其他角色造成1点伤害后，或受到其他角色造成的1点伤害后，你可以与该角色各摸一张牌。
stzc_zlp_wangxi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_wangxi",
    events = {sgs.Damage, sgs.Damaged},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        local target
        if event == sgs.Damage then
            if damage.to and not damage.to:hasFlag("Global_DebutFlag") then
                target = damage.to
            end
        else
            target = damage.from
        end
        if not player:hasSkill(self:objectName()) then return false end
        if not target or target:isDead() or target:objectName() == player:objectName() then return false end
        for i = 1, damage.damage do
            if not target:isAlive() or not player:isAlive() then break end
            if not room:askForSkillInvoke(player, self:objectName(), ToData(target)) then break end
            local players = sgs.SPlayerList()
            players:append(player)
            players:append(target)
            room:sortByActionOrder(players)
            room:drawCards(players, 1, self:objectName())
        end
        return false
    end,
})

stzc_zlp_wei017:addSkill(stzc_zlp_xunxun)
stzc_zlp_wei017:addSkill(stzc_zlp_wangxi)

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
-- 奇策 与官方逐字一致（ny_zuqice），复用；智愚行文有差异，自写
----------------------------------------------------------------------

stzc_zlp_wei020 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei020", "wei", 3)

-- 智愚：当你受到伤害后，你可以摸一张牌，然后展示所有手牌，若颜色均相同，伤害来源弃置一张手牌。
stzc_zlp_zhiyu = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zhiyu",
    events = {sgs.Damaged},
    on_trigger = function(self, event, player, data, room)
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:drawCards(1, self:objectName())
        if player:isKongcheng() then return false end
        room:showAllCards(player)
        local color = player:getHandcards():first():getColor()
        for _, c in sgs.qlist(player:getHandcards()) do
            if c:getColor() ~= color then return false end
        end
        local damage = data:toDamage()
        local from = damage.from
        if from and from:isAlive() and from:canDiscard(from, "h") then
            room:askForDiscard(from, self:objectName(), 1, 1, false, true)
        end
        return false
    end,
})

stzc_zlp_wei020:addSkill("qice")
stzc_zlp_wei020:addSkill(stzc_zlp_zhiyu)

----------------------------------------------------------------------
-- 魏023 仗气横江 臧霸 4HP
-- 横江：文档为十周年版，自写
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
                        if tag and tag:toBool() then
                            zangba:drawCards(1, self:objectName())
                        else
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
-- 落英/酒诗行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei026 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei026", "wei", 3)

-- 落英：当其他角色的梅花牌因弃置或判定而置入弃牌堆后，你可以选择其中的任意张获得之。
stzc_zlp_luoying = sgs.CreateTriggerSkill({
    name = "stzc_zlp_luoying",
    events = {sgs.CardsMoveOneTime},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local move = data:toMoveOneTime()
        if move.to_place ~= sgs.Player_DiscardPile then return false end
        if move.from and move.from:objectName() == player:objectName() then return false end
        local reason_ok = (move.reason.m_reason & sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD
            or move.reason.m_reason == sgs.CardMoveReason_S_REASON_JUDGEDONE
        if not reason_ok then return false end
        local club_ids = sgs.IntList()
        for i = 0, move.card_ids:length() - 1 do
            local id = move.card_ids:at(i)
            local place = move.from_places:at(i)
            if room:getCardPlace(id) == sgs.Player_DiscardPile
                and (place == sgs.Player_PlaceHand or place == sgs.Player_PlaceEquip
                    or place == sgs.Player_PlaceJudge) then
                local c = sgs.Sanguosha:getCard(id)
                if c and c:getSuit() == sgs.Card_Club then
                    club_ids:append(id)
                end
            end
        end
        if club_ids:length() < 1 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local dummy = sgs.DummyCard()
        room:fillAG(club_ids, player, sgs.IntList(), player, self:objectName())
        while club_ids:length() > 0 do
            local id = room:askForAG(player, club_ids, dummy:subcardsLength() > 0,
                self:objectName(), "@stzc_zlp_luoying_get")
            if id < 0 then break end
            room:takeAG(player, id, false, sgs.SPlayerList(player))
            club_ids:removeOne(id)
            dummy:addSubcard(id)
        end
        room:clearAG(player)
        if dummy:subcardsLength() > 0 then
            move.reason.m_skillName = self:objectName()
            room:moveCardTo(dummy, player, sgs.Player_PlaceHand, move.reason, true)
        end
        return false
    end,
})

-- 酒诗：若你的武将牌正面向上，你可以翻面，视为使用一张【酒】；
--       若你的武将牌背面向上，当你受到伤害后，你可以翻面。
stzc_zlp_jiushi = sgs.CreateZeroCardViewAsSkill({
    name = "stzc_zlp_jiushi",
    view_as = function(self)
        local ana = sgs.Sanguosha:cloneCard("analeptic", sgs.Card_NoSuit, 0)
        if not ana then return nil end
        ana:setSkillName(self:objectName())
        return ana
    end,
    enabled_at_play = function(self, player)
        if not player:faceUp() or player:usedTimes("Analeptic") > 0 then return false end
        local ana = sgs.Sanguosha:cloneCard("analeptic", sgs.Card_NoSuit, 0)
        return ana and not player:isCardLimited(ana, sgs.Card_MethodUse)
            and not player:isProhibited(player, ana)
    end,
    enabled_at_response = function(self, player, pattern)
        return player:faceUp() and self:cardPattern(player, pattern, "analeptic")
    end,
})

stzc_zlp_jiushi_flip = sgs.CreateTriggerSkill({
    name = "#stzc_zlp_jiushi-flip",
    events = {sgs.CardUsed, sgs.Damaged},
    global = true,
    can_trigger = function(self, target)
        return target ~= nil
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardUsed then
            local use = data:toCardUse()
            if use.card and table.contains(use.card:getSkillNames(), "stzc_zlp_jiushi") then
                player:turnOver()
            end
        elseif player:faceDown() and player:hasSkill("stzc_zlp_jiushi") then
            if room:askForSkillInvoke(player, "stzc_zlp_jiushi", data) then
                player:turnOver()
            end
        end
        return false
    end,
})

stzc_zlp_wei026:addSkill(stzc_zlp_luoying)
stzc_zlp_wei026:addSkill(stzc_zlp_jiushi)

----------------------------------------------------------------------
-- 魏027 潜德仪代 张春华 3HP
-- 伤逝/绝情行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei027 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei027", "wei", 3, false)

-- 伤逝：当你的手牌数小于X时，你可以将手牌摸至X张（X为你已损失的体力值且至多为2）。
stzc_zlp_shangshi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_shangshi",
    events = {sgs.HpChanged, sgs.MaxHpChanged, sgs.CardsMoveOneTime},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() == sgs.Player_Discard then return false end
        local x = math.min(2, player:getLostHp())
        if x < 1 then return false end
        if player:getHandcardNum() >= x then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:drawCards(x - player:getHandcardNum(), self:objectName())
        return false
    end,
})

-- 绝情：锁定技，你即将造成的伤害视为失去体力。
stzc_zlp_jueqing = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jueqing",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.Predamage},
    can_trigger = function(self, target)
        return target and target:isAlive() and target:hasSkill(self:objectName())
    end,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if damage.from and damage.from:objectName() == player:objectName() then
            room:sendCompulsoryTriggerLog(player, self:objectName())
            room:loseHp(damage.to, damage.damage, true, player, self:objectName())
            return true
        end
        return false
    end,
})

stzc_zlp_wei027:addSkill(stzc_zlp_shangshi)
stzc_zlp_wei027:addSkill(stzc_zlp_jueqing)

----------------------------------------------------------------------
-- 魏028 谋谟自图 钟会 4HP
-- 权计/排异行文与官方不同，自写；自立自写后获得排异
----------------------------------------------------------------------

stzc_zlp_wei028 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei028", "wei", 4)

-- 权计：当你受到1点伤害后，你可以摸一张牌，然后将一张手牌置于你的武将牌上，称为“权”；
--       你的手牌上限+X（X为“权”的数量）。
stzc_zlp_quanji = sgs.CreateTriggerSkill({
    name = "stzc_zlp_quanji",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        for i = 1, damage.damage do
            if not player:isAlive() then break end
            if not room:askForSkillInvoke(player, self:objectName(), data) then break end
            player:drawCards(1, self:objectName())
            if not player:isKongcheng() then
                local id
                if player:getHandcardNum() == 1 then
                    room:getThread():delay()
                    id = player:handCards():first()
                else
                    local card = room:askForExchange(player, self:objectName(), 1, 1,
                        false, "@stzc_zlp_quanji_push")
                    if not card then break end
                    id = card:getEffectiveId()
                end
                player:addToPile("power", id)
            end
        end
        return false
    end,
})

stzc_zlp_quanji_max = sgs.CreateMaxCardsSkill({
    name = "#stzc_zlp_quanji-max",
    extra_func = function(self, target)
        if target and target:hasSkill("stzc_zlp_quanji") then
            return target:getPile("power"):length()
        end
        return 0
    end,
})

-- 自立：觉醒技，准备阶段，若“权”的数量不小于3，你选择一项：回复1点体力；或摸两张牌。
--       然后你减1点体力上限，获得“排异”。
stzc_zlp_zili = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zili",
    frequency = sgs.Skill_Wake,
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if player:getMark(self:objectName()) > 0 then return false end
        if player:getPile("power"):length() < 3 then return false end
        room:doSuperLightbox(player, self:objectName())
        room:setPlayerMark(player, self:objectName(), 1)
        if room:changeMaxHpForAwakenSkill(player, -1, self:objectName()) then
            local choice = "draw"
            if player:isWounded() then
                choice = room:askForChoice(player, self:objectName(), "recover+draw", data)
            end
            if choice == "recover" then
                room:recover(player, sgs.RecoverStruct(player, nil, 1, self:objectName()))
            else
                player:drawCards(2, self:objectName())
            end
            room:acquireSkill(player, "stzc_zlp_paiyi")
        end
        return false
    end,
})

-- 排异：出牌阶段限一次，你可以移去一张“权”并令一名角色摸两张牌，
--       然后若该角色的手牌数大于你，你对其造成1点伤害。
stzc_zlp_paiyi_card = sgs.CreateSkillCard({
    name = "stzc_zlp_paiyiCard",
    will_throw = false,
    handling_method = sgs.Card_MethodNone,
    target_fixed = false,
    filter = function(self, targets, to_select, source)
        return #targets == 0
    end,
    feasible = function(self, targets)
        return #targets == 1
    end,
    on_use = function(self, room, source, targets)
        local target = targets[1]
        if not target then return end
        if self:subcardsLength() < 1 then return end
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_REMOVE_FROM_PILE,
            source:objectName(), target:objectName(), "stzc_zlp_paiyi", "")
        room:throwCard(self:getSubcards(), reason, nil)
        room:drawCards(target, 2, "stzc_zlp_paiyi")
        if target:isAlive() and source:isAlive()
            and target:getHandcardNum() > source:getHandcardNum() then
            room:damage(sgs.DamageStruct("stzc_zlp_paiyi", source, target, 1))
        end
    end,
})

stzc_zlp_paiyi = sgs.CreateOneCardViewAsSkill({
    name = "stzc_zlp_paiyi",
    expand_pile = "power",
    view_filter = function(self, to_select)
        if not sgs.Self then return false end
        return table.contains(sgs.Self:getPile("power"), to_select:getEffectiveId())
    end,
    view_as = function(self, card)
        local sc = stzc_zlp_paiyi_card:clone()
        sc:addSubcard(card:getId())
        sc:setSkillName(self:objectName())
        return sc
    end,
    enabled_at_play = function(self, player)
        return not player:getPile("power"):isEmpty()
            and player:usedTimes("#stzc_zlp_paiyiCard") < 1
    end,
})

stzc_zlp_wei028:addSkill(stzc_zlp_quanji)
stzc_zlp_wei028:addSkill(stzc_zlp_zili)

----------------------------------------------------------------------
-- 魏029 黄须威虎 曹彰 4HP
-- 将驰：文档为摸牌阶段结束时选择，自写
----------------------------------------------------------------------

stzc_zlp_wei029 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei029", "wei", 4)

-- 将驰：摸牌阶段结束时，你可以选择一项：摸一张牌，然后你于本回合不能使用或打出【杀】；
--       或弃置一张牌，然后你于本回合使用【杀】无距离限制且可以多使用一张【杀】。
stzc_zlp_jiangchi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jiangchi",
    events = {sgs.EventPhaseEnd},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Draw then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local choices = "stzc_zlp_jiangchi_draw"
        if player:canDiscard(player, "he") then
            choices = choices .. "+stzc_zlp_jiangchi_discard"
        end
        local choice = room:askForChoice(player, self:objectName(), choices, data)
        if choice == "stzc_zlp_jiangchi_draw" then
            player:drawCards(1, self:objectName())
            room:setPlayerCardLimitation(player, "use,response", "Slash", true)
        elseif choice == "stzc_zlp_jiangchi_discard" then
            local card = room:askForCard(player, "..", "@stzc_zlp_jiangchi_discard",
                data, sgs.Card_MethodDiscard)
            if not card then
                local cards = player:getCards("he")
                if cards:isEmpty() then return false end
                card = cards:at(math.random(cards:length()) - 1)
                room:throwCard(card, self:objectName(), player)
            end
            room:addPlayerMark(player, "stzc_zlp_jiangchi-Clear", 1)
        end
        return false
    end,
})

stzc_zlp_jiangchi_mod = sgs.CreateTargetModSkill({
    name = "#stzc_zlp_jiangchi-mod",
    pattern = "Slash",
    residue_func = function(self, from, card, to)
        if from:getMark("stzc_zlp_jiangchi-Clear") > 0 then
            return 1
        end
        return 0
    end,
    distance_limit_func = function(self, from, card, to)
        if from:getMark("stzc_zlp_jiangchi-Clear") > 0 then
            return 1000
        end
        return 0
    end,
})

stzc_zlp_wei029:addSkill(stzc_zlp_jiangchi)

----------------------------------------------------------------------
-- 魏030 巾帼决意 王异 3HP
-- 贞烈行文与官方不同，自写；秘计与 secondmiji 逐字一致，复用
----------------------------------------------------------------------

stzc_zlp_wei030 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei030", "wei", 3, false)

-- 贞烈：当你成为其他角色使用【杀】或普通锦囊牌的目标后，你可以失去1点体力令此牌对你无效，然后你弃置其一张牌。
stzc_zlp_zhenlie = sgs.CreateTriggerSkill({
    name = "stzc_zlp_zhenlie",
    events = {sgs.TargetConfirmed},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card then return false end
        if not (use.card:isKindOf("Slash") or use.card:isNDTrick()) then return false end
        if not use.from or use.from:objectName() == player:objectName() then return false end
        if not use.to:contains(player) then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:loseHp(player, 1, true, player, self:objectName())
        if not player:isAlive() then return false end
        if not table.contains(use.nullified_list, player:objectName()) then
            local nullified_list = use.nullified_list
            table.insert(nullified_list, player:objectName())
            use.nullified_list = nullified_list
            data:setValue(use)
        end
        if use.from and use.from:isAlive() and player:canDiscard(use.from, "he") then
            local id = room:askForCardChosen(player, use.from, "he", self:objectName(),
                false, sgs.Card_MethodDiscard)
            if id >= 0 then
                room:throwCard(id, use.from, player)
            end
        end
        return false
    end,
})

stzc_zlp_wei030:addSkill(stzc_zlp_zhenlie)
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
-- 啖酪/鸡肋行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei042 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei042", "wei", 3)

-- 啖酪：当你成为【杀】或锦囊牌的目标后，若你不是此牌的唯一目标，你可以摸一张牌，令此牌对你无效。
stzc_zlp_danlao = sgs.CreateTriggerSkill({
    name = "stzc_zlp_danlao",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card then return false end
        if not (use.card:isKindOf("Slash") or use.card:isKindOf("TrickCard")) then return false end
        if use.to:length() <= 1 then return false end
        if not use.to:contains(player) then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        player:drawCards(1, self:objectName())
        if player:isAlive() then
            if not table.contains(use.nullified_list, player:objectName()) then
                local nullified_list = use.nullified_list
                table.insert(nullified_list, player:objectName())
                use.nullified_list = nullified_list
                data:setValue(use)
            end
        end
        return false
    end,
})

-- 鸡肋：当你受到伤害后，你可以选择一种牌的类别，令伤害来源不能使用、打出或弃置此类别的手牌直到其下回合开始。
stzc_zlp_jilei = sgs.CreateTriggerSkill({
    name = "stzc_zlp_jilei",
    events = {sgs.Damaged, sgs.EventPhaseChanging},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.Damaged then
            if not player:hasSkill(self:objectName()) then return false end
            local damage = data:toDamage()
            local from = damage.from
            if not from or from:isDead() or from:objectName() == player:objectName() then return false end
            if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
            local choice = room:askForChoice(player, self:objectName(),
                "BasicCard+EquipCard+TrickCard", data)
            local type_str = string.lower(string.sub(choice, 1, string.len(choice) - 4))
            local mark = "@stzc_zlp_jilei_" .. type_str
            if from:getMark(mark) > 0 then return false end
            local pattern = choice .. "|.|.|hand"
            room:setPlayerCardLimitation(from, "use,response,discard", pattern, false)
            room:addPlayerMark(from, mark, 1)
            from:setTag("stzc_zlp_jilei_" .. type_str, sgs.QVariant(pattern))
        else
            local change = data:toPhaseChange()
            if change.to ~= sgs.Player_Start then return false end
            for _, t in ipairs({"basic", "equip", "trick"}) do
                local tag = player:getTag("stzc_zlp_jilei_" .. t)
                if tag and tag:toString() ~= "" then
                    room:removePlayerCardLimitation(player, "use,response,discard", tag:toString())
                    room:setPlayerMark(player, "@stzc_zlp_jilei_" .. t, 0)
                    player:setTag("stzc_zlp_jilei_" .. t, sgs.QVariant(""))
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei042:addSkill(stzc_zlp_danlao)
stzc_zlp_wei042:addSkill(stzc_zlp_jilei)

----------------------------------------------------------------------
-- 魏049 仁者必勇 曹昂 4HP
-- 慷忾行文与官方不同，自写
----------------------------------------------------------------------

stzc_zlp_wei049 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei049", "wei", 4)

-- 慷忾：当一名角色成为【杀】的目标后，若你与其距离1以内，你可以摸一张牌，
--       然后交给其一张牌并展示之，若此牌为装备牌，其可以使用之。
stzc_zlp_kangkai = sgs.CreateTriggerSkill({
    name = "stzc_zlp_kangkai",
    events = {sgs.TargetConfirmed},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then return false end
        for _, to in sgs.qlist(use.to) do
            if not player:isAlive() then break end
            if not to or to:isDead() or player:distanceTo(to) > 1 then continue end
            if not room:askForSkillInvoke(player, self:objectName(), ToData(to)) then continue end
            player:drawCards(1, self:objectName())
            if not player:isAlive() or player:isNude() or to:objectName() == player:objectName() then continue end
            local card
            if player:getCardCount(true) > 1 then
                card = room:askForCard(player, "..!", "@stzc_zlp_kangkai_give:" .. to:objectName(),
                    data, sgs.Card_MethodNone)
                if not card then
                    local cards = player:getCards("he")
                    card = cards:at(math.random(cards:length()) - 1)
                end
            else
                card = player:getCards("he"):first()
            end
            if not card then continue end
            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
                player:objectName(), self:objectName(), "")
            room:obtainCard(to, card, reason, true)
            if card:isKindOf("EquipCard") and to:isAlive()
                and room:getCardOwner(card:getEffectiveId()) == to and not to:isLocked(card) then
                if room:askForSkillInvoke(to, "stzc_zlp_kangkai_use", sgs.QVariant("use")) then
                    room:useCard(sgs.CardUseStruct(card, to, to))
                end
            end
        end
        return false
    end,
})

stzc_zlp_wei049:addSkill(stzc_zlp_kangkai)

----------------------------------------------------------------------
-- 魏053 经行合一 王基 3HP
-- 奇制行文与官方不同，自写；进趋与官方逐字一致，复用
----------------------------------------------------------------------

stzc_zlp_wei053 = sgs.General(sitianzicheng_wei, "stzc_zlp_wei053", "wei", 3)

-- 奇制：当你于回合内使用基本牌或锦囊牌指定角色为目标后，你可以弃置不为此牌目标的一名角色的一张牌，然后其摸一张牌。
stzc_zlp_qizhi = sgs.CreateTriggerSkill({
    name = "stzc_zlp_qizhi",
    events = {sgs.TargetSpecified},
    on_trigger = function(self, event, player, data, room)
        if not player:hasFlag("CurrentPlayer") then return false end
        local use = data:toCardUse()
        if not use.card then return false end
        if not (use.card:isKindOf("BasicCard") or use.card:isKindOf("TrickCard")) then return false end
        local candidates = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if not use.to:contains(p) and player:canDiscard(p, "he") then
                candidates:append(p)
            end
        end
        if candidates:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local target = room:askForPlayerChosen(player, candidates, self:objectName(),
            "@stzc_zlp_qizhi", true, true)
        if not target then return false end
        room:addPlayerMark(player, "&qizhi-Clear", 1)
        local id = room:askForCardChosen(player, target, "he", self:objectName(),
            false, sgs.Card_MethodDiscard)
        if id < 0 then return false end
        room:throwCard(id, target, player)
        if target:isAlive() then
            target:drawCards(1, self:objectName())
        end
        return false
    end,
})

stzc_zlp_wei053:addSkill(stzc_zlp_qizhi)
stzc_zlp_wei053:addSkill("jinqu")

----------------------------------------------------------------------
-- 注册全局技能与关联技能
----------------------------------------------------------------------

sitianzicheng_wei:addSkills(stzc_zlp_luoyi_buff)
sitianzicheng_wei:addSkills(stzc_zlp_duanliang_target)
sitianzicheng_wei:addSkills(stzc_zlp_tuntian_dist)
sitianzicheng_wei:addSkills(stzc_zlp_jiushi_flip)
sitianzicheng_wei:addSkills(stzc_zlp_quanji_max)
sitianzicheng_wei:addSkills(stzc_zlp_paiyi)
sitianzicheng_wei:addSkills(stzc_zlp_jiangchi_mod)

sitianzicheng_wei:insertRelatedSkills("stzc_zlp_luoyi", "#stzc_zlp_luoyi-buff")
sitianzicheng_wei:insertRelatedSkills("stzc_zlp_duanliang", "#stzc_zlp_duanliang-target")
sitianzicheng_wei:insertRelatedSkills("stzc_zlp_tuntian", "#stzc_zlp_tuntian-dist")
sitianzicheng_wei:insertRelatedSkills("stzc_zlp_jiushi", "#stzc_zlp_jiushi-flip")
sitianzicheng_wei:insertRelatedSkills("stzc_zlp_quanji", "#stzc_zlp_quanji-max")
sitianzicheng_wei:insertRelatedSkills("stzc_zlp_zili", "stzc_zlp_paiyi")
sitianzicheng_wei:insertRelatedSkills("stzc_zlp_jiangchi", "#stzc_zlp_jiangchi-mod")

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng_wei"] = "司天紫成·注略篇 魏将包",

    -- 魏001 曹操
    ["stzc_zlp_wei001"] = "曹操",
    ["#stzc_zlp_wei001"] = "代天匡汉",
    ["stzc_zlp_jianxiong"] = "奸雄",
    [":stzc_zlp_jianxiong"] = "当你受到伤害后，你可以摸一张牌，或获得造成此伤害的牌。",
    ["stzc_zlp_jianxiong:obtain"] = "获得造成此伤害的牌",
    ["stzc_zlp_jianxiong:draw"] = "摸一张牌",
    ["stzc_zlp_hujia"] = "护驾",
    [":stzc_zlp_hujia"] = "主公技，当你需要使用或打出【闪】时，你可以令其他魏势力角色依次选择是否打出一张【闪】，视为由你使用或打出之。",
    ["@stzc_zlp_hujia-jink"] = "护驾：请打出一张【闪】代为使用或打出",

    -- 魏002 司马懿
    ["stzc_zlp_wei002"] = "司马懿",
    ["#stzc_zlp_wei002"] = "难测冢虎",
    ["stzc_zlp_fankui"] = "反馈",
    [":stzc_zlp_fankui"] = "当你受到1点伤害后，你可以观看伤害来源的手牌并获得其一张牌。",

    -- 魏003 夏侯惇
    ["stzc_zlp_wei003"] = "夏侯惇",
    ["#stzc_zlp_wei003"] = "苍心蕴烈",
    ["stzc_zlp_ganglie"] = "刚烈",
    [":stzc_zlp_ganglie"] = "当你受到1点伤害后，你可以进行判定，若结果为：红色，你对伤害来源造成1点伤害；黑色，你弃置伤害来源的一张牌。",

    -- 魏004 张辽
    ["stzc_zlp_wei004"] = "张辽",
    ["#stzc_zlp_wei004"] = "征云裂川",
    ["stzc_zlp_tuxi"] = "突袭",
    [":stzc_zlp_tuxi"] = "摸牌阶段，你可以少摸任意张牌并选择等量名有手牌的其他角色，你获得这些角色的各一张手牌。",
    ["@stzc_zlp_tuxi"] = "突袭：请选择等量名有手牌的其他角色，你获得其各一张手牌",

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
    ["stzc_zlp_tiandu"] = "天妒",
    [":stzc_zlp_tiandu"] = "当你的判定牌生效后，你可以获得此牌。",
    ["stzc_zlp_yiji"] = "遗计",
    [":stzc_zlp_yiji"] = "当你受到1点伤害后，你可以摸两张牌，然后你可以将至多两张手牌交给任意名其他角色。",
    ["@stzc_zlp_yiji"] = "遗计：请选择一名其他角色，将一张手牌交给之",

    -- 魏007 甄姬
    ["stzc_zlp_wei007"] = "甄姬",
    ["#stzc_zlp_wei007"] = "雅瑄贮阁",
    ["stzc_zlp_luoshen"] = "洛神",
    [":stzc_zlp_luoshen"] = "准备阶段，你可以进行判定，若结果为黑色，你获得之并可以重复此流程。",

    -- 魏008 夏侯渊
    ["stzc_zlp_wei008"] = "夏侯渊",
    ["#stzc_zlp_wei008"] = "飞豹踏魂",
    ["stzc_zlp_shensu"] = "神速",
    [":stzc_zlp_shensu"] = "你可以做出如下选择：1. 跳过判定阶段和摸牌阶段；2. 跳过出牌阶段并弃置一张装备牌；3. 跳过弃牌阶段并翻面。你每选择一项，视为你使用一张无距离限制的【杀】。",
    ["@stzc_zlp_shensu1"] = "神速：你可以跳过判定阶段和摸牌阶段，视为对一名角色使用无距离限制的【杀】",
    ["@stzc_zlp_shensu2"] = "神速：你可以视为对一名角色使用无距离限制的【杀】并弃置一张装备牌跳过出牌阶段",
    ["@stzc_zlp_shensu_equip"] = "神速：请弃置一张装备牌以跳过出牌阶段",
    ["@stzc_zlp_shensu3"] = "神速：请选择【杀】的目标（选择后你将翻面并跳过弃牌阶段）",

    -- 魏009 张郃
    ["stzc_zlp_wei009"] = "张郃",
    ["#stzc_zlp_wei009"] = "邦梁国柱",
    ["stzc_zlp_qiaobian"] = "巧变",
    [":stzc_zlp_qiaobian"] = "你可以弃置一张手牌，跳过除准备阶段和结束阶段外的一个阶段，然后若你以此法：跳过摸牌阶段，获得一至两名角色的各一张手牌；跳过出牌阶段，你可以移动场上的一张牌。",
    ["#stzc_zlp_qiaobian_judge"] = "巧变：你可以弃置一张手牌跳过判定阶段",
    ["#stzc_zlp_qiaobian_draw"] = "巧变：你可以弃置一张手牌跳过摸牌阶段",
    ["#stzc_zlp_qiaobian_play"] = "巧变：你可以弃置一张手牌跳过出牌阶段",
    ["#stzc_zlp_qiaobian_discard"] = "巧变：你可以弃置一张手牌跳过弃牌阶段",
    ["@stzc_zlp_qiaobian_draw"] = "巧变：请选择一至两名角色，你获得其各一张手牌",
    ["@stzc_zlp_qiaobian_move"] = "巧变：请选择一名角色，移动其装备区或判定区的一张牌",
    ["@stzc_zlp_qiaobian_to"] = "巧变：请选择移动的目标角色",

    -- 魏010 徐晃
    ["stzc_zlp_wei010"] = "徐晃",
    ["#stzc_zlp_wei010"] = "风堪亚夫",
    ["stzc_zlp_duanliang"] = "断粮",
    [":stzc_zlp_duanliang"] = "你可以将一张黑色基本牌或黑色装备牌当【兵粮寸断】使用；你对手牌数不小于你的角色使用【兵粮寸断】无距离限制。",
    ["stzc_zlp_jiezi"] = "截辎",
    [":stzc_zlp_jiezi"] = "锁定技，当其他角色跳过其摸牌阶段后，你摸一张牌。",

    -- 魏011 曹仁
    ["stzc_zlp_wei011"] = "曹仁",
    ["#stzc_zlp_wei011"] = "天将临城",
    ["stzc_zlp_jushou"] = "据守",
    [":stzc_zlp_jushou"] = "结束阶段，你可以翻面并摸四张牌，然后弃置一张手牌，若以此法弃置的是装备牌，则你改为使用之。",
    ["@stzc_zlp_jushou_discard"] = "据守：请弃置一张手牌（若为装备牌则改为使用之）",
    ["stzc_zlp_jiewei"] = "解围",
    [":stzc_zlp_jiewei"] = "你可以将装备区里的牌当【无懈可击】使用。",

    -- 魏012 典韦
    ["stzc_zlp_wei012"] = "典韦",
    ["#stzc_zlp_wei012"] = "天戟佑军",
    ["stzc_zlp_qiangxi"] = "强袭",
    [":stzc_zlp_qiangxi"] = "出牌阶段对每名角色各限一次，你可以失去1点体力或弃置一张武器牌，然后对攻击范围内的一名其他角色造成1点伤害。",
    ["stzc_zlp_qiangxiCard"] = "强袭",

    -- 魏013 荀彧
    ["stzc_zlp_wei013"] = "荀彧",
    ["#stzc_zlp_wei013"] = "君远香留",
    ["stzc_zlp_quhu"] = "驱虎",
    [":stzc_zlp_quhu"] = "出牌阶段限一次，你可以与一名体力值大于你的角色拼点：若你赢，该角色对其攻击范围内你选择的另一名角色造成1点伤害；若你没赢，该角色对你造成1点伤害。",
    ["stzc_zlp_quhuCard"] = "驱虎",
    ["@stzc_zlp_quhu_choose"] = "驱虎：请选择拼点赢后受伤害的角色",
    ["stzc_zlp_jieming"] = "节命",
    [":stzc_zlp_jieming"] = "当你受到1点伤害后，你可以令一名角色将手牌摸至X张（X为其体力上限且至多为5）。",
    ["@stzc_zlp_jieming"] = "节命：请选择一名角色，其将手牌摸至X张（X为其体力上限且至多为5）",

    -- 魏014 曹丕
    ["stzc_zlp_wei014"] = "曹丕",
    ["#stzc_zlp_wei014"] = "承命易天",
    ["stzc_zlp_xingshang"] = "行殇",
    [":stzc_zlp_xingshang"] = "当其他角色死亡时，你可以获得其所有牌。",
    ["stzc_zlp_fangzhu"] = "放逐",
    [":stzc_zlp_fangzhu"] = "当你受到伤害后，你可以令一名其他角色翻面，然后该角色摸X张牌（X为你已损失的体力值）。",
    ["@stzc_zlp_fangzhu"] = "放逐：请选择一名其他角色翻面并摸牌",
    ["stzc_zlp_songwei"] = "颂威",
    [":stzc_zlp_songwei"] = "主公技，当其他魏势力角色的黑色判定牌生效后，其可以令你摸一张牌。",
    ["@stzc_zlp_songwei"] = "颂威：请选择一名主公，令其摸一张牌",

    -- 魏015 邓艾
    ["stzc_zlp_wei015"] = "邓艾",
    ["#stzc_zlp_wei015"] = "国勋一搏",
    ["stzc_zlp_tuntian"] = "屯田",
    [":stzc_zlp_tuntian"] = "当你于回合外失去牌后，你可以进行判定，若判定结果不为红桃，将判定牌置于你的武将牌上，称为“田”；你计算与其他角色的距离-X（X为“田”的数量）。",
    ["stzc_zlp_zaoxian"] = "凿险",
    [":stzc_zlp_zaoxian"] = "觉醒技，准备阶段，若“田”的数量不小于3，你减1点体力上限，获得“急袭”。",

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
    ["stzc_zlp_wangxi"] = "忘隙",
    [":stzc_zlp_wangxi"] = "当你对其他角色造成1点伤害后，或受到其他角色造成的1点伤害后，你可以与该角色各摸一张牌。",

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
    ["stzc_zlp_zhiyu"] = "智愚",
    [":stzc_zlp_zhiyu"] = "当你受到伤害后，你可以摸一张牌，然后展示所有手牌，若颜色均相同，伤害来源弃置一张手牌。",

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
    ["stzc_zlp_luoying"] = "落英",
    [":stzc_zlp_luoying"] = "当其他角色的梅花牌因弃置或判定而置入弃牌堆后，你可以选择其中的任意张获得之。",
    ["@stzc_zlp_luoying_get"] = "落英：你可以获得一张梅花牌",
    ["stzc_zlp_jiushi"] = "酒诗",
    [":stzc_zlp_jiushi"] = "若你的武将牌正面向上，你可以翻面，视为使用一张【酒】；若你的武将牌背面向上，当你受到伤害后，你可以翻面。",

    -- 魏027 张春华
    ["stzc_zlp_wei027"] = "张春华",
    ["#stzc_zlp_wei027"] = "潜德仪代",
    ["stzc_zlp_shangshi"] = "伤逝",
    [":stzc_zlp_shangshi"] = "当你的手牌数小于X时，你可以将手牌摸至X张（X为你已损失的体力值且至多为2）。",
    ["stzc_zlp_jueqing"] = "绝情",
    [":stzc_zlp_jueqing"] = "锁定技，你即将造成的伤害视为失去体力。",

    -- 魏028 钟会
    ["stzc_zlp_wei028"] = "钟会",
    ["#stzc_zlp_wei028"] = "谋谟自图",
    ["stzc_zlp_quanji"] = "权计",
    [":stzc_zlp_quanji"] = "当你受到1点伤害后，你可以摸一张牌，然后将一张手牌置于你的武将牌上，称为“权”；你的手牌上限+X（X为“权”的数量）。",
    ["@stzc_zlp_quanji_push"] = "权计：请选一张手牌置于武将牌上，称为“权”",
    ["stzc_zlp_zili"] = "自立",
    [":stzc_zlp_zili"] = "觉醒技，准备阶段，若“权”的数量不小于3，你选择一项：回复1点体力；或摸两张牌。然后你减1点体力上限，获得“排异”。",
    ["stzc_zlp_paiyi"] = "排异",
    [":stzc_zlp_paiyi"] = "出牌阶段限一次，你可以移去一张“权”并令一名角色摸两张牌，然后若该角色的手牌数大于你，你对其造成1点伤害。",
    ["stzc_zlp_paiyiCard"] = "排异",

    -- 魏029 曹彰
    ["stzc_zlp_wei029"] = "曹彰",
    ["#stzc_zlp_wei029"] = "黄须威虎",
    ["stzc_zlp_jiangchi"] = "将驰",
    [":stzc_zlp_jiangchi"] = "摸牌阶段结束时，你可以选择一项：摸一张牌，然后你于本回合不能使用或打出【杀】；或弃置一张牌，然后你于本回合使用【杀】无距离限制且可以多使用一张【杀】。",
    ["stzc_zlp_jiangchi_draw"] = "摸一张牌，然后本回合不能使用或打出【杀】",
    ["stzc_zlp_jiangchi_discard"] = "弃置一张牌，然后本回合使用【杀】无距离限制且可以多使用一张",
    ["@stzc_zlp_jiangchi_discard"] = "将驰：请弃置一张牌",

    -- 魏030 王异
    ["stzc_zlp_wei030"] = "王异",
    ["#stzc_zlp_wei030"] = "巾帼决意",
    ["stzc_zlp_zhenlie"] = "贞烈",
    [":stzc_zlp_zhenlie"] = "当你成为其他角色使用【杀】或普通锦囊牌的目标后，你可以失去1点体力令此牌对你无效，然后你弃置其一张牌。",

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
    ["stzc_zlp_danlao"] = "啖酪",
    [":stzc_zlp_danlao"] = "当你成为【杀】或锦囊牌的目标后，若你不是此牌的唯一目标，你可以摸一张牌，令此牌对你无效。",
    ["stzc_zlp_jilei"] = "鸡肋",
    [":stzc_zlp_jilei"] = "当你受到伤害后，你可以选择一种牌的类别，令伤害来源不能使用、打出或弃置此类别的手牌直到其下回合开始。",
    ["@stzc_zlp_jilei_basic"] = "鸡肋·基本牌",
    ["@stzc_zlp_jilei_equip"] = "鸡肋·装备牌",
    ["@stzc_zlp_jilei_trick"] = "鸡肋·锦囊牌",

    -- 魏049 曹昂
    ["stzc_zlp_wei049"] = "曹昂",
    ["#stzc_zlp_wei049"] = "仁者必勇",
    ["stzc_zlp_kangkai"] = "慷忾",
    [":stzc_zlp_kangkai"] = "当一名角色成为【杀】的目标后，若你与其距离1以内，你可以摸一张牌，然后交给其一张牌并展示之，若此牌为装备牌，其可以使用之。",
    ["@stzc_zlp_kangkai_give"] = "慷忾：请交给该角色一张牌并展示之",

    -- 魏053 王基
    ["stzc_zlp_wei053"] = "王基",
    ["#stzc_zlp_wei053"] = "经行合一",
    ["stzc_zlp_qizhi"] = "奇制",
    [":stzc_zlp_qizhi"] = "当你于回合内使用基本牌或锦囊牌指定角色为目标后，你可以弃置不为此牌目标的一名角色的一张牌，然后其摸一张牌。",
    ["@stzc_zlp_qizhi"] = "奇制：请选择一名不为此牌目标的角色，弃置其一张牌，然后其摸一张牌",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
stzc_zlp_wei_keepalive = {
    stzc_zlp_jianxiong, stzc_zlp_hujia,
    stzc_zlp_fankui,
    stzc_zlp_ganglie,
    stzc_zlp_tuxi,
    stzc_zlp_luoyi, stzc_zlp_luoyi_buff,
    stzc_zlp_tiandu, stzc_zlp_yiji,
    stzc_zlp_luoshen,
    stzc_zlp_shensu,
    stzc_zlp_qiaobian,
    stzc_zlp_duanliang, stzc_zlp_duanliang_target, stzc_zlp_jiezi,
    stzc_zlp_jushou, stzc_zlp_jiewei,
    stzc_zlp_qiangxi_card, stzc_zlp_qiangxi,
    stzc_zlp_quhu_card, stzc_zlp_quhu, stzc_zlp_jieming,
    stzc_zlp_xingshang, stzc_zlp_fangzhu, stzc_zlp_songwei,
    stzc_zlp_tuntian, stzc_zlp_tuntian_dist, stzc_zlp_zaoxian,
    stzc_zlp_xiaoguo,
    stzc_zlp_xunxun, stzc_zlp_wangxi,
    stzc_zlp_huyuan,
    stzc_zlp_zhiyu,
    stzc_zlp_hengjiang,
    stzc_zlp_zhenjun,
    stzc_zlp_luoying, stzc_zlp_jiushi, stzc_zlp_jiushi_flip,
    stzc_zlp_shangshi, stzc_zlp_jueqing,
    stzc_zlp_quanji, stzc_zlp_quanji_max, stzc_zlp_zili,
    stzc_zlp_paiyi_card, stzc_zlp_paiyi,
    stzc_zlp_jiangchi, stzc_zlp_jiangchi_mod,
    stzc_zlp_zhenlie,
    stzc_zlp_chengxiang, stzc_zlp_renxin,
    stzc_zlp_danlao, stzc_zlp_jilei,
    stzc_zlp_kangkai,
    stzc_zlp_qizhi,
}

return {sitianzicheng_wei}
