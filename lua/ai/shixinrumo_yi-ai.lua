

sgs.ai_skill_invoke.yikuxin = function(self,data)
	return self:canDraw()
end

sgs.ai_skill_playerchosen.yikuxin = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
	local has = false
	local ids = self.player:getTag("yikuxinIds"):toIntList()
	for _,id in sgs.list(ids)do
		if sgs.Sanguosha:getCard(id):getSuit()==2 then has = true end
	end
    for _,p in sgs.list(destlist)do
		if not self:isFriend(p)
		and p:getHandcardNum()>ids:length()
		and getKnownCard(p,self.player,"heart","h")>0
		then return p end
	end
    for _,p in sgs.list(destlist)do
		if not self:isFriend(p) and not has
		and getKnownCard(p,self.player,"heart","h")>0
		then return p end
	end
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p) and not has
		then return p end
	end
end

sgs.ai_fill_skill.yisigu = function(self)
	return sgs.Card_Parse("#yisiguCard:.:")
end

sgs.ai_skill_use_func["#yisiguCard"] = function(card,use,self)
	self:sort(self.enemies)
	for _,ep in sgs.list(self.enemies)do
		if self:damageIsEffective(ep,"N",self.player) then
			use.card = card
			use.to:append(ep)
			return
		end
	end
	self:sort(self.friends_noself,nil,true)
	for i,p in sgs.list(self.friends_noself)do
		if i<#self.friends/2 and not self:isWeak(p)
		and self:damageIsEffective(p,"N",self.player) then
			use.card = card
			use.to:append(p)
			return
		end
	end
end

sgs.ai_use_value.yisiguCard = 3.4
sgs.ai_use_priority.yisiguCard = 0.2

sgs.ai_fill_skill.yimiehai = function(self)
    local cards = self.player:getCards("he")
    cards = sgs.QList2Table(cards) -- 将列表转换为表
    self:sortByKeepValue(cards) -- 按保留值排序
	local dc = dummyCard("yj_stabs_slash","yimiehai")
	for i,c1 in sgs.list(cards)do
		if table.contains(self.toUse,c1)
		or self:getKeepValue(c1)>6 then continue end
		for n,c2 in sgs.list(cards)do
			if table.contains(self.toUse,c1)
			or self:getKeepValue(c1)>6 then continue end
			if i>n then
				dc:addSubcard(c1)
				dc:addSubcard(c2)
				if dc:isAvailable(self.player)
				then return dc end
				dc:clearSubcards()
			end
		end
	end
end

function sgs.ai_cardsview.yimiehai(self,class_name,player)
    local cards = player:getCards("he")
    cards = sgs.QList2Table(cards) -- 将列表转换为表
    self:sortByKeepValue(cards) -- 按保留值排序
	local dc = dummyCard("yj_stabs_slash","yimiehai")
	for i,c1 in sgs.list(cards)do
		for n,c2 in sgs.list(cards)do
			if i>n then
				dc:addSubcard(c1)
				dc:addSubcard(c2)
				if dc:isAvailable(player)
				then return dc:toString() end
				dc:clearSubcards()
			end
		end
	end
end

sgs.ai_skill_choice.shefu = function(self,choices)
	local items = choices:split("+")
	return items[1]
end

sgs.ai_skill_playerchosen.yiqingjun = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p)
		then return p end
	end
end

sgs.ai_skill_invoke.yijugu = function(self,data)
	return #self.enemies>0
end

sgs.ai_skill_playerchosen.yijugu = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:doDisCard(p,"he",true)
		then return p end
	end
end

sgs.ai_skill_invoke.yichengming = function(self,data)
	return #self.enemies>0
end

sgs.ai_fill_skill.yizhengsi = function(self)
	return sgs.Card_Parse("#yizhengsiCard:.:")
end

sgs.ai_skill_use_func["#yizhengsiCard"] = function(card,use,self)
	self:sort(self.enemies)
	for _,ep in sgs.list(self.enemies)do
		if ep:getHandcardNum()>0 and use.to:isEmpty()
		then use.to:append(ep) end
	end
	if use.to:length()==1 then
		use.to:append(self.player)
	end
	for i,p in sgs.list(self.room:getAlivePlayers())do
		if not self:isFriend(p) and not use.to:contains(p)
		and use.to:length()==2 and p:getHandcardNum()>0 then
			use.to:append(p)
			use.card = card
		end
	end
end

sgs.ai_use_value.yizhengsiCard = 3.4
sgs.ai_use_priority.yizhengsiCard = 4.2

sgs.ai_fill_skill.yihuice = function(self)
	return sgs.Card_Parse("#yihuiceCard:.:")
end

sgs.ai_skill_use_func["#yihuiceCard"] = function(card,use,self)
	self:sort(self.enemies)
	for _,p in sgs.list(self.enemies)do
		if self.player:canPindian(p) and use.to:length()<2
		then use.to:append(p) end
	end
	for i,p in sgs.list(self.room:getAlivePlayers())do
		if not self:isFriend(p) and not use.to:contains(p)
		and use.to:length()<2 and self.player:canPindian(p) then
			use.to:append(p)
		end
	end
	if use.to:length()==2 then
		use.card = card
	end
end

sgs.ai_use_value.yihuiceCard = 3.4
sgs.ai_use_priority.yihuiceCard = 4.2

sgs.ai_skill_invoke.yiqianliu = function(self,data)
	return #self.enemies>0
end

sgs.ai_skill_playerchosen.yimitu = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,target in sgs.list(destlist)do
		if self:isEnemy(target)
		then return target end
	end
end

sgs.ai_skill_playerschosen.yimitu = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if self:isFriend(p) and self:canDraw(p)
		and #tps<x and #tps<self.player:getLostHp()
		and #self.enemies>0 then table.insert(tps,p) end
	end
	return tps
end

sgs.ai_skill_invoke.yimitu = function(self,data)
	local ts = data:toString():split(":")
	return self:isEnemy(BeMan(self.room,ts[2]))
end

sgs.ai_skill_playerchosen.yichengbian = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
	local dc = dummyCard("duel","_yichengbian")
	local d = self:aiUseCard(dc)
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p) and d.to:contains(p)
		then return p end
	end
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p) and self:hasTrickEffective(dc,p,self.player)
		then return p end
	end
end

sgs.ai_skill_discard.yichengbian = function(self)
	if self:getCardsNum("Slash")>0 then return {} end
	local cards = {}
    local handcards = sgs.QList2Table(self.player:getCards("h"))
    self:sortByKeepValue(handcards) -- 按保留值排序
   	for _,h in sgs.list(handcards)do
		table.insert(cards,h:getEffectiveId())
		if #cards>=#handcards/2 then break end
	end
	return cards
end

sgs.ai_skill_invoke.yiduibian = function(self,data)
	local damage = data:toDamage()
	return #self.enemies>0 and (self:isWeak() or self:isEnemy(damage.from))
end

sgs.ai_skill_invoke.yiduibian0 = function(self,data)
	local ts = data:toString():split(":")
	return self:isEnemy(BeMan(self.room,ts[2]))
end

sgs.ai_skill_playerschosen.yizongheng = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if not self:isFriend(p) and #tps<x
		then table.insert(tps,p) end
	end
	return #tps>1 and tps
end

sgs.ai_skill_playerchosen.manhanguo = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p) and p:getCardCount()>0
		and self.player:inMyAttackRange(p)
		then return p end
	end
end

sgs.ai_skill_playerschosen.manweiwo = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if self:isFriend(p) and #tps<x
		then table.insert(tps,p) end
	end
	if #tps<2 then return {} end
	return tps
end

sgs.ai_skill_use["@@manhaibian"] = function(self,prompt)
    local dc = dummyCard("duel")
	dc:setSkillName("manhaibian")
    local d = self:aiUseCard(dc)
   	if d.card then
      	if dc:canRecast() and d.to:length()<1 then return end
      	local tos = {}
       	for _,p in sgs.qlist(d.to)do
       		table.insert(tos,p:objectName())
       	end
       	return dc:toString().."->"..table.concat(tos,"+")
    end
end

sgs.ai_fill_skill.manchanyu = function(self)
	return sgs.Card_Parse("#manchanyuCard:.:")
end

sgs.ai_skill_use_func["#manchanyuCard"] = function(card,use,self)
	self:sort(self.enemies,nil,true)
	for _,p in sgs.list(self.enemies)do
		if use.to:length()<1 then
			use.to:append(p)
			use.card = card
			break
		end
	end
end

sgs.ai_use_value.manchanyuCard = 3.4
sgs.ai_use_priority.manchanyuCard = 5.2

sgs.ai_skill_choice.manchanyu = function(self,choices)
	local items = choices:split("+")
	local s2n = {}
	for _,c in sgs.qlist(self.player:getHandcards())do
		s2n[c:getColorString()] = (s2n[c:getColorString()] or 0)+1
		s2n[c:getType()] = (s2n[c:getType()] or 0)+1
	end
	local x = 999
    for s,n in pairs(s2n)do
		x = math.min(x,n)
	end
    for s,n in pairs(s2n)do
		if x>=n then
			return s
		end
	end
	return items[1]
end

sgs.ai_skill_invoke.mancongfeng = function(self,data)
	local tp = data:toPlayer()
	if self.player:getChangeSkillState("mancongfeng")==1 then
		return self:isFriend(tp) and self:canDraw(tp)
	else
		return self:doDisCard(tp,"he")
	end
end

sgs.ai_target_revises.mankongzhi = function(to,card,self)
    if card:isNDTrick() and to:isWounded() then
		return true
	end
end

sgs.ai_skill_invoke.manbizha = function(self,data)
	return self:canDraw() and self:getOverflow()>=0
end

sgs.ai_skill_playerchosen.manbizha = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p)
		then return p end
	end
    for _,p in sgs.list(destlist)do
		if not self:isFriend(p)
		then return p end
	end
end

sgs.ai_skill_use["@@manbizha"] = function(self,prompt)
	local cs = {}
    for _,id in sgs.qlist(self.player:getTag("manbizhaForAI"):toIntList())do
      	local c = sgs.Sanguosha:getCard(id)
		if self.player:getMark("manbizhaNum")>c:getNumber()
		and c:isAvailable(self.player)
		then table.insert(cs,c) end
	end
    self:sortByUsePriority(cs) -- 按保留值排序
	for _,c in sgs.list(cs)do
      	local d = self:aiUseCard(c)
		if d.card then
			if c:canRecast() and d.to:length()<1 then return end
			local tos = {}
			for _,p in sgs.list(d.to)do
				table.insert(tos,p:objectName())
			end
			return c:toString().."->"..table.concat(tos,"+")
		end
	end
end

sgs.ai_skill_playerchosen.mannuozhan = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p)
		then return p end
	end
    for _,p in sgs.list(destlist)do
		if not self:isFriend(p)
		then return p end
	end
end

sgs.ai_skill_invoke.mannuozhan = function(self,data)
	return not self:isWeak() and self:isEnemy(data:toPlayer())
end

sgs.ai_skill_playerschosen.manhuaibing = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if #tps<x then table.insert(tps,p) end
	end
	return tps
end

sgs.ai_skill_playerschosen.manhuoe = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if #tps<x and self:isEnemy(p)
		then table.insert(tps,p) end
	end
	return tps
end

sgs.ai_skill_playerchosen.manhuoe = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:isFriend(p) and self:canDraw(p)
		then return p end
	end
end

sgs.ai_skill_playerschosen.mansuwu = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if #tps<x then table.insert(tps,p) end
	end
	return tps
end

sgs.ai_fill_skill.manrenwang = function(self)
    local cards = self.player:getCards("he")
    cards = sgs.QList2Table(cards) -- 将列表转换为表
    self:sortByKeepValue(cards) -- 按保留值排序
	for _,c in sgs.list(cards)do
		if table.contains(self.toUse,c) or not c:hasFlag("link_card")
		or self:getKeepValue(c)>6 then continue end
		local dc = dummyCard("peach","manrenwang")
		dc:addSubcard(c)
		if dc:isAvailable(self.player)
		then return dc end
	end
end

sgs.ai_guhuo_card.manrenwang = function(self,card_name,class_name)
    if self:getCardsNum(class_name)<1 then
		local cards = self.player:getCards("he")
		cards = sgs.QList2Table(cards) -- 将列表转换为表
		self:sortByKeepValue(cards) -- 按保留值排序
		for _,c in sgs.list(cards)do
			if not c:hasFlag("link_card")
			or self:getKeepValue(c)>6 then continue end
			local dc = dummyCard("peach","manrenwang")
			dc:addSubcard(c)
			return dc:toString()
		end
	end
end

sgs.ai_fill_skill.manquchi = function(self)
	return sgs.Card_Parse("#manquchiCard:.:")
end

sgs.ai_skill_use_func["#manquchiCard"] = function(card,use,self)
	self:sort(self.enemies)
	for _,p in sgs.list(self.enemies)do
		if self:damageIsEffective(p,"F",self.player) then
			for _,c in sgs.list(getKnownCards(p,self.player,"h"))do
				if c:hasFlag("link_card") then
					use.to:append(p)
					use.card = card
					return
				end
			end
		end
	end
	for _,p in sgs.list(self.enemies)do
		if self:damageIsEffective(p,"F",self.player) then
			use.to:append(p)
			use.card = card
			return
		end
	end
end

sgs.ai_use_value.manquchiCard = 3.4
sgs.ai_use_priority.manquchiCard = 5.2



sgs.ai_skill_invoke.chenjiehuo = function(self,data)
	for _,c in sgs.list(self:getCards("Duel,FireAttack","he"))do
		local d = self:aiUseCard(c)
		if d.card and self:isEnemy(d.to:at(0)) then
			return true
		end
	end
	for _,c in sgs.list(self:getCards("Slash","he"))do
		local d = self:aiUseCard(c)
		if d.card and self:isEnemy(d.to:at(0)) and getCardsNum("Jink",d.to:at(0),self.player)<1 then
			return true
		end
	end
	return self:isWeak() and #self.enemies>0
end

sgs.ai_fill_skill.chenxianger = function(self)
	return sgs.Card_Parse("#chenxiangerCard:.:")
end

sgs.ai_skill_use_func["#chenxiangerCard"] = function(card,use,self)
	local p2n = {}
	for _,c in sgs.list(self:addHandPile())do
		if c:isDamageCard() then
			for _,p in sgs.list(self:aiUseCard(c).to)do
				p2n[p:objectName()] = (p2n[p:objectName()] or 0)+1
			end
		end
	end
	self:sort(self.enemies)
	for _,p in sgs.list(self.enemies)do
		if p2n[p:objectName()] and p2n[p:objectName()]>1 then
			use.to:append(p)
			use.card = card
			return
		end
	end
end

sgs.ai_use_value.chenxiangerCard = 6.4
sgs.ai_use_priority.chenxiangerCard = 7.2

sgs.ai_skill_playerchosen.chenmieguo = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for _,p in sgs.list(destlist)do
		if self:doDisCard(p,"he")
		then return p end
	end
end

sgs.ai_skill_playerschosen.chenmieguo = function(self,players,x,n)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
	local tps = {}
    for _,p in sgs.list(destlist)do
		if #tps<x and self:isFriend(p) then table.insert(tps,p) end
	end
	return tps
end

sgs.ai_skill_playerchosen.chenbingqu = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
    for i,p in sgs.list(destlist)do
		if i<#destlist/2 and self:isEnemy(p)
		then return p end
	end
    for i,p in sgs.list(destlist)do
		if i>#destlist/2 and self:isFriend(p)
		then return p end
	end
	return destlist[1]
end

sgs.ai_skill_choice.chenbingqu = function(self,choices,data)
	local items = choices:split("+")
	local cs = {}
	for s,cn in ipairs(items)do
		table.insert(cs,dummyCard(cn))
	end
    self:sortByKeepValue(cs)
	if(self:isFriend(data:toPlayer()))then
		for i,dc in ipairs(cs)do
			if i>#cs/2 and math.random()>0.5 then
				return dc:objectName()
			end
		end
		return cs[#cs]:objectName()
	end
	for i,dc in ipairs(cs)do
		if i<#cs/2 and math.random()>0.5 then
			return dc:objectName()
		end
	end
	return cs[1]:objectName()
end

sgs.ai_skill_use["@@chenbingqu!"] = function(self,prompt)
	local dc = dummyCard(self.player:property("chenbingquCn"):toString(),"_chenbingqu")
    local d = self:aiUseCard(dc)
	if d.card then
		if not(dc:canRecast() and d.to:isEmpty()) then
			local tos = {}
			for _,p in sgs.qlist(d.to)do
				table.insert(tos,p:objectName())
			end
			return dc:toString().."->"..table.concat(tos,"+")
		end
	end
	if dc:targetFixed() then
		return dc:toString()
	end
	for i,p in sgs.list(self.room:getAlivePlayers())do
		if self.player:canUse(dc,p) then
			return dc:toString().."->"..p:objectName()
		end
	end
end

sgs.ai_skill_playerchosen.chenfanxin = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist,nil,true)
    for _,p in sgs.list(destlist)do
		if self:isEnemy(p)
		then return p end
	end
end

sgs.ai_skill_invoke.chenfanxin = function(self,data)
	return self:canDraw()
end

sgs.ai_skill_playerchosen.chenxiezhong = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for i,p in sgs.list(destlist)do
		if self:isEnemy(p)
		then return p end
	end
	return destlist[#destlist]
end

sgs.ai_skill_invoke.chenqishi = function(self,data)
	return data:toIntList():length()>1 and self:canDraw()
end

sgs.ai_skill_use["@@chenwanli"] = function(self,prompt)
    local cards = self.player:getCards("he")
    cards = sgs.QList2Table(cards) -- 将列表转换为表
    self:sortByKeepValue(cards) -- 按保留值排序
	local cs = {}
    for i,c in sgs.list(cards)do
		if i<#cards/2 then
			table.insert(cs,c:toString())
		end
	end
	self:sort(self.enemies)
	for _,p in sgs.list(self.enemies)do
		return string.format("#chenwanliCard:%s:->%s",table.concat(cs,"+"),p:objectName())
	end
end

sgs.ai_skill_playerchosen.chenlishuo = function(self,players)
	local destlist = sgs.QList2Table(players) -- 将列表转换为表
	self:sort(destlist)
    for i,p in sgs.list(destlist)do
		if self:isEnemy(p)
		then return p end
	end
end

sgs.ai_skill_invoke.chenlishuo = function(self,data)
	return self:canDraw()
end

sgs.ai_fill_skill.chenfubei = function(self)
	return sgs.Card_Parse("#chenfubeiCard:.:")
end

sgs.ai_skill_use_func["#chenfubeiCard"] = function(card,use,self)
	use.card = card
end

sgs.ai_use_value.chenfubeiCard = 6.4
sgs.ai_use_priority.chenfubeiCard = 7.2

sgs.ai_skill_invoke.chendancui = function(self,data)
	local damage = self.player:getTag("chendancuiData"):toDamage()
	return self:isEnemy(damage.to)
end

sgs.ai_skill_discard.chendancui = function(self)
	local damage = self.player:getTag("chendancuiData"):toDamage()
	if not self:isEnemy(damage.to) then return {} end
	local cards = {}
    local handcards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(handcards) -- 按保留值排序
   	for _,h in sgs.list(handcards)do
		table.insert(cards,h:getEffectiveId())
		if #cards>1 then return cards end
	end
	return {}
end

sgs.ai_fill_skill.chenlanjiao = function(self)
	return sgs.Card_Parse("#chenlanjiaoCard:.:")
end

sgs.ai_skill_use_func["#chenlanjiaoCard"] = function(card,use,self)
	self:sort(self.enemies)
	for _,p in sgs.list(self.enemies)do
		if self.player:getMark(p:objectName().."chenlanjiaoBan-Clear")<1 and p:getHandcardNum()>0 then
			use.to:append(p)
			use.card = card
			return
		end
	end
end

sgs.ai_use_value.chenlanjiaoCard = 3.4
sgs.ai_use_priority.chenlanjiaoCard = 5.2

sgs.ai_skill_invoke.chenlanjiao = function(self,data)
	local ids = self.player:getTag("chenlanjiaoIds"):toIntList()
    local handcards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(handcards) -- 按保留值排序
	for i,c in sgs.list(handcards)do
		if i>#handcards/2 and ids:contains(c:getId()) and not self:isWeak() then
			return true
		end
	end
	return self.player:hasSkill("kurou")
end

sgs.ai_skill_invoke.chenyangbei = function(self,data)
	local srt = data:toString()
	if srt~="" then
		for i,p in sgs.list(self.enemies)do
			if srt:endsWith(p:objectName()) and not self:isWeak() then
				return true
			end
		end
	else
		return self:canDraw()
	end
end

sgs.ai_skill_playerchosen.chenjiaozong = function(self,players)
	if sgs.ai_skill_invoke.peiqi(self) then
		for i,p in sgs.list(players)do
			if self.peiqiData.from==p
			then return p end
		end
	end
end

sgs.ai_skill_playerchosen.chenjiaozong1 = function(self,players)
	if sgs.ai_skill_invoke.peiqi(self) then
		if self.peiqiData.to==p
		then return p end
	end
end

sgs.ai_skill_cardchosen.chenjiaozong = function(self,who,flags,method)
   	for _,c in sgs.list(who:getCards(flags))do
		if c:getId()==self.peiqiData.cid
		then return c:getId() end
	end
end

sgs.ai_fill_skill.chenfusui = function(self)
	return sgs.Card_Parse("#chenfusuiCard:.:")
end

sgs.ai_skill_use_func["#chenfusuiCard"] = function(card,use,self)
	local aps = self.room:getAlivePlayers()
	aps = self:sort(aps)
	for i,p in sgs.list(aps)do
		if i>#aps/2 and p:isMale() and self:isEnemy(p) then
			for _,s in sgs.qlist(p:getVisibleSkillList())do
				if s:isAttachedLordSkill() then continue end
				local pt = s:getDescription(p)
				if pt:contains("技，") then continue end
				use.to:append(p)
				use.card = card
				return
			end
		end
	end
	for i,p in sgs.list(aps)do
		if i<#aps/2 and p:isMale() and self:isFriend(p) then
			for _,s in sgs.qlist(p:getVisibleSkillList())do
				if s:isAttachedLordSkill() then continue end
				local pt = s:getDescription(p)
				if pt:contains("技，") then continue end
				use.to:append(p)
				use.card = card
				return
			end
		end
	end
end

sgs.ai_use_value.chenfusuiCard = 3.4
sgs.ai_use_priority.chenfusuiCard = 5.2

sgs.ai_fill_skill.chenbiyi = function(self)
	local f = sgs.ai_fill_skill[self.player:property("chenbiyi_skill"):toString()]
	return f and f(self)
end

sgs.ai_guhuo_card.chenbiyi = function(self,card_name,class_name)
	local f = sgs.ai_guhuo_card[self.player:property("chenbiyi_skill"):toString()]
	return f and f(self,card_name,class_name)
end

function sgs.ai_cardsview.chenbiyi(self,class_name,player)
	local f = sgs.ai_cardsview[self.player:property("chenbiyi_skill"):toString()]
	return f and f(self,class_name,player)
end

------------------------------------------------------------------
-- 蚀心入魔·贪（shixinrumo_tan）技能决策 AI
-- 对应扩展：extensions/shixinrumo.lua 中 shixinrumo_tan 包
------------------------------------------------------------------

-- 从候选列表中挑选一名敌人（找不到返回 nil）
local function shixinrumo_tan_enemy(self,destlist)
	local t = sgs.QList2Table(destlist)
	self:sort(t)
	for _,p in sgs.list(t)do
		if self:isEnemy(p) then return p end
	end
	return nil
end

------------------------------------------------------------------
-- 贪吕布
------------------------------------------------------------------

-- 无厌：游戏开始选择至多五个限定技
sgs.ai_skill_choice.tanwuyan = function(self,choices,data)
	local items = choices:split("+")
	if #items<4 then
		return items[#items]
	end
end

-- 乞宽：对手弃两张基本牌给我们；我们(持有者)可令其加体力上限
sgs.ai_skill_invoke.tanqikuan = function(self,data)
	return true
end
sgs.ai_skill_discard.tanqikuan = function(self,prompt)
	local owner
	if type(prompt)=="string" then
		local nm = (prompt:split(":"))[2]
		if nm then owner = self.room:findPlayerByObjectName(nm) end
	elseif type(prompt)=="userdata" then
		owner = prompt:toPlayer() and prompt:toPlayer()
	end
	if not owner or not self:isFriend(owner) then return {} end
	local cards = sgs.QList2Table(self.player:getHandcards())
	self:sortByKeepValue(cards)
	local dis = {}
	for _,c in sgs.list(cards)do
		if c:isKindOf("BasicCard") then table.insert(dis,c:getEffectiveId()) end
		if #dis>=2 then break end
	end
	return dis
end

-- 噬啮：把一名角色的等量体力上限当“暴怒”移除
sgs.ai_skill_playerchosen.tanshinie = function(self,players)
	return shixinrumo_tan_enemy(self,players)
end

------------------------------------------------------------------
-- 贪梦吕布
------------------------------------------------------------------

-- 辘辘：拿他人一张牌当决斗；结算时他人可交牌给我们

sgs.ai_skill_use["@@tanlulu"] = function(self,prompt)
	local dc = dummyCard("duel","tanlulu")
	dc:addSubcard(self.player:getMark("tanluluId"))
    local d = self:aiUseCard(dc)
   	if d.card then
      	if dc:canRecast() and d.to:length()<1 then return end
      	local tos = {}
       	for _,p in sgs.list(d.to)do
       		table.insert(tos,p:objectName())
       	end
       	return dc:toString().."->"..table.concat(tos,"+")
    end
end
sgs.ai_skill_cardask["tanlulu1"] = function(self,data,pattern,owner)
	if not owner or self:isFriend(owner) then return "." end
	local cards = sgs.QList2Table(self.player:getHandcards())
	self:sortByKeepValue(cards)
	local dc = dummyCard("duel","tanlulu")
	if #cards>0 and (self:getOverflow()>0 or self:isWeak())
	and owner:canUse(dc,self.player)
	then return cards[1]:getEffectiveId() end
	return "."
end

-- 择主：手牌最多时把所有手牌当无距离/次数限制杀对半数角色使用
sgs.ai_fill_skill.tanzezhu = function(self)
	local dc = dummyCard("slash","tanzezhu")
	dc:addSubcards(self.player:getHandcards())
	if dc:isAvailable(self.player) then
		local need = self.player:getAliveSiblings(true):length()/2
		local d = self:aiUseCard(dc)
		if d.card then
			if d.to:length()<need then return end
			self.tanzezhu_to = d.to
			return sgs.Card_Parse("#tanzezhuCard:"..dc:subcardString()..":")
		end
	end
end
sgs.ai_skill_use_func["#tanzezhuCard"] = function(card,use,self)
	use.to = self.tanzezhu_to
	use.card = card
end
sgs.ai_use_value.tanzezhuCard = 3.4
sgs.ai_use_priority.tanzezhuCard = 2.2

-- 累勋：限定技，提升本回合出杀次数上限
sgs.ai_skill_invoke.tanleixun = function(self,data)
	return self.player:getMark("tanleixunNum-Clear")>3
end

------------------------------------------------------------------
-- 贪陈宫
------------------------------------------------------------------

-- 狭策：令一名角色出牌阶段仅能用一张手牌且额外结算两次（削弱敌人）
sgs.ai_skill_playerchosen.tanxiace = function(self,players)
	return shixinrumo_tan_enemy(self,players)
end

------------------------------------------------------------------
-- 贪李肃 / 贪吕布(整肃)
------------------------------------------------------------------

-- 挥断：把一张牌交给他人令其整肃（交给敌人则拒绝）
sgs.ai_skill_cardask["tanhuiduan0"] = function(self,data,pattern,owner)
	if not owner or not self:isFriend(owner) then return "." end
	local cards = sgs.QList2Table(self.player:getHandcards())
	self:sortByKeepValue(cards)
	if #cards>0 then return cards[1]:getEffectiveId() end
	return "."
end

-- 善诱：结束阶段执行一项整肃奖励
sgs.ai_skill_invoke.tanshanyou = function(self,data)
	return #self.enemies>0
end
sgs.ai_skill_choice.tanshanyou = function(self,choices,data)
	local items = choices:split("+")
	for _,c in sgs.list(items)do
		if c=="damage_1" then return c end
	end
	for _,c in sgs.list(items)do
		if c=="obtain_1" then return c end
	end
	return items[1]
end
sgs.ai_skill_playerchosen.zhengsu = function(self,players)
	return shixinrumo_tan_enemy(self,players)
end
sgs.ai_skill_playerchosen.tanhuiduan = function(self,players)
	return shixinrumo_tan_enemy(self,players)
end

------------------------------------------------------------------
-- 贪丁原
------------------------------------------------------------------

-- 羁缚：获得一名其他角色所有手牌并占有其装备区（拿敌人牌）
sgs.ai_skill_playerchosen.tanjifu = function(self,players)
	return shixinrumo_tan_enemy(self,players)
end

------------------------------------------------------------------
-- 贪貂蝉
------------------------------------------------------------------

-- 秘会：令一名男性执行额外回合——给友方男性（不给敌人）
sgs.ai_skill_playerchosen.tanmihui = function(self,players)
	local destlist = sgs.QList2Table(players)
	self:sort(destlist,nil,true)
	for _,p in sgs.list(destlist)do
		if self:isFriend(p) then return p end
	end
end
-- 秘会：为自己的额外回合挑选最有用的三个阶段（摸/出/弃）
sgs.ai_skill_choice.tanmihui = function(self,choices,data)
	local items = choices:split("+")
	local pri = {"phase3","phase4","phase5","phase2","phase6","phase1"}
	for _,p in ipairs(pri)do
		for _,c in ipairs(items)do
			if c==p then return c end
		end
	end
	return items[1]
end

-- 死志：摸牌并拼点，赢牌为红才停止
sgs.ai_skill_invoke.tansizhi = function(self,data)
	return #self.enemies>0 and not self:isWeak()
end
sgs.ai_skill_playerchosen.tansizhi0 = function(self,players)
	return shixinrumo_tan_enemy(self,players)
end

------------------------------------------------------------------
-- 贪陈珪&陈登
------------------------------------------------------------------

-- 鬻主：选两名角色，本轮内其受伤后交我们牌——选敌人“收割”其牌
sgs.ai_skill_playerschosen.tanyuzhu = function(self,players,x,n)
	local destlist = sgs.QList2Table(players)
	self:sort(destlist,nil,true)
	local tps = {}
	for _,p in sgs.list(destlist)do
		if #tps<x and self:isEnemy(p) then table.insert(tps,p) end
	end
	return #tps>1 and tps
end
-- 鬻主：受伤后交出的牌尽量不值钱
sgs.ai_skill_discard.tanyuzhu = function(self)
	local cards = sgs.QList2Table(self.player:getHandcards())
	self:sortByKeepValue(cards)
	if #cards>0 then return {cards[1]:getEffectiveId()} end
	return {}
end

-- 请丧：令一名其他角色视为对你选的目标使用决斗
sgs.ai_skill_use["@@tanqingsang"] = function(self,prompt)
	self:sort(self.enemies,"hp")
	local target
	for _,p in sgs.list(self.enemies)do
		if p:getCardCount()>0 and target==nil then target = p end
	end
	if target==nil then return end
	local source
	for _,p in sgs.list(self.room:getAlivePlayers())do
		if p~=self.player and p~=target and p:canUse(dummyCard("duel"),target) then
			source = p
			break
		end
	end
	if source==nil then return end
	return "#tanqingsangCard:.:->"..source:objectName().."+"..target:objectName()
end

------------------------------------------------------------------
-- 贪严夫人
------------------------------------------------------------------

-- 保城：把命中邻座的杀改为兵临城下；亮牌时是否让目标获得♥牌
sgs.ai_skill_invoke.tanbaocheng = function(self,data)
	local srt = type(data)=="userdata" and data:toString() or tostring(data)
	if srt:startsWith("0:") then
		local q = self.room:findPlayerByObjectName(srt:split(":")[2])
		return q and self:isFriend(q)
	else
		local use = data:toCardUse()
		if use and use.to then
			for _,p in sgs.qlist(use.to)do
				if self:isEnemy(p) then return true end
			end
		end
		return #self.enemies>0
	end
end

------------------------------------------------------------------
-- 贪吕灵绮
------------------------------------------------------------------

-- 嫁衣：准备阶段摸牌并使用女装
sgs.ai_skill_invoke.tanjiayi = function(self,data)
	return #self.enemies>0 or self:canDraw()
end

-- 饲骨：出牌阶段令一名男性占有你的装备并拿其若干牌
sgs.ai_fill_skill.tansigu = function(self)
	return sgs.Card_Parse("#tansiguCard:.:")
end
sgs.ai_skill_use_func["#tansiguCard"] = function(card,use,self)
	self:sort(self.enemies)
	for _,p in sgs.list(self.enemies)do
		if p:isMale() then
			use.to:append(p)
			use.card = card
			return
		end
	end
end
sgs.ai_use_value.tansiguCard = 3.4
sgs.ai_use_priority.tansiguCard = 4.2

















