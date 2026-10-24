
sgs.ai_skill_choice.mtwenqi = function(self,choices,data)
	local items = choices:split("+")
	if not self.player:faceUp()
	then return items[2] end
	local to = data:toPlayer()
	local suits = {}
	for c,id in sgs.list(to:getPile("yhjyye"))do
		c = sgs.Sanguosha:getCard(id)
		if not table.contains(suits,c:getSuit())
		then table.insert(suits,c:getSuit()) end
	end
	suits = 4-#suits
	if to:objectName()==self.player:objectName()
	and suits>1 then return items[2] end
	if suits<2 then return items[1] end
end

sgs.ai_guhuo_card.mtzhihe = function(self,cname,class_name)
	local cs = sgs.IntList()
	local suits = {}
	for _,id in sgs.list(self.player:getPile("yhjyye"))do
		local c = sgs.Sanguosha:getCard(id)
		if not table.contains(suits,c:getSuit())
		then table.insert(suits,c:getSuit()) end
	end
	suits = 4-#suits
	if suits<1 then suits = 1 end
	for _,h in sgs.list(self:sortByKeepValue(self.player:getCards("h"),nil,"l"))do
		if cs:length()<1 or h:getSuit()==sgs.Sanguosha:getCard(cs:at(0)):getSuit()
		then cs:append(h:getEffectiveId()) end
		if cs:length()>=suits then
			local d = dummyCard(cname)
			d:setSkillName("mtzhihe")
			d:addSubcards(cs)
			return d:toString()
		end
	end
end

sgs.ai_fill_skill.mtzhihe = function(self)
    local cards = {}
	local suits = {}
	for c,id in sgs.list(self.player:getPile("yhjyye"))do
		c = sgs.Sanguosha:getCard(id)
		if not table.contains(suits,c:getSuit())
		then table.insert(suits,c:getSuit()) end
		if c:isKindOf("BasicCard") or c:isNDTrick()
		then table.insert(cards,c) end
	end
	if #cards<1 then return end
	suits = 4-#suits
	local cs = sgs.IntList()
	if suits<1 then suits = 1 end
	for d,h in sgs.list(self:sortByKeepValue(self.player:getCards("h"),nil,"l"))do
		if cs:length()<1 or h:getSuit()==sgs.Sanguosha:getCard(cs:at(0)):getSuit()
		then cs:append(h:getEffectiveId()) end
		if cs:length()>=suits then break end
	end
	if cs:length()<suits then return end
	suits = {}
	for d,c in sgs.list(cards)do
		d = dummyCard(c:objectName())
		d:setSkillName("mtzhihe")
		d:addSubcards(cs)
		local dc = self:aiUseCard(d)
		if dc.card
		then
			if dc.to:length()<1 and d:canRecast()
			then continue end
			return d
		end
	end
end

sgs.ai_skill_use["@@mtjiye"] = function(self,prompt)
    local cs = self.player:getCards("he")
    cs = self:sortByUseValue(cs)
    local tocs = {}
	local yhjyye = self.player:getPile("yhjyye")
	for can,c in sgs.list(self:poisonCards("e"))do
    	if #tocs<#cs/2
		then
			for d,id in sgs.list(yhjyye)do
				d = sgs.Sanguosha:getCard(id)
				if d:getSuit()==c:getSuit()
				then can = false break end
			end
			for d,id in sgs.list(tocs)do
				d = sgs.Sanguosha:getCard(id)
				if d:getSuit()==c:getSuit()
				then can = false break end
			end
			if can
			then
				table.insert(tocs,c:getEffectiveId())
			end
		end
	end
	for can,c in sgs.list(cs)do
    	if #tocs<#cs/2
		and (c:isKindOf("BasicCard") or c:isNDTrick())
		then
			for d,id in sgs.list(yhjyye)do
				d = sgs.Sanguosha:getCard(id)
				if d:getSuit()==c:getSuit()
				or d:objectName()==c:objectName()
				then can = false break end
			end
			for d,id in sgs.list(tocs)do
				d = sgs.Sanguosha:getCard(id)
				if d:getSuit()==c:getSuit()
				or d:objectName()==c:objectName()
				then can = false break end
			end
			if can
			then
				table.insert(tocs,c:getEffectiveId())
			end
		end
	end
	if #tocs>0
	then
    	return "@MTJiyeCard="..table.concat(tocs,"+")
	end
end

sgs.ai_skill_cardask["@mtlunhuan-discard"] = function(self,data,pattern,prompt)
	local record = self.player:property("MTLunhuanSuits"):toString():split("+")
    local d = dummyCard()
	d:setSkillName("_mtlunhuan")
	local to = data:toPlayer()
	for _,c in sgs.list(self:sortByKeepValue(self.player:getCards("he")))do
		if table.contains(record,c:getSuitString())
		then
			d:addSubcard(c)
			table.removeOne(record,c:getSuitString())
		end
	end
    if d:subcardsLength()>=to:getHp()
	and d:subcardsLength()>=#record
	and d:subcardsLength()-to:getHp()<2
	and self:isEnemy(to) then return d:toString() end
	return "."
end

sgs.ai_skill_playerchosen.mtlunhuan = function(self,players)
	local destlist = self:sort(players,"hp")	
	for _,target in sgs.list(destlist)do
		if self:isEnemy(target)
		and target:getHandcardNum()>=target:getHp()
		then return target end
	end
	for _,target in sgs.list(destlist)do
		if not self:isFriend(target)
		and target:getHandcardNum()>=target:getHp()
		then return target end
	end
end

sgs.ai_skill_cardask["@mtguqu-discard4"] = function(self,data,pattern,prompt)
	return sgs.ai_skill_cardask["@mtguqu-discard1"](self,data,pattern,prompt)
end

sgs.ai_skill_cardask["@mtguqu-discard3"] = function(self,data,pattern,prompt)
	return sgs.ai_skill_cardask["@mtguqu-discard1"](self,data,pattern,prompt)
end

sgs.ai_skill_cardask["@mtguqu-discard2"] = function(self,data,pattern,prompt)
	return sgs.ai_skill_cardask["@mtguqu-discard1"](self,data,pattern,prompt)
end

sgs.ai_skill_cardask["@mtguqu-discard1"] = function(self,data,pattern,prompt)
	local record = self.player:property("MTGuquSuits"):toString():split("+")
    local d = dummyCard()
	d:setSkillName("_mtguqu")
	local cs = {}
	for _,c in sgs.list(self:sortByKeepValue(self.player:getCards("he")))do
		if table.contains(record,c:getSuitString())
		then
			local can = true
			for _,d in sgs.list(cs)do
				if d:getSuit()==c:getSuit()
				then can = false break end
			end
			if can
			then
				table.insert(cs,c)
				d:addSubcard(c)
			end
		end
	end
    if #cs<3 and #record==#cs then return d:toString() end
	return "."
end

sgs.ai_fill_skill.mtguzhao = function(self)
	return sgs.Card_Parse("@MTGuzhaoCard=.")
end

sgs.ai_skill_use_func["MTGuzhaoCard"] = function(card,use,self)
	local mc = self:getMaxCard()
	if not (mc and mc:getNumber()>9) then return end
	self:sort(self.enemies,"hp")
	for _,p in sgs.list(self.enemies)do
		if self.player:canPindian(p)
		then
			if use.to:length()<1
			then
				use.card = card
				use.to:append(p)
			else
				for _,to in sgs.list(use.to)do
					if p:isAdjacentTo(to)
					then use.to:append(p) break end
				end
			end
			if use.to:length()>2
			then return end
		end
	end
end

sgs.ai_use_value.MTGuzhaoCard = 5.4
sgs.ai_use_priority.MTGuzhaoCard = 3.8

sgs.ai_skill_invoke.mtjiawei = function(self,data)
	local str = data:toString():split(":")
	local to = BeMan(self.room,str[2])
	if to and self:isFriend(to)
	then
		return self.player:getHandcardNum()>to:getHandcardNum()
	end
end

sgs.ai_skill_playerchosen.mtjiawei = function(self,players)
	local destlist = self:sort(players,"hp")	
	for _,target in sgs.list(destlist)do
		if self:isFriend(target)
		and target:getHandcardNum()>self.player:getHandcardNum()
		then return target end
	end
end

sgs.ai_skill_playerchosen.mtfengshang = function(self,players)
	local destlist = self:sort(players,"hp")	
	for _,target in sgs.list(destlist)do
		if self:isFriend(target)
		and target:getHandcardNum()<=self.player:getHandcardNum()
		then return target end
	end
	for _,target in sgs.list(destlist)do
		if not self:isEnemy(target)
		and target:getHandcardNum()<=self.player:getHandcardNum()
		then return target end
	end
end

sgs.ai_skill_invoke.mtrenyu_jin = function(self,data)
	local use = self.player:getTag("MTRenyuData"):toCardUse()
    if self:isFriend(use.from)
	then return true
	elseif self:isWeak()
	and use.card:isDamageCard()
	then return true end
end

sgs.ai_skill_invoke.mtrenyu = function(self,data)
	local to = data:toPlayer()
    if self:isFriend(to)
	then
		return self:doDisCard(to,"e") or self:isWeak(to)
	end
end

sgs.ai_skill_playerchosen.mtfuzhan = function(self,players)
	local destlist = self:sort(players,"hp")
	local mc = self:getMaxCard()
	if not (mc and mc:getNumber()>9)
	then return end
	for _,to in sgs.list(destlist)do
		if self:isEnemy(to)
		then return to end
	end
	for _,to in sgs.list(destlist)do
		if not self:isFriend(to)
		then return to end
	end
end

sgs.ai_skill_cardask["@mtfeiren"] = function(self,data)
	local cards = self.player:getCards("h")
    cards = sgs.QList2Table(cards)
	self:sortByKeepValue(cards)
	local use = data:toCardUse()
   	for _,h in sgs.list(cards)do
   		if self:getUseValue(h)<self:getUseValue(use.card) and use.card:isAvailable(self.player)
		or use.card:subcardsLength()>1 then return h:getEffectiveId() end
	end
end

sgs.ai_view_as.mtfeiren = function(card,player,card_place,class_name)
	if card:isKindOf("EquipCard")
	and card_place~=sgs.Player_PlaceSpecial
	then
    	return("slash:mtfeiren[no_suit:0]="..card:getEffectiveId())
	end
end

sgs.ai_skill_use["@@mtrenyi2"] = function(self,prompt)
	local d = self.player:getMark("mtrenyi_id-Clear")-1
	d = sgs.Sanguosha:getCard(d)
    local c = dummyCard(d:objectName())
	c:setSkillName("_mtrenyi")
    local dummy = self:aiUseCard(c)
   	if dummy.card and dummy.to
   	then
      	local tos = {}
       	for _,p in sgs.list(dummy.to)do
       		table.insert(tos,p:objectName())
       	end
       	return c:toString().."->"..table.concat(tos,"+")
    end
end

sgs.ai_skill_invoke.mtrenyi = function(self,data)
    return true
end

sgs.ai_skill_askforag.mtrenyi = function(self,card_ids)
	for c,id in sgs.list(card_ids)do
		c = sgs.Sanguosha:getCard(id)
		c = dummyCard(c:objectName())
		if c and self:aiUseCard(c).card
		then return id end
	end
end

sgs.ai_skill_use["@@mtrenyi1"] = function(self,prompt)
    local cs = self.player:getCards("he")
    self:sortByUseValue(cs,true)
    local tocs = {}
	local n = self.player:getMark("mtrenyiShowNum-Clear")
	for _,c in sgs.list(cs)do
    	if #tocs<n
		then
			table.insert(tocs,c:getEffectiveId())
		end
	end
	cs = {}
	for _,p in sgs.list(self.friends_noself)do
		if #cs<n
		then
			table.insert(cs,p:objectName())
		end
	end
	for _,p in sgs.list(self.room:getOtherPlayers(self.player))do
		if #cs<n and not self:isEnemy(p) and #tocs<self.player:getCardCount()/2
		and not table.contains(cs,p:objectName())
		then table.insert(cs,p:objectName()) end
	end
	if #cs==#tocs
	and #tocs==n
	then
    	return "@MTRenyiCard="..table.concat(tocs,"+").."->"..table.concat(cs,"+")
	end
end

sgs.ai_skill_discard.mtdianpei = function(self,x,n)
	local cards = self.player:getCards("he")
	cards = sgs.QList2Table(cards)
	self:sortByKeepValue(cards)
	local to_cards = {}
   	for _,h in sgs.list(cards)do
   		if #to_cards<n
		then
         	table.insert(to_cards,h:getEffectiveId())
		end
	end
	local to = self.room:getCurrent()
	if #to_cards<#cards/2 and self:isEnemy(to)
	and to:getHp()<3 then return to_cards end
	return {}
end

sgs.ai_skill_playerchosen.mtdianpei = function(self,players)
	local destlist = self:sort(players,"card")	
	for _,target in sgs.list(destlist)do
		if self:isFriend(target)
		then return target end
	end
	for _,target in sgs.list(destlist)do
		if self:isEnemy(target)
		and self.player:getHandcardNum()<self.player:getHp()
		then return target end
	end
	for _,target in sgs.list(destlist)do
		if not self:isEnemy(target)
		then return target end
	end
end

sgs.ai_skill_choice.mtzhilie = function(self,choices,data)
	local items = choices:split("+")
	for d,c in sgs.list(items)do
		d = c:split("=")
		if c:startsWith("damage")
		and self:damageIsEffective(BeMan(self.room,d[3]),"N",self.player)
		then return c end
	end
	for d,c in sgs.list(items)do
		d = c:split("=")
		if c:startsWith("use")
		and self:hasTrickEffective(dummyCard(d[3]),BeMan(self.room,d[2]),self.player)
		then return c end
	end
	return items[1]
end

sgs.ai_fill_skill.mtzhilie = function(self)
	return sgs.Card_Parse("@MTZhilieCard=.")
end

sgs.ai_skill_use_func["MTZhilieCard"] = function(card,use,self)
	for _,p in sgs.list(self.enemies)do
		if p:getHandcardNum()>0
		and use.to
		then
			use.card = card
			use.to:append(p)
			return
		end
	end
end

sgs.ai_use_value.MTZhilieCard = 5.4
sgs.ai_use_priority.MTZhilieCard = 4.8

sgs.ai_skill_invoke.mtguanda = function(self,data)
    return true
end

sgs.ai_skill_invoke.mtweiqie = function(self,data)
    return true
end

sgs.ai_skill_use["@@mtweiqie"] = function(self,prompt)
    local cs = {}
    local tocs = {}
	for _,c in sgs.list(self.player:getTag("mtweiqieForAI"):toIntList())do
		table.insert(cs,sgs.Sanguosha:getCard(c))
	end
    self:sortByUseValue(cs)
	function Judge(a,b)
		if b==0 then return a
		else return Judge(b,a%b) end
	end
	for can,c in sgs.list(cs)do
		for _,d in sgs.list(tocs)do
			if Judge(c:getNumber(),d:getNumber())~=1
			then can = false break end
		end
    	if can
		then
			table.insert(tocs,c)
		end
	end
	cs = {}
	for _,c in sgs.list(tocs)do
		table.insert(cs,c:getEffectiveId())
	end
	if #cs>0
	then
    	return "@MTWeiqieCard="..table.concat(cs,"+")
	end
end

sgs.ai_skill_invoke.mtzhongyi = function(self,data)
	local str = data:toString():split(":")
	local to = BeMan(self.room,str[2])
	if to and str[1]=="draw"
	then
		return self:isFriend(to)
	end
	if to and str[1]=="current"
	then
		return not self:isFriend(to) or self:doDisCard(to,"e")
	end
end

sgs.ai_fill_skill.mtjieli = function(self)
    local cards = self.player:getCards("h")
	local cs = {}
	for _,h in sgs.list(self:sortByUseValue(cards,nil,"l"))do
		if #cs<1
		or h:getColor()==sgs.Sanguosha:getCard(cs[1]):getColor()
		then table.insert(cs,h:getEffectiveId()) end
	end
	if #cs<1 then return end
	return sgs.Card_Parse("@MTJieliCard="..table.concat(cs,"+"))
end

sgs.ai_skill_use_func["MTJieliCard"] = function(card,use,self)
	local d = dummyCard("duel")
	d:setSkillName("mtjieli")
	d:addSubcards(card:getSubcards())
	d = self:aiUseCard(d)
	if d.card
	and use.to
	then
		use.card = card
		use.to = d.to
	end
end

sgs.ai_use_value.MTJieliCard = 5.4
sgs.ai_use_priority.MTJieliCard = 2.8

sgs.ai_skill_choice.mtliaoshi = function(self,choices,data)
	local items = choices:split("+")
	return "recover"
end

sgs.ai_skill_playerchosen.mtnianchou = function(self,players)
	local destlist = sgs.QList2Table(players)
	self:sort(destlist,"card")
	for _,target in sgs.list(destlist)do
		if self:isEnemy(target)
		and self.player:distanceTo(target)>1
		then return target end
	end
	for _,target in sgs.list(destlist)do
		if not self:isFriend(target)
		then return target end
	end
end

sgs.ai_skill_cardchosen.mtxianzheng = function(self,who,flags,method)
	return self.mtxianzheng_cid
end

sgs.ai_skill_playerchosen.mtxianzheng_to = function(self,players)
    return self.mtxianzheng_to
end

sgs.ai_skill_playerchosen.mtxianzheng_from = function(self,players)
    return sgs.QList2Table(players)[1]
end

sgs.ai_skill_invoke.mtxianzheng = function(self,data)
	local to = BeMan(self.room,data:toString():split(":")[2])
	self.mtxianzheng_cid = nil
	self.mtxianzheng_to = nil
	if to
	then
		local p,c = self:card_for_qiaobian(to)
		if p and c
		then
			self.mtxianzheng_to = p
			self.mtxianzheng_cid = c:getEffectiveId()
			return true
		end
	end
end

sgs.ai_skill_use["@@mtxianzheng"] = function(self,prompt)
	local cards = self:addHandPile("he")
	cards = self:sortByKeepValue(cards,nil,"l")
    local c = dummyCard()
	c:setSkillName("mtxianzheng")
	c:addSubcard(cards[1])
    local dummy = self:aiUseCard(c)
   	if dummy.card
   	and dummy.to
   	then
      	local tos = {}
       	for _,p in sgs.list(dummy.to)do
       		table.insert(tos,p:objectName())
       	end
       	return c:toString().."->"..table.concat(tos,"+")
    end
end

sgs.ai_skill_playerchosen.mttongyi = function(self,players)
    return self.mttongyi_to
end

sgs.ai_skill_choice.mtliaoshi = function(self,choices,data)
	local items = choices:split("+")
	self.mttongyi_to = nil
	if table.contains(items,"lose")
	and self.player:hasSkill("mttongyi")
	and not self:isWeak()
	then
		for _,ep in sgs.list(self.enemies)do
			if ep:getHp()<2
			and ep:getMark("mttongyi_target-Keep")<1
			then
				self.mttongyi_to = ep
				return "lose"
			end
		end
	end
	if table.contains(items,"discard")
	and self.player:hasSkill("mttongyi")
	and self.player:getCardCount()>2
	then
		for _,ep in sgs.list(self.enemies)do
			if ep:getCardCount()==2
			and ep:getMark("mttongyi_target-Keep")<1
			then
				self.mttongyi_to = ep
				return "discard"
			end
		end
	end
	if table.contains(items,"recover")
	and self.player:hasSkill("mttongyi")
	and self.player:getCardCount()>2
	then
		for _,ep in sgs.list(self.friends_noself)do
			if self:isWeak(ep) and ep:getLostHp()>0
			and ep:getMark("mttongyi_target-Keep")<1
			then
				self.mttongyi_to = ep
				return "recover"
			end
		end
	end
	if table.contains(items,"recover")
	and self:isWeak()
	then
		return "recover"
	end
	return "draw"
end

-- mtfeiyan: 自己出牌阶段对标使用杀/非延时锦囊时,可重复结算 num 次(wei)
--           或直接获得目标 num 张 he 牌(qun); num>2 时出牌阶段结束会改势力并变得易受伤
sgs.ai_skill_invoke.mtfeiyan = function(self,data)
	local use = data:toCardUse()
	if not use or not use.card then return false end
	if use.to:length()~=1 then return false end
	local to = use.to:at(0)
	if to==self.player then return false end
	local num = math.max(1,to:getEquips():length()-self.player:getEquips():length())
	local kingdom = self.player:getKingdom()
	if not (kingdom=="wei" or kingdom=="qun") then return false end
	if num>2 and self:isWeak() then return false end  -- 代价偏大时不划算
	if kingdom=="wei" then
		-- wei: 把这张牌对同一目标重复结算,只应对敌人发动
		return not self:isFriend(to)
	end
	-- qun: 从目标 he 区拿牌,目标不是自己人时才值得
	return self:doDisCard(to,"he") and not self:isFriend(to)
end

-- mtxianding: 当前回合者本回合第 1 张牌造成的伤害可以 +1,纯收益
--             (限制来源是 current 的 mtxiandingUseCard-Clear,自己也受此联动)
sgs.ai_skill_invoke.mtxianding = function(self,data)
	local damage = data:toDamage()
	if not damage.to then return false end
	if self:isFriend(damage.to) then return false end
	return true
end

-- mtchunzu: 限定技,反贼阵亡时回满体力,但此后所有摸牌阶段改为"从弃牌堆回收",
--           且 mtchunzuUsed 永不清零。只在真正救命时才用
sgs.ai_skill_invoke.mtchunzu = function(self,data)
	if self.player:getHp()>=self.player:getMaxHp() then return false end
	return self:isWeak()
end

-- mtchushi: 结束阶段向手牌多于自己的角色要牌,换取 olkanpo / 给对方 bazhen
sgs.ai_skill_invoke.mtchushi = function(self,data)
	return self.player:getHandcardNum()<self.player:getMaxHp()
	or self:canDraw()
end

-- mtjijing: 每轮有限次数,摸 1 张并让本轮进手的牌可被拼点回收,纯收益
sgs.ai_skill_invoke.mtjijing = function(self,data)
	return true
end

-- mtchenxiao: 他人出牌阶段开始时与其拼点,赢则对方本回合不能对我用/打非技能牌;
--             输则损失一张手牌且本轮不能再发动。只在手上有大点、胜率高时拼
sgs.ai_skill_invoke.mtchenxiao = function(self,data)
	local to = data:toPlayer()
	if not to or to==self.player then return false end
	if self:isFriend(to) then return false end
	local maxn = 0
	for _,c in sgs.list(self.player:getHandcards())do
		if c:getNumber()>maxn then maxn = c:getNumber() end
	end
	return maxn>=11
end

-- mtzhengwang: 主公本回合造成过伤害时,可弃全部代价换"摸2+额外回合"
--              但该出牌阶段结束通常会被迫弃光手牌,只在手牌本身没价值时换
sgs.ai_skill_invoke.mtzhengwang = function(self,data)
	if self.player:isKongcheng() then return true end
	if self:getOverflow()>0 then return true end
	return false
end

-- mtzhanhua: 三个效果各自「每局仅一次」,按 data 前缀区分
sgs.ai_skill_invoke.mtzhanhua = function(self,data)
	local s = data:toString()
	if s:startsWith("dying") then return true end  -- 濒死自救,必发
	if s:startsWith("handcardnum") then
		-- 摸到历史最高手牌数+1;手牌已经不少于该值时发了也没收益
		local items = s:split(":")
		local n = tonumber(items[2]) or 0
		return self.player:getHandcardNum()<n
	end
	if s:startsWith("damage") then
		-- 把本次伤害提升到历史最高+1,只对敌人生效
		local target = BeMan(self.room,s:split(":")[2])
		if target then return not self:isFriend(target) end
		return false
	end
	return true
end

-- mthongwu: 每轮他人 RoundStart 时,双方各摸 1 张并限制其一个花色,
--           回合结束时自己猜花色:猜错对方可免费刷伤害牌。只对自己人发动
sgs.ai_skill_invoke.mthongwu = function(self,data)
	local to = data:toPlayer()
	return to and self:isFriend(to)
end

