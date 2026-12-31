-- 司天紫成·注略篇 AI
-- 依据：extensions/sitianzicheng.lua、sitianzichengwu.lua、sitianzichengshu.lua

-- 护盾（stzc_hudun）：受到伤害时，可以弃一枚“护盾”防止整段伤害。
-- 决策：致命伤害必防；2 点及以上伤害防；残血（≤2）时防；其余保留护盾。
sgs.ai_skill_invoke.stzc_hudun = function(self, data)
	local damage = data:toDamage()
	if not damage.to or damage.to:objectName() ~= self.player:objectName() then return false end
	if self.player:getMark("@Hudun") < 1 then return false end
	local hp = self.player:getHp()
	if damage.damage >= hp then return true end
	if damage.damage >= 2 then return true end
	if hp <= 2 then return true end
	return false
end

----------------------------------------------------------------------
-- 枭雄（stzc_tyrant_reveal）：首个出牌阶段主动亮身份
-- +1 体力上限、回 1 血、获得主公技并公开身份；收益优先于一般出牌
----------------------------------------------------------------------
sgs.ai_fill_skill.stzc_tyrant_reveal = function(self)
	if self.player:getRole() ~= "tyrant" then return end
	if self.player:getMark("stzc_tyrant_revealed") > 0 then return end
	return sgs.Card_Parse("#stzc_tyrant_revealCard:.:")
end

sgs.ai_skill_use_func["#stzc_tyrant_revealCard"] = function(card, use, self)
	use.card = card
end

sgs.ai_use_value.stzc_tyrant_revealCard = 8.0
sgs.ai_use_priority.stzc_tyrant_revealCard = 9.0

----------------------------------------------------------------------
-- 枭雄身份专项立场（由 smart-ai.lua:objectiveLevel 调用）
-- 击杀枭雄奖励：摸 5 或回 1 摸 3（gamerule.cpp:1774-1781）
-- 枭雄死亡后存活反贼转内奸，且内奸只能单独或与平民胜利
----------------------------------------------------------------------
local function stzc_aliveRoleCount(room, ...)
	local wanted = {...}
	local n = 0
	for _,p in sgs.qlist(room:getAlivePlayers()) do
		for _,r in ipairs(wanted) do
			if p:getRole() == r then n = n + 1; break end
		end
	end
	return n
end

sgs.tyrantObjectiveLevel = function(self, to, process)
	if not to or to == self.player then return nil end
	local myRole = self.player:getRole()
	local role = to:getRole()
	local room = self.room
	local revealed = to:getMark("stzc_tyrant_revealed") > 0

	-- 枭雄自己：公开的反贼方协作核心，推主公/忠臣/储君，与反贼互保
	if myRole == "tyrant" then
		if role == "lord" then return 5 end
		if role == "loyalist" or role == "heir" then return 4 end
		if role == "rebel" or role == "tyrant" then return -2 end
		if role == "renegade" then return stzc_aliveRoleCount(room, "renegade") > 1 and 3 or 0 end
		return 0
	end

	-- 未亮身份的枭雄沿用 C++ normalizeRole(tyrant→rebel)
	if role ~= "tyrant" or not revealed then return nil end

	-- 主忠储：本就敌对，已亮枭雄带击杀奖励且死后打乱反贼阵营，提高优先级
	if myRole == "lord" or myRole == "loyalist" or myRole == "heir" then return 5 end

	-- 反贼：不主动背刺；仅当主忠储全灭、自己转内奸后仍有独胜机会时才考虑
	if myRole == "rebel" then
		local lordSide = stzc_aliveRoleCount(room, "lord", "loyalist", "heir")
		local renegades = stzc_aliveRoleCount(room, "renegade")
		if lordSide == 0 and renegades >= 2 and self.player:getHp() >= 3
			and self.player:getHandcardNum() >= 3 then
			return to:getHp() + 2
		end
		return -2
	end

	-- 内奸：奖励收益需扣除「枭雄死后反贼全转内奸」带来的清场成本
	if myRole == "renegade" then
		if self.player:getHp() >= 3 and self.player:getHandcardNum() >= 3 then return 4 end
		return 1
	end

	return nil
end

-- 内奸独胜裁定下的残局互斗：主忠储/枭雄/反贼均不在场且有多名内奸时，内奸彼此为敌
local stzc_objectiveLevelBase = SmartAI.objectiveLevel
function SmartAI:objectiveLevel(to)
	if self.player:getRole() == "renegade" and to and to ~= self.player
		and to:getRole() == "renegade" then
		local room = self.room
		if stzc_aliveRoleCount(room, "lord", "loyalist", "heir", "tyrant", "rebel") == 0
			and stzc_aliveRoleCount(room, "renegade") > 1 then
			return 4
		end
	end
	return stzc_objectiveLevelBase(self, to)
end

-- 击杀奖励 / 转内奸代价的意图信号
sgs.tyrantIntentionBonus = function(from, to, level)
	if level <= 0 or not to or to:getRole() ~= "tyrant"
		or to:getMark("stzc_tyrant_revealed") < 1 then
		return 0
	end
	local r = from:getRole()
	if r == "lord" or r == "loyalist" or r == "heir" then
		return level * 0.3
	elseif r == "rebel" then
		return -level * 0.6
	elseif r == "renegade" then
		return level * 0.15
	end
	return 0
end

-- 枭雄死亡：存活反贼转内奸后同步全场 AI 推断并刷新敌友
sgs.ai_event_callback[sgs.Death].stzc_tyrant_role_sync = function(self, player, data)
	local de = data:toDeath()
	if not de.who or de.who:getRole() ~= "tyrant" then return end
	if player:objectName() ~= de.who:objectName() then return end
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:getRole() == "renegade" then
			sgs.ai_role[p:objectName()] = "renegade"
			if sgs.roleValue[p:objectName()] then
				sgs.roleValue[p:objectName()].renegade = 65535
			end
		end
	end
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		local ai = sgs.ais[p:objectName()]
		if ai then ai:updatePlayers(true) end
	end
	updateAlivePlayerRoles()
end

----------------------------------------------------------------------
-- 平民（commoner）：无阵营、存活即搭便车获胜
-- 目标：自保 + 随大流；均势低调，一边倒时下场跟风拉大距离，残局按悬殊度应变
-- 身份保持私有，所有估值只读 sgs.ai_role 与 hasShownRole()，不读真实身份
-- 下列常量为建议初值，待 8 人局实测校准（见 司天紫成mod_docs/平民AI设计.md）
----------------------------------------------------------------------
local COMMONER_HATE_THRESHOLD    = 8    -- 触发自保上调的逐对仇恨阈值
local COMMONER_BANDWAGON_DIFF    = 4    -- 判定「一边倒」的 |diff| 阈值
local COMMONER_ENDGAME_DIFF      = 8    -- 残局解锁主动进攻的 |diff| 阈值
local COMMONER_ENDGAME_HP_GAP    = 2    -- 残局领先方与落后方体力差阈值
local COMMONER_HATE_DECAY        = 0.75 -- 每轮仇恨衰减
local COMMONER_MOMENTUM_DECAY    = 0.85 -- 每轮击杀/伤害流向衰减

sgs.ai_commoner_hate = {}
sgs.commoner_momentum = {loyalist = 0, rebel = 0}

-- 逐对仇恨与击杀/伤害流向：复用 sgs.updateIntention 的意图量纲，一次结算只记一笔
local stzc_updateIntentionBase = sgs.updateIntention
function sgs.updateIntention(from, to, level)
	if stzc_updateIntentionBase then stzc_updateIntentionBase(from, to, level) end
	if not from or not to or from == to or type(from) ~= "userdata" or type(to) ~= "userdata"
		or not level or level <= 0 then return end
	local fn, tn = from:objectName(), to:objectName()
	sgs.ai_commoner_hate[tn] = sgs.ai_commoner_hate[tn] or {}
	sgs.ai_commoner_hate[tn][fn] = (sgs.ai_commoner_hate[tn][fn] or 0) + level
	local r = sgs.ai_role[fn]
	if r == "lord" or r == "loyalist" or r == "heir" then
		sgs.commoner_momentum.loyalist = sgs.commoner_momentum.loyalist + level
	elseif r == "rebel" or r == "tyrant" then
		sgs.commoner_momentum.rebel = sgs.commoner_momentum.rebel + level
	end
end

-- 每轮衰减一次（每名玩家的 Start 阶段只由该玩家自己的 AI 执行）
sgs.ai_event_callback[sgs.EventPhaseStart].stzc_commoner_decay = function(self, player, data)
	if player:getPhase() ~= sgs.Player_Start then return end
	if player:objectName() ~= self.player:objectName() then return end
	if (sgs.turncount or 0) <= 1 then
		sgs.ai_commoner_hate = {}
		sgs.commoner_momentum = {loyalist = 0, rebel = 0}
		return
	end
	local t = sgs.ai_commoner_hate[player:objectName()]
	if t then
		for k,v in pairs(t) do
			t[k] = v * COMMONER_HATE_DECAY
			if t[k] < 0.5 then t[k] = nil end
		end
	end
	sgs.commoner_momentum.loyalist = sgs.commoner_momentum.loyalist * COMMONER_MOMENTUM_DECAY
	sgs.commoner_momentum.rebel = sgs.commoner_momentum.rebel * COMMONER_MOMENTUM_DECAY
end

-- 只按 AI 推断身份与明置身份判定阵营归属，绝不读取未公开的真实身份
local function stzc_commonerSide(room, p)
	if not p then return nil end
	if p:hasShownRole() then
		local r = p:getRole()
		if r == "lord" or r == "loyalist" or r == "heir" then return "loyalist" end
		if r == "rebel" or r == "tyrant" then return "rebel" end
		return nil
	end
	local r = sgs.ai_role[p:objectName()]
	if r == "lord" or r == "loyalist" or r == "heir" then return "loyalist" end
	if r == "rebel" or r == "tyrant" then return "rebel" end
	return nil
end

local function stzc_commonerSideScores(room)
	local ls = sgs.commoner_momentum.loyalist or 0
	local rs = sgs.commoner_momentum.rebel or 0
	for _,p in sgs.qlist(room:getAlivePlayers()) do
		if p:hasShownRole() then
			local r = p:getRole()
			if r == "lord" or r == "loyalist" or r == "heir" then ls = ls + 10
			elseif r == "rebel" or r == "tyrant" then rs = rs + 10 end
		end
	end
	return ls, rs
end

local function stzc_commonerSideHp(room, lead)
	local leadHp, lagHp = 0, 0
	for _,p in sgs.qlist(room:getAlivePlayers()) do
		local side = stzc_commonerSide(room, p)
		if side == lead then leadHp = leadHp + p:getHp()
		elseif side then lagHp = lagHp + p:getHp() end
	end
	return leadHp, lagHp
end

-- 风向：仅当 gameProcess 一边倒且明置身份/击杀流向与之一致时才跟风，冲突则退回低调
local function stzc_commonerWind(room, process)
	if not process or process == "neutral" or process == "dilemma" then return nil end
	local diff = sgs.gameProcess(true) or 0
	if math.abs(diff) < COMMONER_BANDWAGON_DIFF then return nil end
	local ls, rs = stzc_commonerSideScores(room)
	if diff > 0 then return ls >= rs and "loyalist" or nil end
	return rs >= ls and "rebel" or nil
end

-- 威胁度：实际仇恨 + 潜在威胁（攻击范围、意图内值、领先方倾向）
sgs.commonerThreat = function(self, to, hate)
	local potential = 0
	if to:inMyAttackRange(self.player) then potential = potential + 1.5 end
	local rv = sgs.roleValue[to:objectName()]
	if rv and rv.renegade then
		potential = potential + math.min(math.max(rv.renegade, 0), 40) * 0.04
	end
	local side = stzc_commonerSide(self.room, to)
	local process = sgs.gameProcess()
	if side and process then
		if (side == "loyalist" and process:contains("loyal"))
			or (side == "rebel" and process:contains("rebel")) then
			potential = potential + 1
		end
	end
	return 0.08 * (hate or 0) + potential
end

sgs.commonerObjectiveLevel = function(self, to, process)
	if not to or to == self.player then return -3 end
	local me = self.player:objectName()
	local tn = to:objectName()
	local hate = (sgs.ai_commoner_hate[me] and sgs.ai_commoner_hate[me][tn]) or 0
	local threat = sgs.commonerThreat(self, to, hate)
	local level = 0
	if hate >= COMMONER_HATE_THRESHOLD then level = level + 1 end
	if threat >= 2.5 then level = level + 0.5 end

	local wind = stzc_commonerWind(self.room, process)
	local side = stzc_commonerSide(self.room, to)
	if wind and side and side ~= wind then
		-- 落后方上调目标优先级；领先方一律保持 0（不进 friends，避免误救误送）
		level = level + 1
		if self.room:getAlivePlayers():length() <= 3 then
			local diff = sgs.gameProcess(true) or 0
			local leadHp, lagHp = stzc_commonerSideHp(self.room, wind)
			if math.abs(diff) >= COMMONER_ENDGAME_DIFF
				and leadHp - lagHp >= COMMONER_ENDGAME_HP_GAP then
				level = level + 2
			end
		end
	end
	if self.player:getHp() <= 2 then level = level * 0.5 end
	if level > 4 then level = 4 end
	return level
end

----------------------------------------------------------------------
-- 蜀将（sitianzicheng_shu）基础 AI
----------------------------------------------------------------------

-- 观星：收益稳定，默认发动
sgs.ai_skill_invoke.stzc_zlp_guanxing = function(self, data)
	return true
end

-- 铁骑：只对敌方目标发动（data 为 CardUseStruct）
sgs.ai_skill_invoke.stzc_zlp_tieji = function(self, data)
	local use = data:toCardUse()
	if not use.to or use.to:isEmpty() then return false end
	return self:isEnemy(use.to:first())
end

-- 烈弓：只对敌方目标发动
sgs.ai_skill_invoke.stzc_zlp_liegong = function(self, data)
	local use = data:toCardUse()
	if not use.to or use.to:isEmpty() then return false end
	return self:isEnemy(use.to:first())
end

-- 救主：只救队友
sgs.ai_skill_invoke.stzc_zlp_jiuzhu = function(self, data)
	local dying = data:toDying()
	return dying.who and self:isFriend(dying.who)
end

-- 再起：受伤才可发动，默认发动
sgs.ai_skill_invoke.stzc_zlp_zaiqi = function(self, data)
	return self.player:isWounded()
end

-- 生息：免费摸牌
sgs.ai_skill_invoke.stzc_zlp_shengxi = function(self, data)
	return true
end

-- 守成：只补队友
sgs.ai_skill_invoke.stzc_zlp_shoucheng = function(self, data)
	local move = data:toMoveOneTime()
	return move.from and self:isFriend(move.from)
end

-- 蒺藜 / 甚贤：免费摸牌
sgs.ai_skill_invoke.stzc_zlp_jili = function(self, data)
	return true
end
sgs.ai_skill_invoke.stzc_zlp_shenxian = function(self, data)
	return true
end

-- 当先：额外出牌阶段
sgs.ai_skill_invoke.stzc_zlp_dangxian = function(self, data)
	return true
end

-- 伏枥：濒死自保
sgs.ai_skill_invoke.stzc_zlp_fuli = function(self, data)
	return true
end

-- 放权：手牌充裕且场上存在队友时让渡回合
sgs.ai_skill_invoke.stzc_zlp_fangquan = function(self, data)
	if self.player:isKongcheng() then return false end
	local hasFriend = false
	for _, p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
		if self:isFriend(p) and not p:hasSkill("stzc_zlp_fangquan") then
			hasFriend = true
			break
		end
	end
	return hasFriend and self.player:getHandcardNum() >= self.player:getHp()
end

-- 放权目标：选状态最差（体力+手牌最少）的队友
sgs.ai_skill_playerchosen.stzc_zlp_fangquan = function(self, targets)
	targets = sgs.QList2Table(targets)
	local friends = {}
	for _, p in ipairs(targets) do
		if self:isFriend(p) then table.insert(friends, p) end
	end
	if #friends == 0 then return targets[1] end
	table.sort(friends, function(a, b)
		return a:getHp() + a:getHandcardNum() < b:getHp() + b:getHandcardNum()
	end)
	return friends[#friends]
end

-- 陷嗣弃牌目标：优先牌最多的敌人
sgs.ai_skill_playerchosen.stzc_zlp_xiansi = function(self, targets)
	targets = sgs.QList2Table(targets)
	local best, bestValue = nil, -1
	for _, p in ipairs(targets) do
		if self:isEnemy(p) then
			local v = p:getCards("he"):length()
			if v > bestValue then
				best, bestValue = p, v
			end
		end
	end
	if best then return best end
	return targets[1]
end

-- 拼点钩子：发起拼点时出最大点数牌。挟天子 AI 仅在手里有大牌（>=9）时才选拼点，
-- 舌战是主动拼点，均应出大牌；同时消除 smart-ai askForPindian 的 "not found!!" 警告
sgs.ai_skill_pindian.stzc_xietianzi = function(minusecard, self, requestor, maxcard, mincard)
	return maxcard
end

sgs.ai_skill_pindian.stzc_shezhan = function(minusecard, self, requestor, maxcard, mincard)
	return maxcard
end
