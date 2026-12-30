-- 司天紫成·注略篇 群将扩展（全部30将，对应文档编号 群001-群045 中的 30 名存在武将）
-- 依据：司天紫成mod_docs/群将文档.docx、司天紫成mod_docs/群将技能对照.md
-- 说明：功能对应的官方技能一律复用（addSkill "官方ID"），
--       没有官方版本或官方行为不符的（除疠/乱击/雷击/蛊惑/双刃/狂斧/势斩/耀武/庸肆/谋诛/延祸/
--       逆乱/自守/密图/绝策/灭计/焚城/咒缚/影兵）以 stzc_zlp_ 前缀自写。
--       潜流复用 shixinrumo 的 yiqianliu（自己被杀时距离为0可触发）。

local sitianzicheng_qun = sgs.Package("sitianzicheng_qun", sgs.Package_GeneralPack)

----------------------------------------------------------------------
-- 本地工具
----------------------------------------------------------------------

-- 视作技能筛选时拿不到玩家参数；客户端侧 sgs.Self 即当前操作玩家，
-- 无 GUI 的环境下为 nil，直接判否避免崩溃。
local function current_view_player()
    local p = sgs.Self
    return p
end

-- 声明卡牌的临时克隆（蛊惑 targetFilter 用）
local function declared_card(name)
    if name == "normal_slash" then name = "slash" end
    local c = sgs.Sanguosha:cloneCard(name)
    if c then c:deleteLater() end
    return c
end

----------------------------------------------------------------------
-- 群001 治世医骨 华佗 3HP
-- 急救 复用官方 jijiu；除疠为改版，自写
----------------------------------------------------------------------

stzc_zlp_qun001 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun001", "qun", 3)

-- 除疠：出牌阶段限一次，你可以弃置你与一名其他角色的各一张牌，
--       以此法失去了黑桃牌的角色各摸一张牌。
stzc_zlp_chuli = sgs.CreateTriggerSkill{
    name = "stzc_zlp_chuli",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Play then return false end
        if player:getMark("stzc_zlp_chuli-Clear") > 0 then return false end
        if player:getCardCount(true, true) < 1 then return false end
        local others = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:getCardCount(true, true) > 0 then others:append(p) end
        end
        if others:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local target = room:askForPlayerChosen(player, others, self:objectName(),
            "@stzc_zlp_chuli", true, true)
        if not target then return false end
        room:addPlayerMark(player, "stzc_zlp_chuli-Clear", 1)
        local spade_self, spade_target = false, false
        local myid = room:askForCardChosen(player, player, "he", self:objectName(),
            false, sgs.Card_MethodDiscard)
        if myid >= 0 then
            if sgs.Sanguosha:getCard(myid):getSuit() == sgs.Card_Spade then spade_self = true end
            room:throwCard(myid, player, player)
        end
        if target:isAlive() and target:getCardCount(true, true) > 0 then
            local tid = room:askForCardChosen(player, target, "he", self:objectName(),
                false, sgs.Card_MethodDiscard)
            if tid >= 0 then
                if sgs.Sanguosha:getCard(tid):getSuit() == sgs.Card_Spade then spade_target = true end
                room:throwCard(tid, target, player)
            end
        end
        if spade_self and player:isAlive() then
            player:drawCards(1, self:objectName())
        end
        if spade_target and target:isAlive() then
            target:drawCards(1, self:objectName())
        end
        return false
    end,
}

stzc_zlp_qun001:addSkill(stzc_zlp_chuli)
stzc_zlp_qun001:addSkill("jijiu")

----------------------------------------------------------------------
-- 群002 强梁横阵 吕布 4HP
-- 马术/无双 复用官方 mashu/wushuang
----------------------------------------------------------------------

stzc_zlp_qun002 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun002", "qun", 4)

stzc_zlp_qun002:addSkill("mashu")
stzc_zlp_qun002:addSkill("wushuang")

----------------------------------------------------------------------
-- 群003 一舞倾世 貂蝉 3HP
-- 离间/闭月 复用官方 lijian/biyue
----------------------------------------------------------------------

stzc_zlp_qun003 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun003", "qun", 3, false)

stzc_zlp_qun003:addSkill("lijian")
stzc_zlp_qun003:addSkill("biyue")

----------------------------------------------------------------------
-- 群004 名重天下 袁绍 4HP（主公）
-- 血裔 复用官方 xueyi$（+#xueyi 手牌上限部分）；乱击为改版，自写
----------------------------------------------------------------------

stzc_zlp_qun004 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun004$", "qun", 4)

-- 乱击：出牌阶段，你可以将两张手牌当【万箭齐发】使用
--       （不能使用本回合发动此技能时已用过的花色）；
--       其他角色响应你使用的【万箭齐发】打出【闪】时，你可以令其摸一张牌。
stzc_zlp_luanjivs = sgs.CreateViewAsSkill{
    name = "stzc_zlp_luanji",
    n = 2,
    view_filter = function(self, selected, to_select)
        if #selected >= 2 then return false end
        if to_select:isEquipped() then return false end
        local me = current_view_player()
        if me and me:getMark("stzc_zlp_luanji_" .. to_select:getSuitString() .. "-Clear") > 0 then
            return false
        end
        return true
    end,
    view_as = function(self, cards)
        if #cards ~= 2 then return nil end
        local aa = sgs.Sanguosha:cloneCard("archery_attack")
        if not aa then return nil end
        aa:setSkillName(self:objectName())
        for _, c in ipairs(cards) do
            aa:addSubcard(c)
        end
        return aa
    end,
    enabled_at_play = function(self, player)
        if player:getHandcardNum() < 2 then return false end
        local n = 0
        for _, c in sgs.qlist(player:getHandcards()) do
            if player:getMark("stzc_zlp_luanji_" .. c:getSuitString() .. "-Clear") < 1 then
                n = n + 1
                if n >= 2 then return true end
            end
        end
        return false
    end,
}

stzc_zlp_luanji = sgs.CreateTriggerSkill{
    name = "stzc_zlp_luanji",
    view_as_skill = stzc_zlp_luanjivs,
    events = {sgs.PreCardUsed, sgs.CardResponded},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.PreCardUsed then
            local use = data:toCardUse()
            if table.contains(use.card:getSkillNames(), self:objectName()) then
                for _, id in sgs.qlist(use.card:getSubcards()) do
                    local c = sgs.Sanguosha:getCard(id)
                    room:addPlayerMark(player, "stzc_zlp_luanji_" .. c:getSuitString() .. "-Clear", 1)
                end
            end
        else
            local resp = data:toCardResponse()
            if resp.m_card and resp.m_card:isKindOf("Jink")
                and resp.m_who and resp.m_who:hasSkill(self:objectName())
                and player ~= resp.m_who
                and resp.m_toCard and resp.m_toCard:isKindOf("ArcheryAttack")
                and table.contains(resp.m_toCard:getSkillNames(), self:objectName()) then
                if room:askForSkillInvoke(resp.m_who, self:objectName(), data) then
                    player:drawCards(1, self:objectName())
                end
            end
        end
        return false
    end,
}

stzc_zlp_qun004:addSkill(stzc_zlp_luanji)
stzc_zlp_qun004:addSkill("xueyi$")
stzc_zlp_qun004:addSkill("#xueyi")

----------------------------------------------------------------------
-- 群005 虎狼兄弟 颜良&文丑 4HP
-- 双雄 复用官方 shuangxiong
----------------------------------------------------------------------

stzc_zlp_qun005 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun005", "qun", 4)

stzc_zlp_qun005:addSkill("shuangxiong")

----------------------------------------------------------------------
-- 群006 淫威登欲 董卓 8HP（主公）
-- 酒池/肉林/崩坏/暴虐 复用官方 jiushi/roulin/benghuai/baonue$
----------------------------------------------------------------------

stzc_zlp_qun006 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun006$", "qun", 8)

stzc_zlp_qun006:addSkill("jiuchi")
stzc_zlp_qun006:addSkill("roulin")
stzc_zlp_qun006:addSkill("benghuai")
stzc_zlp_qun006:addSkill("baonue$")

----------------------------------------------------------------------
-- 群007 幕隐千筹 贾诩 3HP
-- 完杀/乱武/帷幕 复用官方 wansha/luanwu/weimu
----------------------------------------------------------------------

stzc_zlp_qun007 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun007", "qun", 3)

stzc_zlp_qun007:addSkill("wansha")
stzc_zlp_qun007:addSkill("luanwu")
stzc_zlp_qun007:addSkill("weimu")

----------------------------------------------------------------------
-- 群008 绝生悟死 庞德 4HP
-- 马术/决死 复用官方 mashu/juesi
----------------------------------------------------------------------

stzc_zlp_qun008 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun008", "qun", 4)

stzc_zlp_qun008:addSkill("mashu")
stzc_zlp_qun008:addSkill("juesi")

----------------------------------------------------------------------
-- 群009 谜生幻隐 左慈 3HP
-- 化身/新生 复用官方 huashen/xinsheng
-- （引擎化身卡池 = 已启用将包内武将 - BanPackages - 场上已有 - 已有化身，
--   即"已启用的将包中未使用的将"，与需求一致；关联技能 #huashen-select/
--   #huashen-clear 由 getSkillList 自动展开）
----------------------------------------------------------------------

stzc_zlp_qun009 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun009", "qun", 3)

stzc_zlp_qun009:addSkill("huashen")
stzc_zlp_qun009:addSkill("xinsheng")

----------------------------------------------------------------------
-- 群010 驱天覆世 张角 3HP（主公）
-- 鬼道/黄天 复用官方 guidao/huangtian$；雷击为改版，自写
----------------------------------------------------------------------

stzc_zlp_qun010 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun010$", "qun", 3)

-- 雷击：当你使用或打出一张【闪】时，你可以令一名其他角色进行判定：
--       若结果不为红桃，你对其造成1点雷电伤害，且若结果为黑桃，此伤害+1。
stzc_zlp_leiji = sgs.CreateTriggerSkill{
    name = "stzc_zlp_leiji",
    events = {sgs.CardUsed, sgs.CardResponded},
    on_trigger = function(self, event, player, data, room)
        local card
        if event == sgs.CardUsed then
            card = data:toCardUse().card
        else
            card = data:toCardResponse().m_card
        end
        if not (card and card:isKindOf("Jink")) then return false end
        local others = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() then others:append(p) end
        end
        if others:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local target = room:askForPlayerChosen(player, others, self:objectName(),
            "@stzc_zlp_leiji", true, true)
        if not target then return false end
        local judge = sgs.JudgeStruct()
        judge.who = target
        judge.reason = self:objectName()
        judge.pattern = "."
        judge.good = true
        judge.play_animation = true
        room:judge(judge)
        local suit = judge.card:getSuit()
        if suit ~= sgs.Card_Heart then
            local n = 1
            if suit == sgs.Card_Spade then n = 2 end
            if target:isAlive() and player:isAlive() then
                room:damage(sgs.DamageStruct(self:objectName(), player, target, n, sgs.DamageStruct_Thunder))
            end
        end
        return false
    end,
}

stzc_zlp_qun010:addSkill(stzc_zlp_leiji)
stzc_zlp_qun010:addSkill("guidao")
stzc_zlp_qun010:addSkill("huangtian$")

----------------------------------------------------------------------
-- 群011 惑心之蛊 于吉 3HP
-- 蛊惑：为 guhuo（WindPackage）将"令该角色获得缠怨"改成
--       "令该角色失去1点体力"的版本；声明卡牌仅限当局已勾选卡牌包
--       （引擎 GuhuoDialog 本身按 ServerInfo.BanPackages 过滤，天然满足）。
--       亮牌动画框 showGuhuoBox 未暴露给 Lua，改用 showCard 展示。
----------------------------------------------------------------------

stzc_zlp_qun011 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun011", "qun", 3)

stzc_zlp_guhuoCard = sgs.CreateSkillCard{
    name = "stzc_zlp_guhuoCard",
    will_throw = false,
    mute = true,
    filter = function(self, targets, to_select, source)
        if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then
            return false
        end
        local card = declared_card(self:getUserString())
        if not card then return false end
        if card:targetFixed() then return false end
        local plist = sgs.PlayerList()
        for i = 1, #targets do plist:append(targets[i]) end
        return card:targetFilter(plist, to_select, source)
    end,
    feasible = function(self, targets, source)
        if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then
            return true
        end
        local card = declared_card(self:getUserString())
        if not card then return false end
        if card:targetFixed() then return true end
        local plist = sgs.PlayerList()
        for i = 1, #targets do plist:append(targets[i]) end
        return card:targetsFeasible(plist, source)
    end,
    on_validate = function(self, use)
        return stzc_zlp_guhuo_resolve(self, use.from, use)
    end,
    on_validate_in_response = function(self, from)
        return stzc_zlp_guhuo_resolve(self, from, nil)
    end,
}

-- 质疑与结算（对应 C++ GuhuoCard::guhuo + validate）
stzc_zlp_guhuo_resolve = function(self, from, use)
    local room = from:getRoom()
    local declared = self:getUserString()
    local subcards = self:getSubcards()
    if subcards:isEmpty() then return nil end
    local realid = subcards:first()
    local realcard = sgs.Sanguosha:getCard(realid)
    if not realcard then return nil end

    room:broadcastSkillInvoke("stzc_zlp_guhuo")

    -- 质疑：按座次依次询问其他体力值大于0的角色，有人质疑即止
    local questioned = nil
    for _, p in sgs.qlist(room:getOtherPlayers(from)) do
        if p:isAlive() and p:getHp() > 0 then
            local choice = room:askForChoice(p, "stzc_zlp_guhuo", "noquestion+question",
                sgs.QVariant(from:objectName() .. ":" .. declared))
            if choice == "question" then
                questioned = p
                break
            end
        end
    end
    room:addPlayerMark(from, "stzc_zlp_guhuoUsed-Clear", 1)

    -- 真假判定（与官方 guhuo 一致）
    local success = false
    if declared == "slash" then
        success = realcard:isKindOf("Slash")
    elseif declared == "normal_slash" then
        success = realcard:objectName() == "slash"
    else
        success = realcard:match(declared)
    end

    if questioned then
        -- 当有角色质疑时，则亮出此牌
        room:showCard(from, realid)
        if success then
            -- 为真：该角色（质疑者）失去1点体力
            if questioned:isAlive() then
                room:loseHp(questioned, 1, true, from, "stzc_zlp_guhuo")
            end
        else
            -- 为假：此牌作废，置入弃牌堆
            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT,
                from:objectName(), "", "stzc_zlp_guhuo")
            room:moveCardTo(realcard, from, nil, sgs.Player_DiscardPile, reason, true)
            return nil
        end
    end

    -- 按所述继续结算：真牌移至处理区
    local move = sgs.CardsMoveStruct()
    move.card_ids:append(realid)
    move.from = from
    move.to = nil
    move.to_place = sgs.Player_PlaceTable
    move.reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_USE, from:objectName(), "", "stzc_zlp_guhuo")
    room:moveCardsAtomic(move, true)

    -- 构造实际使用的牌
    local usename = declared
    if usename == "slash" and realcard:isKindOf("Slash") and realcard:objectName() ~= "slash" then
        usename = realcard:objectName()
    elseif usename == "normal_slash" then
        usename = "slash"
    end
    local use_card
    if usename == realcard:objectName() then
        use_card = realcard
    else
        use_card = sgs.Sanguosha:cloneCard(usename)
        if not use_card then return nil end
        use_card:addSubcard(realid)
        use_card:setSkillName("stzc_zlp_guhuo")
        use_card:deleteLater()
    end

    -- 取消不合法的目标
    if use then
        for _, to in sgs.qlist(use.to) do
            if room:isProhibited(from, to, use_card) then
                use.to:removeOne(to)
            end
        end
    end
    return use_card
end

stzc_zlp_guhuovs = sgs.CreateViewAsSkill{
    name = "stzc_zlp_guhuo",
    n = 1,
    guhuo_type = "lr",
    view_filter = function(self, selected, to_select)
        if #selected >= 1 then return false end
        return not to_select:isEquipped()
    end,
    view_as = function(self, cards)
        if #cards ~= 1 then return nil end
        local declared = nil
        local me = current_view_player()
        if me then
            local tag = me:getTag("stzc_zlp_guhuo")
            if tag then declared = tag:toCard() end
        end
        if not declared then return nil end
        local c = stzc_zlp_guhuoCard:clone()
        if not c then return nil end
        c:addSubcard(cards[1])
        c:setUserString(declared:objectName())
        return c
    end,
    enabled_at_play = function(self, player)
        return not player:isKongcheng() and player:getMark("stzc_zlp_guhuoUsed-Clear") < 1
    end,
    enabled_at_response = function(self, player, pattern)
        return not player:isKongcheng() and player:getMark("stzc_zlp_guhuoUsed-Clear") < 1
    end,
}

stzc_zlp_guhuo = sgs.CreateTriggerSkill{
    name = "stzc_zlp_guhuo",
    view_as_skill = stzc_zlp_guhuovs,
    events = {},
    on_trigger = function(self, event, player, data, room)
        return false
    end,
}

stzc_zlp_qun011:addSkill(stzc_zlp_guhuo)

----------------------------------------------------------------------
-- 群012 悲音存草 蔡文姬 3HP
-- 悲歌/断肠 复用官方 beige/duanchang
----------------------------------------------------------------------

stzc_zlp_qun012 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun012", "qun", 3, false)

stzc_zlp_qun012:addSkill("beige")
stzc_zlp_qun012:addSkill("duanchang")

----------------------------------------------------------------------
-- 群015 当世真君 纪灵 4HP
-- 双刃：为双刃拼点赢视为使用的杀不一定对拼点对象用、
--       可以对任意合法目标用的版本，自写
----------------------------------------------------------------------

stzc_zlp_qun015 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun015", "qun", 4)

-- 双刃：出牌阶段限一次，若你本阶段未使用过【杀】，你可以与一名其他角色拼点：
--       若你赢，你视为使用一张【杀】（无视距离与次数）；
--       若你没赢，本回合你不能使用【杀】。
stzc_zlp_shuangrenCard = sgs.CreateSkillCard{
    name = "stzc_zlp_shuangrenCard",
    skill_name = "stzc_zlp_shuangren",
    target_fixed = true,
    will_throw = false,
    on_use = function(self, room, player, targets)
        local others = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and player:canPindian(p) then others:append(p) end
        end
        if others:isEmpty() then return end
        local target = room:askForPlayerChosen(player, others, self:getSkillName(),
            "@stzc_zlp_shuangren", false, true)
        if not target then return end
        local win = player:pindian(target, self:getSkillName())
        if win then
            local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_NoSuit, 0)
            if not slash then return end
            slash:setSkillName("_stzc_zlp_shuangren")
            local cands = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:isAlive() and player:canSlash(p, slash, false) then cands:append(p) end
            end
            if not cands:isEmpty() then
                local to = room:askForPlayerChosen(player, cands, self:getSkillName(),
                    "@stzc_zlp_shuangren_slash", false, true)
                if to then
                    room:useCard(sgs.CardUseStruct(slash, player, to))
                end
            end
            slash:deleteLater()
        else
            -- 本回合不能使用【杀】（回合结束时引擎自动清除该 flag）
            room:setPlayerFlag(player, "stzc_zlp_shuangren_noslash")
        end
    end,
}

stzc_zlp_shuangren = sgs.CreateZeroCardViewAsSkill{
    name = "stzc_zlp_shuangren",
    view_as = function(self)
        return stzc_zlp_shuangrenCard:clone()
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_shuangrenCard") >= 1 then return false end
        if player:getSlashCount() > 0 then return false end
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if player:canPindian(p) then return true end
        end
        return false
    end,
}

-- 没赢时"本回合不能使用【杀】"的限制
stzc_zlp_shuangren_limit = sgs.CreateCardLimitSkill{
    name = "#stzc_zlp_shuangren-limit",
    limit_list = function(self, player)
        return "use"
    end,
    limit_pattern = function(self, player)
        if player:hasFlag("stzc_zlp_shuangren_noslash") then
            return "Slash"
        end
        return ""
    end,
}

stzc_zlp_qun015:addSkill(stzc_zlp_shuangren)
stzc_zlp_qun015:addSkill(stzc_zlp_shuangren_limit)

----------------------------------------------------------------------
-- 群017 联军上将 潘凤 4HP
-- 狂斧：与官方 kuangfu/tenyearkuangfu 均不同，自写
----------------------------------------------------------------------

stzc_zlp_qun017 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun017", "qun", 4)

-- 狂斧：当你使用【杀】指定一名目标角色后，你可以获得其装备区里的一张牌，
--       然后若此【杀】未对其造成伤害，你弃置两张手牌。
stzc_zlp_kuangfu = sgs.CreateTriggerSkill{
    name = "stzc_zlp_kuangfu",
    events = {sgs.TargetConfirmed, sgs.Damage, sgs.CardFinished},
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.TargetConfirmed then
            local use = data:toCardUse()
            if not (use.card and use.card:isKindOf("Slash")) then return false end
            local from = use.from
            if not from or not from:isAlive() or not from:hasSkill(self:objectName()) then return false end
            local key = "stzc_zlp_kuangfu_" .. use.card:getEffectiveId()
            for _, p in sgs.qlist(use.to) do
                local tag = room:getTag(key)
                local done = tag and tag:toString() or ""
                if not done:find("+" .. p:objectName() .. "+", 1, true) then
                    local equips = p:getEquips()
                    if not equips:isEmpty() then
                        if room:askForSkillInvoke(from, self:objectName(), data) then
                            room:setTag(key, sgs.QVariant(done .. "+" .. p:objectName() .. "+"))
                            local id = room:askForCardChosen(from, p, "e", self:objectName(),
                                true, sgs.Card_MethodGet)
                            if id >= 0 then
                                room:obtainCard(from, id, self:objectName(), true)
                            end
                        end
                    end
                end
            end
        elseif event == sgs.Damage then
            local damage = data:toDamage()
            if not (damage.card and damage.card:isKindOf("Slash")) then return false end
            local key = "stzc_zlp_kuangfu_" .. damage.card:getEffectiveId()
            local tag = room:getTag(key)
            if tag and tag:toString() ~= "" then
                local dkey = key .. "_dmg"
                local dtag = room:getTag(dkey)
                local done = dtag and dtag:toString() or ""
                if not done:find("+" .. damage.to:objectName() .. "+", 1, true) then
                    room:setTag(dkey, sgs.QVariant(done .. "+" .. damage.to:objectName() .. "+"))
                end
            end
        else
            local use = data:toCardUse()
            if not (use.card and use.card:isKindOf("Slash")) then return false end
            local key = "stzc_zlp_kuangfu_" .. use.card:getEffectiveId()
            local tag = room:getTag(key)
            if tag and tag:toString() ~= "" then
                local from = use.from
                local dtag = room:getTag(key .. "_dmg")
                local damaged = dtag and dtag:toString() or ""
                for _, name in ipairs(string.split(tag:toString(), "+")) do
                    if name ~= "" and not damaged:find("+" .. name .. "+", 1, true) then
                        if from and from:isAlive() and from:getHandcardNum() > 0 then
                            room:askForDiscard(from, self:objectName(), 2, 2, false, false,
                                "@stzc_zlp_kuangfu")
                        end
                    end
                end
                room:setTag(key, sgs.QVariant(""))
                room:setTag(key .. "_dmg", sgs.QVariant(""))
            end
        end
        return false
    end,
}

stzc_zlp_qun017:addSkill(stzc_zlp_kuangfu)

----------------------------------------------------------------------
-- 群019 暴主横刃 华雄 4HP
-- 势斩：为 keolshizhan 的减次数版本（限两次→限一次），自写；
-- 耀武：为 tenyearyaowu/keolyaowu 的任意伤害版本，自写
----------------------------------------------------------------------

stzc_zlp_qun019 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun019", "qun", 4)

-- 势斩：出牌阶段限一次，你可以令一名其他角色视为对你使用一张【决斗】。
stzc_zlp_shizhanCard = sgs.CreateSkillCard{
    name = "stzc_zlp_shizhanCard",
    will_throw = false,
    filter = function(self, targets, to_select, player)
        local duel = sgs.Sanguosha:cloneCard("duel")
        if not duel then return false end
        duel:setSkillName("_stzc_zlp_shizhan")
        duel:deleteLater()
        return #targets < 1 and to_select ~= player
            and duel:targetFilter(sgs.PlayerList(), player, to_select)
    end,
    on_use = function(self, room, player, targets)
        for _, p in ipairs(targets) do
            local duel = sgs.Sanguosha:cloneCard("duel")
            if duel then
                duel:setSkillName("_stzc_zlp_shizhan")
                room:useCard(sgs.CardUseStruct(duel, p, player))
                duel:deleteLater()
            end
        end
    end,
}

stzc_zlp_shizhan = sgs.CreateViewAsSkill{
    name = "stzc_zlp_shizhan",
    n = 0,
    view_as = function(self, cards)
        return stzc_zlp_shizhanCard:clone()
    end,
    enabled_at_play = function(self, player)
        return player:usedTimes("#stzc_zlp_shizhanCard") < 1
    end,
}

-- 耀武：锁定技，当一名角色对你造成伤害时，若造成此伤害的牌：
--       为红色，其摸一张牌或回复1点体力；不为红色，你摸一张牌。
stzc_zlp_yaowu = sgs.CreateTriggerSkill{
    name = "stzc_zlp_yaowu",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.DamageInflicted},
    on_trigger = function(self, event, player, data, room)
        local damage = data:toDamage()
        if damage.to ~= player then return false end
        local card = damage.card
        if card and card:isRed() then
            local from = damage.from
            if from and from:isAlive() then
                local choice = room:askForChoice(from, self:objectName(),
                    "stzc_zlp_yaowu_draw+stzc_zlp_yaowu_recover", data)
                if choice == "stzc_zlp_yaowu_draw" then
                    from:drawCards(1, self:objectName())
                else
                    room:recover(from, sgs.RecoverStruct(player, nil, 1, self:objectName()))
                end
            end
        else
            player:drawCards(1, self:objectName())
        end
        return false
    end,
}

stzc_zlp_qun019:addSkill(stzc_zlp_shizhan)
stzc_zlp_qun019:addSkill(stzc_zlp_yaowu)

----------------------------------------------------------------------
-- 群020 弄权蛇蝎 何太后 3HP
-- 鸩毒/戚乱 复用官方 zhendu/qiluan
----------------------------------------------------------------------

stzc_zlp_qun020 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun020", "qun", 3, false)

stzc_zlp_qun020:addSkill("zhendu")
stzc_zlp_qun020:addSkill("qiluan")

----------------------------------------------------------------------
-- 群021 代天繁衍 袁术 4HP
-- 伪帝 复用官方 weidi；庸肆为 yongsi 将X固定为2的版本，自写
----------------------------------------------------------------------

stzc_zlp_qun021 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun021", "qun", 4)

-- 庸肆：锁定技，摸牌阶段，你额外摸两张牌；弃牌阶段开始时，你弃置两张牌。
stzc_zlp_yongsi = sgs.CreateTriggerSkill{
    name = "stzc_zlp_yongsi",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.DrawNCards, sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if event == sgs.DrawNCards then
            local draw = data:toDraw()
            if draw.reason ~= "draw_phase" then return false end
            draw.num = draw.num + 2
            data:setValue(draw)
        else
            if player:getPhase() ~= sgs.Player_Discard then return false end
            if player:getCardCount(true, true) > 0 then
                room:askForDiscard(player, self:objectName(), 2, 2, false, true,
                    "@stzc_zlp_yongsi")
            end
        end
        return false
    end,
}

stzc_zlp_qun021:addSkill(stzc_zlp_yongsi)
stzc_zlp_qun021:addSkill("weidi")

----------------------------------------------------------------------
-- 群025 诸雄入彀 何进 4HP
-- 谋诛：为 mouzhu 将"对手"改为"任一名其他角色"的版本，自写；
-- 延祸：为 yanhuo 将"对手"改为"杀死你的角色"的版本，自写
----------------------------------------------------------------------

stzc_zlp_qun025 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun025", "qun", 4)

-- 谋诛：出牌阶段限一次，你可以令一名其他角色交给你一张手牌，
--       若其手牌数小于你，其视为对你使用一张【杀】（无视距离）或【决斗】。
stzc_zlp_mouzhuCard = sgs.CreateSkillCard{
    name = "stzc_zlp_mouzhuCard",
    skill_name = "stzc_zlp_mouzhu",
    will_throw = false,
    filter = function(self, targets, to_select, player)
        return #targets < 1 and to_select ~= player and not to_select:isKongcheng()
    end,
    on_use = function(self, room, player, targets)
        local target = targets[1]
        local card = nil
        if target:getHandcardNum() > 1 then
            card = room:askForCard(target, ".!", "@stzc_zlp_mouzhu_give",
                sgs.QVariant(), sgs.Card_MethodNone)
            if not card then
                card = target:getHandcards():at(math.random(0, target:getHandcardNum() - 1))
            end
        else
            card = target:getHandcards():first()
        end
        if not card then return end
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE,
            target:objectName(), player:objectName(), self:getSkillName(), "")
        room:obtainCard(player, card, reason, false)
        if not player:isAlive() or not target:isAlive() then return end
        if player:getHandcardNum() > target:getHandcardNum() then
            local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_NoSuit, 0)
            local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_NoSuit, 0)
            local choices = {}
            if slash and not target:isLocked(slash) and target:canSlash(player, slash, false) then
                table.insert(choices, "slash")
            end
            if duel and not target:isLocked(duel) and not target:isProhibited(player, duel) then
                table.insert(choices, "duel")
            end
            if #choices > 0 then
                local choice = room:askForChoice(target, self:getSkillName(),
                    table.concat(choices, "+"))
                if choice == "slash" and slash then
                    room:useCard(sgs.CardUseStruct(slash, target, player))
                elseif duel then
                    room:useCard(sgs.CardUseStruct(duel, target, player))
                end
            end
            if slash then slash:deleteLater() end
            if duel then duel:deleteLater() end
        end
    end,
}

stzc_zlp_mouzhu = sgs.CreateViewAsSkill{
    name = "stzc_zlp_mouzhu",
    n = 0,
    view_as = function(self, cards)
        return stzc_zlp_mouzhuCard:clone()
    end,
    enabled_at_play = function(self, player)
        if player:usedTimes("#stzc_zlp_mouzhuCard") >= 1 then return false end
        for _, p in sgs.qlist(player:getAliveSiblings()) do
            if not p:isKongcheng() then return true end
        end
        return false
    end,
}

-- 延祸：当你死亡时，你可以弃置杀死你的角色至多X张牌（X为你的牌数）。
stzc_zlp_yanhuo = sgs.CreateTriggerSkill{
    name = "stzc_zlp_yanhuo",
    events = {sgs.BeforeGameOverJudge, sgs.Death},
    can_trigger = function(self, target)
        return target ~= nil
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.BeforeGameOverJudge then
            if player:hasSkill(self:objectName()) then
                player:setMark("stzc_zlp_yanhuo_count", player:getCardCount())
            end
            return false
        end
        local death = data:toDeath()
        if death.who ~= player or not player:hasSkill(self:objectName()) then return false end
        local n = player:getMark("stzc_zlp_yanhuo_count")
        if n <= 0 then return false end
        local killer = nil
        if death.damage then killer = death.damage.from end
        if not killer or not killer:isAlive() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        for i = 1, n do
            if not killer:isAlive() then break end
            if player:canDiscard(killer, "he") then
                local id = room:askForCardChosen(player, killer, "he", self:objectName(),
                    false, sgs.Card_MethodDiscard)
                if id >= 0 then
                    room:throwCard(id, killer, player)
                end
            else
                break
            end
        end
        return false
    end,
}

stzc_zlp_qun025:addSkill(stzc_zlp_mouzhu)
stzc_zlp_qun025:addSkill(stzc_zlp_yanhuo)

----------------------------------------------------------------------
-- 群026 策马逐塞 公孙瓒 4HP
-- 义从/趫猛 复用官方 yicong/olqiaomeng
----------------------------------------------------------------------

stzc_zlp_qun026 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun026", "qun", 4)

stzc_zlp_qun026:addSkill("yicong")
stzc_zlp_qun026:addSkill("olqiaomeng")

----------------------------------------------------------------------
-- 群027 关西黠狐 韩遂 4HP
-- 马术 复用官方 mashu；逆乱为 niluan 的"任一其他角色"版本，自写
----------------------------------------------------------------------

stzc_zlp_qun027 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun027", "qun", 4)

-- 逆乱：其他角色的结束阶段，若其体力值大于你或其本回合对你使用过【杀】，
--       你可以将一张黑色牌当【杀】对其使用（有距离限制）。
stzc_zlp_niluan = sgs.CreateTriggerSkill{
    name = "stzc_zlp_niluan",
    events = {sgs.EventPhaseStart, sgs.CardUsed},
    global = true,
    can_trigger = function(self, target)
        return target and target:isAlive()
    end,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.CardUsed then
            local use = data:toCardUse()
            if use.card and use.card:isKindOf("Slash") then
                for _, p in sgs.qlist(use.to) do
                    if p:isAlive() and p:hasSkill(self:objectName()) then
                        room:addPlayerMark(player, "stzc_zlp_niluan_target-Clear", 1)
                        break
                    end
                end
            end
            return false
        end
        if player:getPhase() ~= sgs.Player_Finish then return false end
        local hansui = room:findPlayerBySkillName(self:objectName())
        if not hansui or not hansui:isAlive() or hansui == player then return false end
        if not (player:getHp() > hansui:getHp()
            or player:getMark("stzc_zlp_niluan_target-Clear") > 0) then
            return false
        end
        local dummy = sgs.Sanguosha:cloneCard("slash", sgs.Card_NoSuit, 0)
        if not dummy then return false end
        dummy:deleteLater()
        if not hansui:canSlash(player, dummy, true) then return false end
        if not room:askForSkillInvoke(hansui, self:objectName(), data) then return false end
        local card = room:askForCard(hansui, ".|black|.|hand", "@stzc_zlp_niluan",
            data, sgs.Card_MethodNone)
        if not card then return false end
        local slash = sgs.Sanguosha:cloneCard("slash", card:getSuit(), card:getNumber())
        if not slash then return false end
        slash:setSkillName("_stzc_zlp_niluan")
        slash:addSubcard(card:getId())
        if hansui:canSlash(player, slash, true) then
            room:useCard(sgs.CardUseStruct(slash, hansui, player))
        end
        slash:deleteLater()
        return false
    end,
}

stzc_zlp_qun027:addSkill(stzc_zlp_niluan)

----------------------------------------------------------------------
-- 群028 刚直壮烈 陈宫 3HP
-- 明策/智迟 复用官方 mingce/zhichi
----------------------------------------------------------------------

stzc_zlp_qun028 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun028", "qun", 3)

stzc_zlp_qun028:addSkill("mingce")
stzc_zlp_qun028:addSkill("zhichi")

----------------------------------------------------------------------
-- 群029 此志无前 高顺 4HP
-- 陷阵/禁酒 复用官方 xianzhen/secondtenyearjinjiu
----------------------------------------------------------------------

stzc_zlp_qun029 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun029", "qun", 4)

stzc_zlp_qun029:addSkill("xianzhen")
stzc_zlp_qun029:addSkill("secondtenyearjinjiu")

----------------------------------------------------------------------
-- 群030 跨蹈汉南 刘表 4HP
-- 宗室 复用官方 zongshi；自守为 newzishou 的"X为已损失体力值"版本，自写
----------------------------------------------------------------------

stzc_zlp_qun030 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun030", "qun", 4)

-- 自守：摸牌阶段，你可以额外摸X张牌（X为你已损失的体力值），
--       若如此做，本回合你使用牌不能指定其他角色为目标。
stzc_zlp_zishou = sgs.CreateDrawCardsSkill{
    name = "stzc_zlp_zishou",
    draw_num_func = function(self, player, n, room)
        local lost = player:getLostHp()
        if lost > 0 and room:askForSkillInvoke(player, self:objectName()) then
            room:broadcastSkillInvoke(self:objectName())
            room:setPlayerFlag(player, "stzc_zlp_zishou_used")
            return n + lost
        end
        return n
    end,
}

stzc_zlp_zishou_prohibit = sgs.CreateProhibitSkill{
    name = "#stzc_zlp_zishou",
    is_prohibited = function(self, from, to, card)
        if card:isKindOf("SkillCard") then return false end
        return from ~= to and from:hasFlag("stzc_zlp_zishou_used")
    end,
}

stzc_zlp_qun030:addSkill(stzc_zlp_zishou)
stzc_zlp_qun030:addSkill(stzc_zlp_zishou_prohibit)
stzc_zlp_qun030:addSkill("zongshi")

----------------------------------------------------------------------
-- 群031 悲凰穹哕 伏皇后 3HP
-- 潜流 复用 shixinrumo 的 yiqianliu（自己被杀时距离0可触发）；
-- 密图：为 yimitu 的单体简化版，自写
----------------------------------------------------------------------

stzc_zlp_qun031 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun031", "qun", 3, false)

-- 密图：准备阶段，你可以令一名角色摸一张牌并展示之，
--       然后其须与你指定的另一名角色拼点，赢的角色视为对没赢的角色使用一张【杀】。
--       若其未以展示牌拼点，你失去1点体力。
stzc_zlp_mitu = sgs.CreateTriggerSkill{
    name = "stzc_zlp_mitu",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Start then return false end
        if room:getAlivePlayers():length() < 2 then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local all = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            all:append(p)
        end
        local a = room:askForPlayerChosen(player, all, self:objectName(),
            "@stzc_zlp_mitu", true, true)
        if not a then return false end
        local ids = room:drawCardsList(a, 1, self:objectName())
        if ids:isEmpty() then return false end
        local id = ids:first()
        room:showCard(a, id)
        local b_cands = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if p ~= a then b_cands:append(p) end
        end
        local b = room:askForPlayerChosen(player, b_cands, self:objectName(),
            "@stzc_zlp_mitu_b", true, true)
        if not b then return false end
        local used_shown = false
        if a:canPindian(b) then
            local pd = a:PinDian(b, self:objectName())
            if pd then
                used_shown = pd.from_card and (pd.from_card:getEffectiveId() == id) or false
                local dc = sgs.Sanguosha:cloneCard("slash", sgs.Card_NoSuit, 0)
                if dc then
                    dc:setSkillName("_stzc_zlp_mitu")
                    if pd.success then
                        if a:isAlive() and b:isAlive() and a:canSlash(b, dc, false) then
                            room:useCard(sgs.CardUseStruct(dc, a, b))
                        end
                    elseif pd.to_number > pd.from_number then
                        if a:isAlive() and b:isAlive() and b:canSlash(a, dc, false) then
                            room:useCard(sgs.CardUseStruct(dc, b, a))
                        end
                    end
                    dc:deleteLater()
                end
            end
        end
        if not used_shown and player:isAlive() then
            room:loseHp(player, 1, true, nil, self:objectName())
        end
        return false
    end,
}

stzc_zlp_qun031:addSkill(stzc_zlp_mitu)
stzc_zlp_qun031:addSkill("yiqianliu")

----------------------------------------------------------------------
-- 群032 暴主狐婿 李儒 3HP
-- 绝策/灭计/焚城 均为改版，自写
----------------------------------------------------------------------

stzc_zlp_qun032 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun032", "qun", 3)

-- 绝策：结束阶段，你可以对任意名没有手牌的角色各造成1点伤害。
stzc_zlp_juece = sgs.CreateTriggerSkill{
    name = "stzc_zlp_juece",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Finish then return false end
        local picked = {}
        local function has_picked(p)
            for _, name in ipairs(picked) do
                if name == p:objectName() then return true end
            end
            return false
        end
        local cands = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:getHandcardNum() == 0 then cands:append(p) end
        end
        if cands:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        while player:isAlive() do
            local cands2 = sgs.SPlayerList()
            for _, p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:isAlive() and p:getHandcardNum() == 0 and not has_picked(p) then
                    cands2:append(p)
                end
            end
            if cands2:isEmpty() then break end
            local t = room:askForPlayerChosen(player, cands2, self:objectName(),
                "@stzc_zlp_juece", true, true)
            if not t then break end
            table.insert(picked, t:objectName())
            room:damage(sgs.DamageStruct(self:objectName(), player, t, 1))
        end
        return false
    end,
}

-- 灭计：当你使用非虚拟的黑色普通锦囊牌的结算结束后，你可以视为使用该牌。
stzc_zlp_mieji = sgs.CreateTriggerSkill{
    name = "stzc_zlp_mieji",
    events = {sgs.CardFinished},
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        local card = use.card
        if use.from ~= player then return false end
        if not card or card:isVirtualCard() then return false end
        if not card:isBlack() then return false end
        if not card:isKindOf("TrickCard") then return false end
        if card:isKindOf("DelayedTrick") then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local clone = sgs.Sanguosha:cloneCard(card:objectName(), card:getSuit(), card:getNumber())
        if not clone then return false end
        clone:setSkillName(self:objectName())
        local no_select = clone:targetFixed()
            or clone:isKindOf("AOE") or clone:isKindOf("GlobalEffect")
        local selected = {}
        if not no_select then
            while true do
                local plist = sgs.PlayerList()
                for _, p in ipairs(selected) do plist:append(p) end
                local cands = sgs.SPlayerList()
                for _, p in sgs.qlist(room:getAlivePlayers()) do
                    if p ~= player and clone:targetFilter(plist, p, player) then
                        cands:append(p)
                    end
                end
                if cands:isEmpty() then break end
                local t = room:askForPlayerChosen(player, cands, self:objectName(),
                    "@stzc_zlp_mieji", true, true)
                if not t then break end
                table.insert(selected, t)
                -- 已满足且无法再选时结束
                local plist2 = sgs.PlayerList()
                for _, p in ipairs(selected) do plist2:append(p) end
                if clone:targetsFeasible(plist2, player) then
                    local more = false
                    for _, p in sgs.qlist(room:getAlivePlayers()) do
                        if p ~= player and clone:targetFilter(plist2, p, player) then
                            more = true
                            break
                        end
                    end
                    if not more then break end
                    if not room:askForSkillInvoke(player, self:objectName() .. "_more", data) then
                        break
                    end
                end
            end
            local plist3 = sgs.PlayerList()
            for _, p in ipairs(selected) do plist3:append(p) end
            if not clone:targetsFeasible(plist3, player) then
                clone:deleteLater()
                return false
            end
        end
        local slist = sgs.SPlayerList()
        for _, p in ipairs(selected) do slist:append(p) end
        if slist:isEmpty() and not no_select then
            clone:deleteLater()
            return false
        end
        room:useCard(sgs.CardUseStruct(clone, player, slist))
        clone:deleteLater()
        return false
    end,
}

-- 焚城：限定技，出牌阶段，你可以令所有其他角色各选择一项：
--       弃置至少X+1张牌（X为其上家以此法弃置的牌数）；
--       或受到你造成的1点火焰伤害。
--       （上家以此法受到伤害时记0，故下家只需弃至少1张；多弃可坑下家。）
stzc_zlp_fenchengCard = sgs.CreateSkillCard{
    name = "stzc_zlp_fenchengCard",
    skill_name = "stzc_zlp_fencheng",
    target_fixed = true,
    mute = true,
    on_use = function(self, room, player, targets)
        room:broadcastSkillInvoke(self:objectName())
        room:removePlayerMark(player, "@stzc_zlp_fencheng")
        room:setTag("stzc_zlp_fencheng_discard", sgs.QVariant(0))
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() then
                local prev = room:getTag("stzc_zlp_fencheng_discard"):toInt()
                local need = prev + 1
                local done = false
                if p:canDiscard(p, "he") then
                    local dc = room:askForDiscard(p, self:getSkillName(), 999, need, true, true,
                        "@stzc_zlp_fencheng_d:" .. need)
                    if dc then
                        room:setTag("stzc_zlp_fencheng_discard", sgs.QVariant(dc:subcardsLength()))
                        done = true
                    end
                end
                if not done then
                    room:setTag("stzc_zlp_fencheng_discard", sgs.QVariant(0))
                    if p:isAlive() and player:isAlive() then
                        room:damage(sgs.DamageStruct(self:getSkillName(), player, p, 1,
                            sgs.DamageStruct_Fire))
                    end
                end
                if not player:isAlive() then break end
            end
        end
    end,
}

stzc_zlp_fencheng = sgs.CreateZeroCardViewAsSkill{
    name = "stzc_zlp_fencheng",
    frequency = sgs.Skill_Limited,
    limit_mark = "@stzc_zlp_fencheng",
    view_as = function(self)
        return stzc_zlp_fenchengCard:clone()
    end,
    enabled_at_play = function(self, player)
        return player:getMark("@stzc_zlp_fencheng") >= 1
    end,
}

stzc_zlp_qun032:addSkill(stzc_zlp_juece)
stzc_zlp_qun032:addSkill(stzc_zlp_mieji)
stzc_zlp_qun032:addSkill(stzc_zlp_fencheng)

----------------------------------------------------------------------
-- 群039 疾风劲草 穆顺 4HP
-- 谋溃 复用官方 moukui
----------------------------------------------------------------------

stzc_zlp_qun039 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun039", "qun", 4)

stzc_zlp_qun039:addSkill("moukui")

----------------------------------------------------------------------
-- 群040 天龙残鳞 刘协 3HP
-- 天命/密诏 复用官方 newtianming/mizhao
----------------------------------------------------------------------

stzc_zlp_qun040 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun040", "qun", 3)

stzc_zlp_qun040:addSkill("newtianming")
stzc_zlp_qun040:addSkill("mizhao")

----------------------------------------------------------------------
-- 群041 情随梦逝 灵雎 3HP
-- 竭缘/焚心 复用官方 jieyuan/fenxin
----------------------------------------------------------------------

stzc_zlp_qun041 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun041", "qun", 3, false)

stzc_zlp_qun041:addSkill("jieyuan")
stzc_zlp_qun041:addSkill("fenxin")

----------------------------------------------------------------------
-- 群044 窥地守墟 张宝 3HP
-- 咒缚/影兵：为改版（摸一张牌并将手牌置为"咒"），自写
----------------------------------------------------------------------

stzc_zlp_qun044 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun044", "qun", 3)

-- 咒缚：出牌阶段限一次，你可以摸一张牌并将一张手牌置于一名其他角色的
--       武将牌旁，称为"咒"（每名角色限一张）；
--       当有"咒"的角色进行判定时，其将"咒"作为判定牌。
--       （没有可发动角色时不能发动，也就不能摸牌。）
stzc_zlp_zhoufu = sgs.CreateTriggerSkill{
    name = "stzc_zlp_zhoufu",
    events = {sgs.EventPhaseStart},
    on_trigger = function(self, event, player, data, room)
        if player:getPhase() ~= sgs.Player_Play then return false end
        if player:getMark("stzc_zlp_zhoufu-Clear") > 0 then return false end
        local cands = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:isAlive() and p:getPile("stzc_zlp_zhoufu"):isEmpty() then
                cands:append(p)
            end
        end
        if cands:isEmpty() then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local target = room:askForPlayerChosen(player, cands, self:objectName(),
            "@stzc_zlp_zhoufu", true, true)
        if not target then return false end
        room:addPlayerMark(player, "stzc_zlp_zhoufu-Clear", 1)
        player:drawCards(1, self:objectName())
        local card = room:askForCard(player, ".|.|.|hand!", "@stzc_zlp_zhoufu_card",
            data, sgs.Card_MethodNone)
        if not card then return false end
        local id = card:getEffectiveId()
        target:addToPile("stzc_zlp_zhoufu", id, false)
        return false
    end,
}

-- 判定牌替换（对应 mobile 版 Zhoufu 的 StartJudge 分支）
stzc_zlp_zhoufu_judge = sgs.CreateTriggerSkill{
    name = "#stzc_zlp_zhoufu-judge",
    events = {sgs.StartJudge},
    global = true,
    can_trigger = function(self, target)
        return target ~= nil
    end,
    on_trigger = function(self, event, player, data, room)
        local pile = player:getPile("stzc_zlp_zhoufu")
        if pile:isEmpty() then return false end
        local judge = data:toJudge()
        local id = pile:first()
        judge.card = sgs.Sanguosha:getCard(id)
        local log = sgs.LogMessage()
        log.type = "#stzc_zlp_zhoufu_judge"
        log.from = player
        log.arg = "stzc_zlp_zhoufu"
        log.card_str = tostring(id)
        room:sendLog(log)
        room:moveCardTo(judge.card, nil, player, sgs.Player_PlaceJudge,
            sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_JUDGE, player:objectName(),
                "stzc_zlp_zhoufu", judge.reason), true)
        judge:updateResult()
        data:setValue(judge)
        room:setTag("SkipGameRule", sgs.QVariant(sgs.StartJudge))
        return false
    end,
}

-- 影兵：当有"咒"的角色进行判定或使用与之花色相同的牌时，
--       你可以摸一张牌或弃置其一张牌。
stzc_zlp_yingbing = sgs.CreateTriggerSkill{
    name = "stzc_zlp_yingbing",
    events = {sgs.StartJudge, sgs.CardUsed},
    global = true,
    priority = -2,
    can_trigger = function(self, target)
        return target ~= nil
    end,
    on_trigger = function(self, event, player, data, room)
        local zhangbao = room:findPlayerBySkillName(self:objectName())
        if not zhangbao or not zhangbao:isAlive() then return false end
        local pile = player:getPile("stzc_zlp_zhoufu")
        local hit = false
        if event == sgs.StartJudge then
            if not pile:isEmpty() then
                local judge = data:toJudge()
                if judge.card and pile:contains(judge.card:getEffectiveId()) then
                    hit = true
                end
            end
        else
            local use = data:toCardUse()
            if use.card and not pile:isEmpty() then
                local zhou = sgs.Sanguosha:getCard(pile:first())
                if zhou and use.card:getSuit() == zhou:getSuit() then
                    hit = true
                end
            end
        end
        if not hit then return false end
        if not room:askForSkillInvoke(zhangbao, self:objectName(), data) then return false end
        local choice = room:askForChoice(zhangbao, self:objectName(),
            "stzc_zlp_yingbing_draw+stzc_zlp_yingbing_discard", data)
        if choice == "stzc_zlp_yingbing_draw" then
            zhangbao:drawCards(1, self:objectName())
        else
            if player:isAlive() and player:getCardCount(true, true) > 0 then
                local id = room:askForCardChosen(zhangbao, player, "he", self:objectName(),
                    false, sgs.Card_MethodDiscard)
                if id >= 0 then
                    room:throwCard(id, player, zhangbao)
                end
            end
        end
        return false
    end,
}

stzc_zlp_qun044:addSkill(stzc_zlp_zhoufu)
stzc_zlp_qun044:addSkill(stzc_zlp_zhoufu_judge)
stzc_zlp_qun044:addSkill(stzc_zlp_yingbing)

----------------------------------------------------------------------
-- 群045 合人作众 张梁 4HP
-- 符箓/助祭 复用官方 fulu/zhuji
----------------------------------------------------------------------

stzc_zlp_qun045 = sgs.General(sitianzicheng_qun, "stzc_zlp_qun045", "qun", 4)

stzc_zlp_qun045:addSkill("fulu")
stzc_zlp_qun045:addSkill("zhuji")

----------------------------------------------------------------------
-- 翻译
----------------------------------------------------------------------

sgs.LoadTranslationTable({
    ["sitianzicheng_qun"] = "注略篇·群将包",

    -- 群001 华佗
    ["stzc_zlp_qun001"] = "华佗",
    ["#stzc_zlp_qun001"] = "治世医骨",
    ["stzc_zlp_chuli"] = "除疠",
    [":stzc_zlp_chuli"] = "出牌阶段限一次，你可以弃置你与一名其他角色的各一张牌，以此法失去了黑桃牌的角色各摸一张牌。",
    ["@stzc_zlp_chuli"] = "除疠：请选择一名其他角色，你与其各弃置一张牌",

    -- 群002 吕布
    ["stzc_zlp_qun002"] = "吕布",
    ["#stzc_zlp_qun002"] = "强梁横阵",

    -- 群003 貂蝉
    ["stzc_zlp_qun003"] = "貂蝉",
    ["#stzc_zlp_qun003"] = "一舞倾世",

    -- 群004 袁绍
    ["stzc_zlp_qun004"] = "袁绍",
    ["#stzc_zlp_qun004"] = "名重天下",
    ["stzc_zlp_luanji"] = "乱击",
    [":stzc_zlp_luanji"] = "出牌阶段，你可以将两张手牌当【万箭齐发】使用（不能使用本回合发动此技能时已用过的花色）；其他角色响应你使用的【万箭齐发】打出【闪】时，你可以令其摸一张牌。",

    -- 群005 颜良&文丑
    ["stzc_zlp_qun005"] = "颜良&文丑",
    ["#stzc_zlp_qun005"] = "虎狼兄弟",

    -- 群006 董卓
    ["stzc_zlp_qun006"] = "董卓",
    ["#stzc_zlp_qun006"] = "淫威登欲",

    -- 群007 贾诩
    ["stzc_zlp_qun007"] = "贾诩",
    ["#stzc_zlp_qun007"] = "幕隐千筹",

    -- 群008 庞德
    ["stzc_zlp_qun008"] = "庞德",
    ["#stzc_zlp_qun008"] = "绝生悟死",

    -- 群009 左慈
    ["stzc_zlp_qun009"] = "左慈",
    ["#stzc_zlp_qun009"] = "谜生幻隐",

    -- 群010 张角
    ["stzc_zlp_qun010"] = "张角",
    ["#stzc_zlp_qun010"] = "驱天覆世",
    ["stzc_zlp_leiji"] = "雷击",
    [":stzc_zlp_leiji"] = "当你使用或打出一张【闪】时，你可以令一名其他角色进行判定：若结果不为红桃，你对其造成1点雷电伤害，且若结果为黑桃，此伤害+1。",
    ["@stzc_zlp_leiji"] = "雷击：请选择一名其他角色进行判定",

    -- 群011 于吉
    ["stzc_zlp_qun011"] = "于吉",
    ["#stzc_zlp_qun011"] = "惑心之蛊",
    ["stzc_zlp_guhuo"] = "蛊惑",
    [":stzc_zlp_guhuo"] = "每名角色的回合限一次，你可以扣置一张手牌当一张基本牌或普通锦囊牌使用或打出，然后体力值大于0的其他角色可以质疑。当有角色质疑时，则亮出此牌：若为假，此牌作废；若为真，该角色失去1点体力。",

    -- 群012 蔡文姬
    ["stzc_zlp_qun012"] = "蔡文姬",
    ["#stzc_zlp_qun012"] = "悲音存草",

    -- 群015 纪灵
    ["stzc_zlp_qun015"] = "纪灵",
    ["#stzc_zlp_qun015"] = "当世真君",
    ["stzc_zlp_shuangren"] = "双刃",
    [":stzc_zlp_shuangren"] = "出牌阶段限一次，若你本阶段未使用过【杀】，你可以与一名其他角色拼点：若你赢，你视为使用一张【杀】（无视距离与次数）；若你没赢，本回合你不能使用【杀】。",
    ["@stzc_zlp_shuangren"] = "双刃：请选择一名其他角色拼点",
    ["@stzc_zlp_shuangren_slash"] = "双刃：请选择【杀】的目标（无视距离与次数）",

    -- 群017 潘凤
    ["stzc_zlp_qun017"] = "潘凤",
    ["#stzc_zlp_qun017"] = "联军上将",
    ["stzc_zlp_kuangfu"] = "狂斧",
    [":stzc_zlp_kuangfu"] = "当你使用【杀】指定一名目标角色后，你可以获得其装备区里的一张牌，然后若此【杀】未对其造成伤害，你弃置两张手牌。",
    ["@stzc_zlp_kuangfu"] = "狂斧：请弃置两张手牌",

    -- 群019 华雄
    ["stzc_zlp_qun019"] = "华雄",
    ["#stzc_zlp_qun019"] = "暴主横刃",
    ["stzc_zlp_shizhan"] = "势斩",
    [":stzc_zlp_shizhan"] = "出牌阶段限一次，你可以令一名其他角色视为对你使用一张【决斗】。",
    ["stzc_zlp_yaowu"] = "耀武",
    [":stzc_zlp_yaowu"] = "锁定技，当一名角色对你造成伤害时，若造成此伤害的牌：为红色，其摸一张牌或回复1点体力；不为红色，你摸一张牌。",
    ["stzc_zlp_yaowu_draw"] = "摸一张牌",
    ["stzc_zlp_yaowu_recover"] = "回复1点体力",

    -- 群020 何太后
    ["stzc_zlp_qun020"] = "何太后",
    ["#stzc_zlp_qun020"] = "弄权蛇蝎",

    -- 群021 袁术
    ["stzc_zlp_qun021"] = "袁术",
    ["#stzc_zlp_qun021"] = "代天繁衍",
    ["stzc_zlp_yongsi"] = "庸肆",
    [":stzc_zlp_yongsi"] = "锁定技，摸牌阶段，你额外摸两张牌；弃牌阶段开始时，你弃置两张牌。",
    ["@stzc_zlp_yongsi"] = "庸肆：请弃置两张牌",

    -- 群025 何进
    ["stzc_zlp_qun025"] = "何进",
    ["#stzc_zlp_qun025"] = "诸雄入彀",
    ["stzc_zlp_mouzhu"] = "谋诛",
    [":stzc_zlp_mouzhu"] = "出牌阶段限一次，你可以令一名其他角色交给你一张手牌，若其手牌数小于你，其视为对你使用一张【杀】（无视距离）或【决斗】。",
    ["@stzc_zlp_mouzhu_give"] = "谋诛：请选择一张手牌交给该角色",
    ["stzc_zlp_yanhuo"] = "延祸",
    [":stzc_zlp_yanhuo"] = "当你死亡时，你可以弃置杀死你的角色至多X张牌（X为你的牌数）。",

    -- 群026 公孙瓒
    ["stzc_zlp_qun026"] = "公孙瓒",
    ["#stzc_zlp_qun026"] = "策马逐塞",

    -- 群027 韩遂
    ["stzc_zlp_qun027"] = "韩遂",
    ["#stzc_zlp_qun027"] = "关西黠狐",
    ["stzc_zlp_niluan"] = "逆乱",
    [":stzc_zlp_niluan"] = "其他角色的结束阶段，若其体力值大于你或其本回合对你使用过【杀】，你可以将一张黑色牌当【杀】对其使用（有距离限制）。",
    ["@stzc_zlp_niluan"] = "逆乱：请将一张黑色牌当【杀】对其使用",

    -- 群028 陈宫
    ["stzc_zlp_qun028"] = "陈宫",
    ["#stzc_zlp_qun028"] = "刚直壮烈",

    -- 群029 高顺
    ["stzc_zlp_qun029"] = "高顺",
    ["#stzc_zlp_qun029"] = "此志无前",

    -- 群030 刘表
    ["stzc_zlp_qun030"] = "刘表",
    ["#stzc_zlp_qun030"] = "跨蹈汉南",
    ["stzc_zlp_zishou"] = "自守",
    [":stzc_zlp_zishou"] = "摸牌阶段，你可以额外摸X张牌（X为你已损失的体力值），若如此做，本回合你使用牌不能指定其他角色为目标。",

    -- 群031 伏皇后
    ["stzc_zlp_qun031"] = "伏皇后",
    ["#stzc_zlp_qun031"] = "悲凰穹哕",
    ["stzc_zlp_mitu"] = "密图",
    [":stzc_zlp_mitu"] = "准备阶段，你可以令一名角色摸一张牌并展示之，然后其须与你指定的另一名角色拼点，赢的角色视为对没赢的角色使用一张【杀】。若其未以展示牌拼点，你失去1点体力。",
    ["@stzc_zlp_mitu"] = "密图：请选择一名角色，其摸一张牌并展示",
    ["@stzc_zlp_mitu_b"] = "密图：请选择另一名角色与其拼点",

    -- 群032 李儒
    ["stzc_zlp_qun032"] = "李儒",
    ["#stzc_zlp_qun032"] = "暴主狐婿",
    ["stzc_zlp_juece"] = "绝策",
    [":stzc_zlp_juece"] = "结束阶段，你可以对任意名没有手牌的角色各造成1点伤害。",
    ["@stzc_zlp_juece"] = "绝策：请选择一名没有手牌的角色",
    ["stzc_zlp_mieji"] = "灭计",
    [":stzc_zlp_mieji"] = "当你使用非虚拟的黑色普通锦囊牌的结算结束后，你可以视为使用该牌。",
    ["@stzc_zlp_mieji"] = "灭计：请选择该牌的目标",
    ["stzc_zlp_mieji_more"] = "灭计：是否继续选择目标？",
    ["stzc_zlp_fencheng"] = "焚城",
    [":stzc_zlp_fencheng"] = "限定技，出牌阶段，你可以令所有其他角色各选择一项：弃置至少X+1张牌（X为其上家以此法弃置的牌数）；或受到你造成的1点火焰伤害。",
    ["@stzc_zlp_fencheng"] = "焚城",
    ["@stzc_zlp_fencheng_d"] = "焚城：请弃置至少 %1 张牌，否则受到1点火焰伤害",

    -- 群039 穆顺
    ["stzc_zlp_qun039"] = "穆顺",
    ["#stzc_zlp_qun039"] = "疾风劲草",

    -- 群040 刘协
    ["stzc_zlp_qun040"] = "刘协",
    ["#stzc_zlp_qun040"] = "天龙残鳞",

    -- 群041 灵雎
    ["stzc_zlp_qun041"] = "灵雎",
    ["#stzc_zlp_qun041"] = "情随梦逝",

    -- 群044 张宝
    ["stzc_zlp_qun044"] = "张宝",
    ["#stzc_zlp_qun044"] = "窥地守墟",
    ["stzc_zlp_zhoufu"] = "咒缚",
    [":stzc_zlp_zhoufu"] = "出牌阶段限一次，你可以摸一张牌并将一张手牌置于一名其他角色的武将牌旁，称为“咒”（每名角色限一张）；当有“咒”的角色进行判定时，其将“咒”作为判定牌。",
    ["@stzc_zlp_zhoufu"] = "咒缚：请选择一名其他角色",
    ["@stzc_zlp_zhoufu_card"] = "咒缚：请选择一张手牌置于该角色的武将牌旁",
    ["#stzc_zlp_zhoufu_judge"] = "%from 的判定牌被“咒缚”牌替换",
    ["stzc_zlp_yingbing"] = "影兵",
    [":stzc_zlp_yingbing"] = "当有“咒”的角色进行判定或使用与之花色相同的牌时，你可以摸一张牌或弃置其一张牌。",
    ["stzc_zlp_yingbing_draw"] = "摸一张牌",
    ["stzc_zlp_yingbing_discard"] = "弃置其一张牌",

    -- 群045 张梁
    ["stzc_zlp_qun045"] = "张梁",
    ["#stzc_zlp_qun045"] = "合人作众",
})

-- 保持 Lua 侧创建的技能/牌原型引用，避免被 Lua GC 回收后 C++ 侧留下悬空指针
stzc_zlp_qun_keepalive = {
    stzc_zlp_chuli,
    stzc_zlp_luanjivs, stzc_zlp_luanji,
    stzc_zlp_leiji,
    stzc_zlp_guhuoCard, stzc_zlp_guhuovs, stzc_zlp_guhuo,
    stzc_zlp_shuangrenCard, stzc_zlp_shuangren, stzc_zlp_shuangren_limit,
    stzc_zlp_kuangfu,
    stzc_zlp_shizhanCard, stzc_zlp_shizhan, stzc_zlp_yaowu,
    stzc_zlp_yongsi,
    stzc_zlp_mouzhuCard, stzc_zlp_mouzhu, stzc_zlp_yanhuo,
    stzc_zlp_niluan,
    stzc_zlp_zishou, stzc_zlp_zishou_prohibit,
    stzc_zlp_mitu,
    stzc_zlp_juece, stzc_zlp_mieji,
    stzc_zlp_fenchengCard, stzc_zlp_fencheng,
    stzc_zlp_zhoufu, stzc_zlp_zhoufu_judge, stzc_zlp_yingbing,
}

return { sitianzicheng_qun }
