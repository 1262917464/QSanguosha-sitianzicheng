-- 司天紫成·注略篇 AI
-- 依据：extensions/sitianzicheng.lua、sitianzichengwu.lua、sitianzichengshu.lua、
--       sitianzichengshen.lua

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

----------------------------------------------------------------------
-- 原创手牌 / 原创装备 AI
-- 设计与数值依据：司天紫成mod_docs/原创手牌AI设计.md
-- 数值为建议初值，待 8 人局实测校准
----------------------------------------------------------------------

-- 从 askForChoice 的 data 里取回玩家（牌代码用 to_data(player) 传入）
local function stzc_playerFromData(self, data)
	if not data then return nil end
	local ok, p = pcall(function() return data:toPlayer() end)
	if ok and p then return p end
	local ok2, s = pcall(function() return data:toString() end)
	if ok2 and s and s ~= "" then
		return self.room:findPlayerByObjectName(s)
	end
	return nil
end

local function stzc_hasAnyEquipArea(p)
	for i = 0, 4 do
		if p:hasEquipArea(i) then return true end
	end
	return false
end

local function stzc_isNegativeEquip(p, card)
	local n = card:objectName()
	if n == "stzc_zheji" or n == "stzc_numa" then return true end
	if n == "stzc_nvzhuang" and p:isMale() then return true end
	return false
end

----------------------------------------------------------------------
-- 出牌价值（引擎 getUseValue 对非 SkillCard 只认类名，必须按类名注册）
----------------------------------------------------------------------

sgs.ai_use_value.StzcShezhan = 3.7      -- 舌战：对标决斗 3.7
sgs.ai_use_priority.StzcShezhan = 2.9
sgs.ai_use_value.StzcShuiyan = 3.8      -- 水淹七军：对标 AOE 3.8
sgs.ai_use_priority.StzcShuiyan = 3.5
sgs.ai_use_value.StzcZhancao = 5.0      -- 斩草除根：略低于过拆 5.6
sgs.ai_use_priority.StzcZhancao = 5.0
sgs.ai_use_value.StzcXietianzi = 5.5    -- 挟天子：控制向，低优先
sgs.ai_use_priority.StzcXietianzi = 1.0
sgs.ai_use_value.StzcGuagu = 4.5        -- 刮骨疗毒：支援向
sgs.ai_use_priority.StzcGuagu = 1.5
sgs.ai_use_value.StzcGuruo = 4.0        -- 固若金汤：防御向
sgs.ai_use_priority.StzcGuruo = 1.2
-- 反客为主 available=false，只能响应触发，不注册出牌价值
-- 【梨】class_name=Peach，直接继承桃的价值（6 / 0.9），出牌阶段因 available 不会被浪费

----------------------------------------------------------------------
-- 锦囊牌目标选择
----------------------------------------------------------------------

-- 舌战：只指向敌人，优先手牌最少的（拼点胜率高）
function SmartAI:useCardStzcShezhan(card, use)
	local candidates = {}
	for _, p in ipairs(self.enemies) do
		if p:isAlive() and p:getHandcardNum() > 0
			and self.player:canPindian(p)
			and not self.player:isProhibited(p, card) then
			table.insert(candidates, p)
		end
	end
	if #candidates == 0 then return end
	table.sort(candidates, function(a, b)
		return a:getHandcardNum() < b:getHandcardNum()
	end)
	use.card = card
	use.to:append(candidates[1])
end

-- 水淹七军：AOE，敌方收益减友方损失，>0 才出
function SmartAI:useCardStzcShuiyan(card, use)
	local value = 0
	for _, p in ipairs(self.enemies) do
		if p:isAlive() then
			if p:getEquips():length() > 0 then value = value + 1 end
			if p:getHp() <= 1 then value = value + 1 end
		end
	end
	for _, p in ipairs(self.friends_noself) do
		if p:isAlive() then
			if p:getEquips():length() > 0 then value = value - 1 end
			if p:getHp() <= 1 then value = value - 1.5 end
		end
	end
	if value > 0 then
		use.card = card
	end
end

-- 挟天子：指向敌人，优先敌方主公，其次仇恨最高；无主公且场上无玉玺时不浪费
function SmartAI:useCardStzcXietianzi(card, use)
	local lord = self.room:getLord()
	local hasYuxi = false
	if lord then
		for _, p in sgs.qlist(self.room:getAlivePlayers()) do
			if p:hasTreasure("stzc_yuxi") then hasYuxi = true end
		end
		if not lord:isAlive() then lord = nil end
	end
	if not lord and not hasYuxi then return end
	local candidates = {}
	for _, p in ipairs(self.enemies) do
		if p:isAlive() and not self.player:isProhibited(p, card) then
			table.insert(candidates, p)
		end
	end
	if #candidates == 0 then return end
	table.sort(candidates, function(a, b)
		local la = a:isLord() and 1 or 0
		local lb = b:isLord() and 1 or 0
		if la ~= lb then return la > lb end
		return (self:objectiveLevel(a) or 0) > (self:objectiveLevel(b) or 0)
	end)
	use.card = card
	use.to:append(candidates[1])
end

-- 与主公拼点：手里有大点数（>=9）才拼
sgs.ai_skill_choice.stzc_xietianzi = function(self, choices, data)
	local opts = choices:split("+")
	if not table.contains(opts, "stzc_xietianzi_pindian") then return "cancel" end
	local maxPoint = 0
	for _, c in sgs.qlist(self.player:getHandcards()) do
		if c:getNumber() > maxPoint then maxPoint = c:getNumber() end
	end
	if maxPoint >= 9 then return "stzc_xietianzi_pindian" end
	return "cancel"
end

-- 拼点钩子：发起拼点时出最大点数牌。挟天子 AI 仅在手里有大牌（>=9）时才选拼点，
-- 舌战是主动拼点，均应出大牌；同时消除 smart-ai askForPindian 的 "not found!!" 警告
sgs.ai_skill_pindian.stzc_xietianzi = function(minusecard, self, requestor, maxcard, mincard)
	return maxcard
end

sgs.ai_skill_pindian.stzc_shezhan = function(minusecard, self, requestor, maxcard, mincard)
	return maxcard
end

-- 斩草除根：距离 1 的敌人，威胁优先（有武器 > 装备多 > 仇恨高）
function SmartAI:useCardStzcZhancao(card, use)
	local candidates = {}
	for _, p in ipairs(self.enemies) do
		if p:isAlive() and self.player:distanceTo(p) == 1
			and stzc_hasAnyEquipArea(p)
			and not self.player:isProhibited(p, card) then
			table.insert(candidates, p)
		end
	end
	if #candidates == 0 then return end
	table.sort(candidates, function(a, b)
		local wa = a:getWeapon() and 1 or 0
		local wb = b:getWeapon() and 1 or 0
		if wa ~= wb then return wa > wb end
		local ea = a:getEquips():length()
		local eb = b:getEquips():length()
		if ea ~= eb then return ea > eb end
		return (self:objectiveLevel(a) or 0) > (self:objectiveLevel(b) or 0)
	end)
	use.card = card
	use.to:append(candidates[1])
end

-- 废除哪个装备栏：按目标身上的牌选最有威胁的（data 为目标，牌代码已传入）
sgs.ai_skill_choice.stzc_zhancao = function(self, choices, data)
	local opts = choices:split("+")
	local function pick(area)
		local key = "stzc_equip_area_" .. area
		if table.contains(opts, key) then return key end
		return nil
	end
	local to = stzc_playerFromData(self, data)
	if to then
		local order = {}
		if to:getWeapon() then order[#order + 1] = 0 end
		if to:getOffensiveHorse() then order[#order + 1] = 3 end
		if to:getArmor() then order[#order + 1] = 1 end
		if to:getTreasure() then order[#order + 1] = 4 end
		if to:getDefensiveHorse() then order[#order + 1] = 2 end
		for _, area in ipairs(order) do
			local key = pick(area)
			if key then return key end
		end
	end
	-- 目标身上没牌（或读不到目标）：优先武器栏
	for _, area in ipairs({ 0, 1, 2, 3, 4 }) do
		local key = pick(area)
		if key then return key end
	end
	return opts[1]
end

-- 刮骨疗毒：指向受伤 / 翻面 / 横置 / 判定区有负面牌 / 有负面装备的队友（含自己）
local function stzc_guaguTargetOk(p)
	if p:isWounded() then return true end
	if (not p:faceUp()) or p:isChained() then return true end
	for _, c in sgs.qlist(p:getJudgingArea()) do
		if c:isKindOf("DelayedTrick") then return true end
	end
	for _, c in sgs.qlist(p:getEquips()) do
		if stzc_isNegativeEquip(p, c) then return true end
		if c:objectName() == "silver_lion" then return true end
	end
	return false
end

function SmartAI:useCardStzcGuagu(card, use)
	local candidates = { self.player }
	for _, p in ipairs(self.friends_noself) do
		table.insert(candidates, p)
	end
	local ok = {}
	for _, p in ipairs(candidates) do
		if p:isAlive() and not self.player:isProhibited(p, card)
			and stzc_guaguTargetOk(p) then
			table.insert(ok, p)
		end
	end
	if #ok == 0 then return end
	-- 优先翻面/横置的（重置收益大），其次最残血的
	table.sort(ok, function(a, b)
		local na = ((not a:faceUp()) or a:isChained()) and 1 or 0
		local nb = ((not b:faceUp()) or b:isChained()) and 1 or 0
		if na ~= nb then return na > nb end
		return a:getHp() < b:getHp()
	end)
	use.card = card
	use.to:append(ok[1])
end

-- 刮骨疗毒目标二选一：残血回血，异常/负面判定重置
sgs.ai_skill_choice.stzc_guagu = function(self, choices, data)
	local opts = choices:split("+")
	local p = self.player
	local hasNegativeJudge = false
	for _, c in sgs.qlist(p:getJudgingArea()) do
		if c:isKindOf("DelayedTrick") then hasNegativeJudge = true end
	end
	if (p:getHp() <= 2 or p:getLostHp() >= 2)
		and table.contains(opts, "stzc_guagu_heal") then
		return "stzc_guagu_heal"
	end
	if ((not p:faceUp()) or p:isChained() or hasNegativeJudge)
		and table.contains(opts, "stzc_guagu_reset") then
		return "stzc_guagu_reset"
	end
	if table.contains(opts, "stzc_guagu_heal") then return "stzc_guagu_heal" end
	return "stzc_guagu_reset"
end

-- 固若金汤：优先有已废除装备栏的队友（恢复），否则最残血的队友/自己（护盾）
function SmartAI:useCardStzcGuruo(card, use)
	local candidates = { self.player }
	for _, p in ipairs(self.friends_noself) do
		table.insert(candidates, p)
	end
	local withDisabled, wounded = {}, {}
	for _, p in ipairs(candidates) do
		if p:isAlive() and not self.player:isProhibited(p, card) then
			local disabled = false
			for i = 0, 4 do
				if not p:hasEquipArea(i) then disabled = true end
			end
			if disabled then table.insert(withDisabled, p)
			elseif p:isWounded() then table.insert(wounded, p) end
		end
	end
	local target
	if #withDisabled > 0 then
		table.sort(withDisabled, function(a, b) return a:getHp() < b:getHp() end)
		target = withDisabled[1]
	elseif #wounded > 0 then
		table.sort(wounded, function(a, b) return a:getHp() < b:getHp() end)
		target = wounded[1]
	else
		target = self.player
	end
	use.card = card
	use.to:append(target)
end

-- 恢复哪个已废除的装备栏：武器 > 防具 > 宝物 > 进攻坐骑 > 防御坐骑
sgs.ai_skill_choice.stzc_guruo = function(self, choices, data)
	local opts = choices:split("+")
	for _, area in ipairs({ 0, 1, 4, 3, 2 }) do
		local key = "stzc_equip_area_" .. area
		if table.contains(opts, key) then return key end
	end
	return opts[1]
end

-- 水淹七军目标二选一：没几件好装备或快死就弃装备，否则掉血
sgs.ai_skill_choice.stzc_shuiyan = function(self, choices, data)
	local opts = choices:split("+")
	local p = self.player
	local valuable = 0
	for _, c in sgs.qlist(p:getEquips()) do
		if not stzc_isNegativeEquip(p, c) then
			valuable = valuable + 1
		end
	end
	if (valuable <= 1 or p:getHp() <= 1)
		and table.contains(opts, "stzc_shuiyan_discard") then
		return "stzc_shuiyan_discard"
	end
	if table.contains(opts, "stzc_shuiyan_losehp") then return "stzc_shuiyan_losehp" end
	return "stzc_shuiyan_discard"
end

-- 反客为主：回调拿不到牌与目标（已知局限），按原使用者立场决定——
-- 原使用者是友方就不换，否则换向让其自食其果
sgs.ai_skill_choice.stzc_fanke = function(self, choices, data)
	local opts = choices:split("+")
	if not table.contains(opts, "stzc_fanke_use") then return "cancel" end
	local from = stzc_playerFromData(self, data)
	if not from or from == self.player then return "cancel" end
	if self:isFriend(from) then return "cancel" end
	return "stzc_fanke_use"
end

----------------------------------------------------------------------
-- 基本牌 / 触发类
----------------------------------------------------------------------

-- 幻杀：AI 是攻击者。目标为敌人、伤害非致命、目标牌数>=2 才"防伤害改弃两张牌"
sgs.ai_skill_invoke.stzc_huan_slash_skill = function(self, data)
	local damage = data:toDamage()
	local to = damage.to
	if not to or not to:isAlive() then return false end
	if not self:isEnemy(to) then return false end
	if damage.damage >= to:getHp() then return false end
	if to:getCardCount(true, true) < 2 then return false end
	return true
end

-- 草闪：获得被响应的牌；毒 / Shit 不拿
sgs.ai_skill_invoke.stzc_cao_jink_skill = function(self, data)
	local card = nil
	local ok, effect = pcall(function() return data:toCardEffect() end)
	if ok and effect and effect.card then card = effect.card end
	if not card then
		local ok2, resp = pcall(function() return data:toCardResponse() end)
		if ok2 and resp and resp.m_toCard then card = resp.m_toCard end
	end
	if not card then
		local ok3, use = pcall(function() return data:toCardUse() end)
		if ok3 and use and use.whocard then card = use.whocard end
	end
	if not card then return false end
	if card:isKindOf("Poison") or card:isKindOf("Shit") then return false end
	return true
end

----------------------------------------------------------------------
-- 装备
----------------------------------------------------------------------

-- 护心镜：牌代码已先判定"致命伤"才询问，无条件防死
sgs.ai_skill_invoke.stzc_huxinjing = function(self, data)
	return true
end

-- 银月枪：手里有杀且攻击范围内有敌人才发动（范围内血最少的敌人）
sgs.ai_skill_invoke.stzc_yinyueqiang = function(self, data)
	if self:getCardsNum("Slash") < 1 then return false end
	for _, p in ipairs(self.enemies) do
		if p:isAlive() and self.player:distanceTo(p) <= self.player:getAttackRange() then
			return true
		end
	end
	return false
end

sgs.ai_skill_playerchosen.stzc_yinyueqiang = function(self, targets)
	local best, bestHp = nil, 99
	for _, p in ipairs(sgs.QList2Table(targets)) do
		if p:isAlive() and self:isEnemy(p)
			and self.player:distanceTo(p) <= self.player:getAttackRange() then
			local hp = p:getHp()
			if hp < bestHp then best, bestHp = p, hp end
		end
	end
	return best
end

-- 倚天剑：残血（<=2 或已损>=2）回血，否则打 1
sgs.ai_skill_choice.stzc_yitianjian = function(self, choices, data)
	local opts = choices:split("+")
	local wantHeal = self.player:getHp() <= 2 or self.player:getLostHp() >= 2
	if wantHeal and table.contains(opts, "stzc_yitian_heal") then
		return "stzc_yitian_heal"
	end
	if table.contains(opts, "stzc_yitian_damage") then return "stzc_yitian_damage" end
	return "stzc_yitian_heal"
end

-- 倚天剑打 1：原目标距离 1 内血最少的敌人
sgs.ai_skill_playerchosen.stzc_yitianjian = function(self, targets)
	local best, bestHp = nil, 99
	for _, p in ipairs(sgs.QList2Table(targets)) do
		if p:isAlive() and self:isEnemy(p) then
			local hp = p:getHp()
			if hp < bestHp then best, bestHp = p, hp end
		end
	end
	return best
end

-- 负面装备：AI 不主动装（驽马=全场距离视为1、折戟=范围0废武器、女装=男性被杀+1伤）
sgs.ai_poison_card.stzc_numa = true
sgs.ai_poison_card.stzc_zheji = true
sgs.ai_poison_card.stzc_nvzhuang = true

-- 拦下引擎通用装备逻辑对这三张的误装
local stzc_badEquip = { stzc_numa = true, stzc_zheji = true, stzc_nvzhuang = true }
local stzc_baseUseEquipCard = SmartAI.useEquipCard
function SmartAI:useEquipCard(card, use)
	stzc_baseUseEquipCard(self, card, use)
	if use.card == card and stzc_badEquip[card:objectName()] then
		use.card = nil
	end
end

----------------------------------------------------------------------
-- 神将（sitianzicheng_shen）基础 AI
----------------------------------------------------------------------

-- 魅魂：指定一名敌人（要牌或看牌拆牌都赚），优先牌多的
sgs.ai_skill_playerchosen.stzc_zlp_meihun = function(self, targets)
	local best, bestValue = nil, -1
	for _, p in ipairs(sgs.QList2Table(targets)) do
		if p:isAlive() and self:isEnemy(p) then
			local v = p:getHandcardNum() + p:getEquips():length()
			if v > bestValue then best, bestValue = p, v end
		end
	end
	return best
end

-- 极略·集智：忍富余或手牌溢出时发动；无中生有必发动
sgs.ai_skill_invoke.stzc_zlp_jilve_jizhi = function(self, data)
	local n = self.player:getMark("&bear")
	local card = data:toCardResponse().m_card
	card = card or data:toCardUse().card
	if card and card:isKindOf("ExNihilo") then return true end
	return n > 2 or self:getOverflow() > 0
end

-- 极略·鬼才：需要改判且有可换的牌
sgs.ai_skill_invoke.stzc_zlp_jilve_guicai = function(self, data)
	local judge = data:toJudge()
	if not self:needRetrial(judge) then return false end
	return self:getRetrialCardId(sgs.QList2Table(self.player:getHandcards()), judge) ~= -1
end

-- 极略·放逐：能选出合适目标才发动（借用官方放逐的目标选择）
sgs.ai_skill_invoke.stzc_zlp_jilve_fangzhu = function(self, data)
	local hook = sgs.ai_skill_playerchosen.fangzhu
	if type(hook) ~= "function" then return self.player:getMark("&bear") > 2 end
	return hook(self, self.room:getOtherPlayers(self.player)) ~= nil
end

-- 极略（出牌阶段）：完杀优先（有残血且能杀到的敌人），否则手牌溢出时制衡
sgs.ai_skill_choice.stzc_zlp_jilve = function(self, choices, data)
	local opts = choices:split("+")
	if table.contains(opts, "wansha") then
		for _, enemy in ipairs(self.enemies) do
			if enemy:isAlive() and self.player:canSlash(enemy) and self:isWeak(enemy)
				and self:damageMinusHp(enemy, 1) > 0 and #self.enemies > 1 then
				return "wansha"
			end
		end
	end
	if table.contains(opts, "stzc_zlp_zhiheng") then return "stzc_zlp_zhiheng" end
	return "cancel"
end

-- 极略按钮：按当前可选分支决定是否点开
local stzc_jilve_skill = {}
stzc_jilve_skill.name = "stzc_zlp_jilve"
table.insert(sgs.ai_skills, stzc_jilve_skill)
stzc_jilve_skill.getTurnUseCard = function(self)
	if self.player:getMark("&bear") < 1 then return nil end
	if not self.player:hasFlag("stzc_zlp_jilve_wansha")
		and not self.player:hasSkill("wansha") then
		for _, enemy in ipairs(self.enemies) do
			if self.player:canSlash(enemy) and self:isWeak(enemy)
				and self:damageMinusHp(enemy, 1) > 0 and #self.enemies > 1 then
				sgs.ai_use_priority.stzc_zlp_jilveCard = 8
				return sgs.Card_Parse("@stzc_zlp_jilveCard=.")
			end
		end
	end
	if not self.player:hasFlag("stzc_zlp_jilve_zhiheng")
		and self.player:usedTimes("#stzc_zlp_zhihengCard") < 1
		and sgs.Sanguosha:getViewAsSkill("stzc_zlp_zhiheng")
		and self:getOverflow() > 0 then
		return sgs.Card_Parse("@stzc_zlp_jilveCard=.")
	end
	return nil
end

sgs.ai_skill_use_func["#stzc_zlp_jilveCard"] = function(card, use, self)
	use.card = card
end

-- 极略·制衡（响应式）：按价值从低到低弃至多 X 张（X 为势力数），不弃桃和无懈
sgs.ai_skill_use["@@stzc_zlp_zhiheng"] = function(self, prompt)
	local card = sgs.Card_Parse("@stzc_zlp_zhihengCard=.")
	local dummy_use = dummy()
	self:useSkillCard(card, dummy_use)
	if dummy_use.card then return dummy_use.card:toString() end
	return "."
end

sgs.ai_skill_use_func["#stzc_zlp_zhihengCard"] = function(card, use, self)
	local maxn = 0
	local seen = {}
	for _, p in sgs.qlist(self.player:getAliveSiblings(true)) do
		if not seen[p:getKingdom()] then
			seen[p:getKingdom()] = true
			maxn = maxn + 1
		end
	end
	local n = self:getOverflow()
	if n < 1 then n = 1 end
	if n > maxn then n = maxn end
	local hand = sgs.QList2Table(self.player:getHandcards())
	self:sortByUseValue(hand, true)
	local ids = {}
	for _, c in ipairs(hand) do
		if #ids >= n then break end
		if not c:isKindOf("Peach") and not c:isKindOf("Nullification") then
			table.insert(ids, c:getEffectiveId())
		end
	end
	if #ids == 0 then return end
	use.card = sgs.Card_Parse("@stzc_zlp_zhihengCard=" .. table.concat(ids, "+"))
end

-- 惑心：手里同花色手牌不少于 2 张（且总手牌 >= 3）时，对两名敌人使用
local stzc_huoxin_skill = {}
stzc_huoxin_skill.name = "stzc_zlp_huoxin"
table.insert(sgs.ai_skills, stzc_huoxin_skill)
stzc_huoxin_skill.getTurnUseCard = function(self)
	if self.player:usedTimes("#stzc_zlp_huoxinCard") >= 1 then return nil end
	if self.player:getHandcardNum() < 3 then return nil end
	local count = {}
	for _, c in sgs.qlist(self.player:getHandcards()) do
		local s = c:getSuitString()
		count[s] = (count[s] or 0) + 1
	end
	local bestSuit = nil
	for s, n in pairs(count) do
		if n >= 2 and (not bestSuit or n > count[bestSuit]) then bestSuit = s end
	end
	if not bestSuit then return nil end
	local ids = {}
	for _, c in sgs.qlist(self.player:getHandcards()) do
		if c:getSuitString() == bestSuit and #ids < 2 then
			table.insert(ids, c:getEffectiveId())
		end
	end
	if #ids < 2 then return nil end
	return sgs.Card_Parse("@stzc_zlp_huoxinCard=" .. table.concat(ids, "+"))
end

sgs.ai_skill_use_func["#stzc_zlp_huoxinCard"] = function(card, use, self)
	local enemies = {}
	for _, e in ipairs(self.enemies) do
		if e:isAlive() and not e:isKongcheng() then table.insert(enemies, e) end
	end
	if #enemies < 2 then return end
	table.sort(enemies, function(a, b)
		return a:getHandcardNum() < b:getHandcardNum()
	end)
	use.card = card
	use.to:append(enemies[1])
	use.to:append(enemies[2])
end

-- 惑心拼点：出大牌（减少没赢的概率）
sgs.ai_skill_pindian.stzc_zlp_huoxin = function(minusecard, self, requestor, maxcard, mincard)
	return maxcard
end
