sgs.shifa_skills = {}
sgs.wangxing_skills = {}
function addToSkills(...)
	local skills = sgs.SkillList()
	for _,s in ipairs({...})do
		if sgs.Sanguosha:getSkill(s:objectName()) then continue end
		skills:append(s)
	end
	sgs.Sanguosha:addSkills(skills)
end
function CardIsAvailable(player,name,sn,suit,num)
	local dc = sgs.Sanguosha:cloneCard(name or "slash",suit or 6,num or 0)
	if dc then
    	if sn then dc:setSkillName(sn) end
    	dc:deleteLater()
    	if dc:isAvailable(player)
    	then return dc end
	end
end
function string:cardAvailable(player,sn,suit,num)
	return CardIsAvailable(player,self,sn,suit,num)
end
function AgCardsToName(player,type_ids,NODT,no_names)
	no_names = no_names or {}
	local tocs,toids = {},sgs.IntList()
	type_ids = type_ids or "basic+trick"
	for _,id in sgs.qlist(sgs.Sanguosha:getRandomCards())do
    	local c = sgs.Sanguosha:getEngineCard(id)
		if NODT and c:isKindOf("DelayedTrick")
		or table.contains(tocs,c:objectName())
		or table.contains(no_names,c:objectName())
		then continue end
	    if c:isAvailable(player)
		and string.find(type_ids,c:getType()) then
        	table.insert(tocs,c:objectName())
			toids:append(c:getId())
		end
   	end
	if toids:isEmpty() then return end
	local room = player:getRoom()
   	room:fillAG(toids,player)
   	toids = room:askForAG(player,toids,false,"AgCardsToName")
   	room:clearAG(player)
	return sgs.Sanguosha:getEngineCard(toids):objectName()
end
function ShimingSkillDoAnimate(self,player,success,gn)
	if self and type(self)~="string" then self = self:objectName() end
	success = success and "Successful" or "Fail"
	local msg = sgs.LogMessage()
	msg.type = "#ShimingSkillDoAnimate"
	msg.from = player
	msg.arg = self
	msg.arg2 = success
	local room = player:getRoom()
	room:sendLog(msg)
	msg = player:getGeneral2()
	if msg and msg:hasSkill(self)
	then gn = gn or player:getGeneral2Name() end
	gn = gn or player:getGeneralName()
	room:doSuperLightbox(gn,success)
end
function SkillWakeTrigger(self,player,n,gn)
	if self and type(self)~="string" then self = self:objectName() end
	local room = player:getRoom()
	local log = sgs.LogMessage()
	log.type = "$SkillWakeTrigger"
	log.from = player
	log.arg = self
	room:sendLog(log)
	room:addPlayerMark(player,self)
	room:sendCompulsoryTriggerLog(player,self,true,true)
	log = player:getGeneral2()
	if log and log:hasSkill(self) then gn = gn or player:getGeneral2Name() end
	room:doSuperLightbox(gn or player:getGeneralName(),self)
	room:changeMaxHpForAwakenSkill(player,n or -1)
	player:setTag(self,sgs.QVariant(true))
end
function NotifySkillInvoked(self,player,tos,num)
	if self and type(self)~="string" then self = self:objectName() end
	local room = player:getRoom()
  	room:broadcastSkillInvoke(self,num or -1,player)
	local msg = sgs.LogMessage()
	msg.type = "#InvokeSkill"
	for _,p in sgs.list(tos or {})do
		msg.type = "#ChoosePlayerWithSkill"
		room:doAnimate(1,player:objectName(),p:objectName())
		msg.to:append(p)
	end
	msg.from = player
	msg.arg = self
	room:sendLog(msg)
	room:notifySkillInvoked(player,self)
end
function PlayerChosen(self,player,tos,prompt,optional)
	if self and type(self)~="string" then self = self:objectName() end
	if type(prompt)~="string" then
		prompt = "PlayerChosen0:"..self
		if optional==true then prompt = "PlayerChosen1:"..self end
	end
	local room = player:getRoom()
	local to = room:askForPlayerChosen(player,tos or room:getAlivePlayers(),self,prompt,optional==true)
	local msg = sgs.LogMessage()
	msg.type = "$PlayerChosen"
	msg.from = player
	msg.arg = self
	if to then
		msg.to:append(to)
		room:sendLog(msg)
		room:doAnimate(1,player:objectName(),to:objectName())
		return to
	end
end
function hasCard(player,name,he)
	local cs = sgs.CardList()
	if name:match(",")~=nil then
		for _,n in ipairs(name:split(","))do
			n = hasCard(player,n,he)
			if n then InsertList(cs,n) end
		end
		return cs:length()>0 and cs
	end
	he = he or "he"
	local hes = sgs.CardList()
	if he:match("h")~=nil then
		hes = player:getHandcards()
	end
	if he:match("e")~=nil then
		for _,c in sgs.qlist(player:getEquips())do
			hes:append(c)
		end
	end
	if he:match("j")~=nil then
		for _,c in sgs.qlist(player:getJudgingArea())do
			hes:append(c)
		end
	end
	if he:match("&")~=nil then
		for _,key in ipairs(player:getPileNames())do
			if key:match("&")~=nil or key=="wooden_ox" then
				for _,id in sgs.list(player:getPile(key))do
					hes:append(sgs.Sanguosha:getCard(id))
				end
			end
		end
	end
	for _,c in sgs.qlist(hes)do
		if c:isKindOf(name) or c:objectName()==name
		then cs:append(c) end
	end
	return cs:length()>0 and cs
end
function getKingdoms(player)
	local kingdoms = {player:getKingdom()}
	for _,p in sgs.qlist(player:getAliveSiblings())do
		if table.contains(kingdoms,p:getKingdom()) then continue end
		table.insert(kingdoms,p:getKingdom())
	end
	return #kingdoms
end
function BfFire(player,to,n,struct)
	local damage = sgs.DamageStruct()
	damage.from = player or nil
	damage.to = to
	damage.damage = n or 1
	damage.nature = struct or sgs.DamageStruct_Fire
	to:getRoom():damage(damage)
end
function UseCardRecast(player,card,reason,n)
	card = type(card)=="number" and sgs.Sanguosha:getCard(card) or card
	local log = sgs.LogMessage()
	log.type = "$RecastCard"
   	log.arg = reason or ""
   	log.from = player
  	log.card_str = table.concat(sgs.QList2Table(card:getSubcards()),"+")
	local r = string.sub(log.arg,1,1)
	if r=="_" or r=="@" then
		log.type = "$RecastCard"..r
		log.arg = string.sub(reason,2,-1)
	end
	local room = player:getRoom()
    room:broadcastSkillInvoke("@recast")
	if r~="#" then room:sendLog(log) end
	if player:hasSkill(log.arg,true) then room:notifySkillInvoked(player,log.arg) end
	r = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST,player:objectName(),log.arg,"")
   	room:moveCardTo(card,player,nil,sgs.Player_DiscardPile,r,true)
	return player:drawCardsList(n or card:subcardsLength(),"recast")
end
function RandomList(rl)
	local tolist = {}
	if type(rl)=="table" then
		for _,t in ipairs(rl)do
			table.insert(tolist,t)
		end
    	while #tolist>0 do
	    	local t = tolist[math.random(1,#tolist)]
			table.removeOne(tolist,t)
			table.removeOne(rl,t)
	    	table.insert(rl,t)
    	end
	else
		for _,t in sgs.qlist(rl)do
			table.insert(tolist,t)
		end
    	while #tolist>0 do
	    	local t = tolist[math.random(1,#tolist)]
			table.removeOne(tolist,t)
	    	rl:removeOne(t)
	    	rl:append(t)
    	end
	end
	return rl
end
function BeMan(room,owner,dead)
	if type(owner)=="userdata" then owner = owner:objectName() end
	for _,p in sgs.qlist(room:getPlayers())do
		if p:objectName()==owner-- and (dead~=true or p:isAlive())
		then return p end
	end
	return nil
end
function dummyCard(name,suit,number,sn)
	if type(suit)=="string" then
		sn = suit
		suit = 6
	end
	local dc = sgs.Sanguosha:cloneCard(name or "slash", suit or 6, number or 0)
	if dc then
		if sn then dc:setSkillName(sn) end
		dc:deleteLater()
		return dc
	end
end
function ToData(self)
	if type(self)=="boolean" then
		return sgs.QVariant(self)
	end
	local data = sgs.QVariant()
	if type(self)=="table" then
		data:setStringList(table.concat(self,"|"))
	else
		data:setValue(self or "")
	end
	return data
end
function YijiPreview(self,player,cards,bool,reason)
	reason = reason or sgs.CardMoveReason_S_REASON_PREVIEW
	self = type(self)=="string" and self or self:objectName()
	local move = sgs.CardsMoveStruct(cards,player,nil,sgs.Player_PlaceHand,sgs.Player_PlaceTable,
	sgs.CardMoveReason(reason,player:objectName(),self,nil))
	local room = player:getRoom()
	if bool then
		local slash = dummyCard()
		for _,id in sgs.qlist(cards)do
			if room:getCardPlace(id)~=sgs.Player_PlaceTable
			and room:getCardPlace(id)~=sgs.Player_DrawPile
			then slash:addSubcard(id) end
		end
		room:moveCardTo(slash,nil,sgs.Player_PlaceTable)
		move = sgs.CardsMoveStruct(cards,nil,player,sgs.Player_PlaceTable,sgs.Player_PlaceHand,
		sgs.CardMoveReason(reason,player:objectName(),self,nil))
	end
	local moves = sgs.CardsMoveList()
	moves:append(move)
	local guojia = sgs.SPlayerList()
	guojia:append(player)
	room:notifyMoveCards(true,moves,false,guojia)
	room:notifyMoveCards(false,moves,false,guojia)
end
function PlayerHandcardNum(player,self,num)
	if self and type(self)~="string" then self = self:objectName() end
	local room = player:getRoom()
	local n = player:getHandcardNum()
	local msg = sgs.LogMessage()
	msg.type = "$PlayerHandcardNum"
	msg.from = player
	msg.arg = n
	msg.arg2 = num
	room:sendLog(msg)
	if n>num then room:askForDiscard(player,self,n-num,n-num)
	elseif num>n then room:drawCards(player,num-n,self) end
end
function Skill_msg(self,player,num)
	local room = player:getRoom()
	if type(self)~="string" then self = self:objectName() end
  	room:broadcastSkillInvoke(self,num or 0,player)
  	local msg = sgs.LogMessage()
	msg.type = "#Skill_msg"
   	msg.from = player
	msg.arg = self
  	room:sendLog(msg)
	room:notifySkillInvoked(player,self)
end

sgs.LoadTranslationTable{
	["$TransferMark"] = "%from 将 %arg2 枚 %arg 转移给 %to",
	["$DamageRevises1"] = "%from 受到的 %arg 点伤害%arg3至 %arg2 点",
	["$DamageRevises2"] = "%from 造成的 %arg 点伤害%arg3至 %arg2 点",
	["$DamageRevises0"] = "%from 防止了此次 %arg 点伤害",
	["Damage+"] = "增加",
	["Damage-"] = "减少",
	["$PlayerHandcardNum"] = "%from 将手牌数从 %arg 张调整为 %arg2 张",
	["$RecastCard_"] = "%from 执行“%arg”的效果，重铸了 %card",
	["$RecastCard@"] = "%from 发动“%arg”，重铸了 %card",
	["#Skill_msg"] = "%from 的“%arg”效果触发",
	["$SkillWakeTrigger"] = "%from 的 %arg 觉醒条件达成",
	["$PlayerChosen"] = "%from 执行“%arg”的效果，选择了 %to",
	["PlayerChosen0"] = "%src：请选择一名角色",
	["PlayerChosen1"] = "%src：你可以选择一名角色",
	["#ShimingSkillDoAnimate"] = "%from 的 %arg %arg2",
	["Successful"] = "使命成功",
	["Fail"] = "使命失败",
	["BreakCard"] = "销毁",
	["#PhaseExtra"] = "%from 将执行一个额外的 %arg",
	["$BreakCard"] = "%from 销毁了 %card",
	["$zhengsu0"] = "%from 执行 %arg 的结果为 %arg2",
	["$shifa"] = "%from 选择了“%arg3”的 %arg 回合为 %arg2 ，“%arg3”的效果将于第 %arg2 个回合结束后生效",
	["shifa"] = "施法",
	["$shifa0"] = "%from“%arg”的 %arg2 效果生效",
	["$bf_huangtian0"] = "%from 发动 %arg 的“%arg2”",
	["@Equip0lose"] = "武器栏",
	["@Equip1lose"] = "防具栏",
	["@Equip2lose"] = "+坐骑栏",
	["@Equip3lose"] = "-坐骑栏",
	["@Equip4lose"] = "宝物栏",
	["Player_Start"] = "准备阶段",
	["Player_Judge"] = "判定阶段",
	["Player_Draw"] = "摸牌阶段",
	["Player_Play"] = "出牌阶段",
	["Player_Discard"] = "弃牌阶段",
	["Player_Finish"] = "结束阶段",
	["basic_char"] = "基",
	["trick_char"] = "锦",
	["equip_char"] = "装",
	["zhengsu"] = "整肃",
	["zhengsu1"] = "擂进",
	["zhengsu2"] = "变阵",
	["zhengsu3"] = "鸣止",
	["zhengsu_successful"] = "成功",
	["zhengsu_fail"] = "失败",
	[":zhengsu1"] = "出牌阶段内，使用的牌点数递增且至少使用三张牌。",
	[":zhengsu2"] = "出牌阶段内，使用的牌花色均相同且至少使用两张牌。",
	[":zhengsu3"] = "弃牌阶段内，弃置的牌花色各不同且至少弃置两张牌。",
	[":&zhengsu+-+zhengsu1"] = "出牌阶段内，使用的牌点数递增且至少使用三张牌。",
	[":&zhengsu+-+zhengsu2"] = "出牌阶段内，使用的牌花色均相同且至少使用两张牌。",
	[":&zhengsu+-+zhengsu3"] = "弃牌阶段内，弃置的牌花色各不同且至少弃置两张牌。",
	["drawCards_2"] = "摸两张牌",
	["recover_1"] = "回复1点体力",
	["$zhengsu"] = "%from 选择执行 %arg 的 %arg2",
	["$jl_zhendian0"] = "%from 在“%arg”中选择了 %arg2",
	["bieshui"] = "背水",
	["Exchange:Exchange"] = "%src：是否与“%dest”中进行交换牌？",
	["Exchange0"] = "请选择牌交换至“%src”",
	["ExNihilo"] = "无中生有",
	["Dismantlement"] = "过河拆桥",
	["Nullification"] = "无懈可击",
	["Qizhengxiangsheng"] = "奇正相生",
	["Mantianguohai"] = "瞒天过海",
	["Tiaojiyanmei"] = "调剂盐梅",
	["Binglinchengxia"] = "兵临城下",
	["beishui_choice"] = "背水 %src",
	[":beishui_choice"] = "依次执行上面所有的选项",
	["shifa0"] = "X为%src且于%src个回合结束时执行",
	["$ov_baonieNum0"] = "%from 获得了 %arg 点 %arg2",
	["$ov_baonieNum1"] = "%from 消耗了 %arg 点 %arg2",
	["ov_baonieNum"] = "暴虐值",
	["$PlaceSpecial0"] = "%from 从 %to 的“%arg”中获得 %arg2 张牌 %card",
	["$PlaceSpecial1"] = "%from 从 %to 的“%arg”中获得 %arg2 张牌",
	["$wangxing"] = "%from“%arg3”选择“%arg”的值为 %arg2",
	["$wangxing0"] = "%from“%arg3”的“%arg2”效果触发，需弃置 %arg 张牌，否则扣减1点体力上限",
	["wangxing0"] = "%dest-妄行：请弃置%src张牌，否则将扣减1点体力上限",
	["wangxing"] = "妄行",
	["$targetsPindian0"] = "%from 为此次%arg2中唯一最大点数 %arg ，%from获得%arg2胜利",
	["$targetsPindian1"] = "此次%arg2中最大点数 %arg 重复，无人获得%arg2胜利",
	["MoveField0"] = "%src：请选择一名角色转移牌",
	["MoveField1"] = "%src：请选择一名角色成为此【%dest】转移的目标",
	["rebelish"] = "叛逆",
	["loyalish"] = "忠诚",
	["dilemma"] = "两难",
	["neutral"] = "未知",
	["DTjudge"] = "开始判定",
	["basic_card"] = "基本牌",
	["trick_card"] = "锦囊牌",
	["equip_card"] = "装备牌",
}

function ListI2C(intlist)
	local cs = sgs.CardList()
	for _,id in sgs.list(intlist)do
		cs:append(sgs.Sanguosha:getCard(id))
	end
	return cs
end
function ListC2I(cardlist)
	local ids = sgs.IntList()
	for _,c in sgs.list(cardlist)do
		ids:append(c:getEffectiveId())
	end
	return ids
end
function getPileSuitNum(Pile,suit)
	local suits = {}
	for _,c in sgs.list(Pile)do
		local s = c:getSuitString()
		if suit then if s==suit then table.insert(suits,c) end
		elseif not table.contains(suits,s) then table.insert(suits,s) end
	end
   	return #suits
end
function MovePlayerCard(player,players,Pile,reason,prompt)
	local room = player:getRoom()
	local totos = sgs.SPlayerList()
	for _,p in sgs.list(players)do
    	local can = false
		for _,c in sgs.qlist(p:getCards(Pile))do
    		can = true
			break
		end
		if can then
			totos:append(p)
		end
	end
	totos = room:askForPlayerChosen(player,totos,reason,prompt)
	local id = room:askForCardChosen(player,totos,Pile,reason)
	local card = sgs.Sanguosha:getCard(id)
	local place = room:getCardPlace(id)
	local index = -1
	if place==sgs.Player_PlaceEquip then
		index = card:getRealCard():toEquipCard():location()
	end
	local tos = sgs.SPlayerList()
	for _,p in sgs.qlist(room:getAlivePlayers())do
		if player:isProhibited(p,card) then continue end
		if index>-1 then
			if p:getEquip(index) then continue end
		end
		tos:append(p)
	end
	room:setTag("QiaobianTarget",ToData(totos))
	local to1 = room:askForPlayerChosen(player,tos,reason,prompt)
	local mx = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TRANSFER,player:objectName(),reason,"")
	if to1 then room:moveCardTo(card,totos,to1,place,mx) end
	room:removeTag("QiaobianTarget")
end
function Log_message(msg_type,from,to,cid,arg,arg2,arg3,arg4,arg5)
	local msg = sgs.LogMessage()
	msg.type = msg_type
	msg.from = from
	msg.to = to or sgs.SPlayerList()
	msg.card_str = type(cid)=="userdata" and cid:toString() or cid or "."
	msg.arg = arg or ""
	msg.arg2 = arg2 or ""
	msg.arg3 = arg3 or ""
	msg.arg4 = arg4 or ""
	msg.arg5 = arg5 or ""
	(from and from:getRoom() or msg.to:last():getRoom()):sendLog(msg)
end
function BreakCard(player,card)
	card = type(card)=="number" and sgs.Sanguosha:getCard(card) or card
	if card:getEffectiveId()<0 then return end
	local toids = sgs.IntList()
	for _,id in sgs.qlist(card:getSubcards())do
		toids:append(id)
	end
	local room = player:getRoom()
	local msg = sgs.LogMessage()
	msg.type = "$BreakCard"
	msg.from = player
	msg.card_str = table.concat(sgs.QList2Table(toids,"+"))
	room:sendLog(msg)
	for _,id in sgs.qlist(room:getTag("BreakCard"):toIntList())do
		if room:getCardPlace(id)==sgs.Player_PlaceTable
		then toids:append(id) end
	end
	room:setTag("BreakCard",ToData(toids))
	msg = sgs.CardMoveReason(sgs.CardMoveReason_S_MASK_BASIC_REASON,player:objectName(),"BreakCard","")
   	room:moveCardTo(card,nil,sgs.Player_PlaceTable,msg,true)
end
function SearchCard(player,card_names)
	local cs = sgs.CardList()
	local function SearchCardNames(c)
    	if type(card_names)=="table" then
			if table.contains(card_names,c:objectName())
			or table.contains(card_names,c:getClassName())
			then return true end
		elseif string.find(card_names,c:objectName())
		or string.find(card_names,c:getClassName())
		then return true end
	end
	local room = player:getRoom()
	for _,id in sgs.qlist(room:getDiscardPile())do
		local c = sgs.Sanguosha:getCard(id)
		if SearchCardNames(c) then cs:append(c) end
	end
   	for _,p in sgs.qlist(room:getAlivePlayers())do
		for _,c in sgs.list(p:getCards("ej"))do
			if SearchCardNames(c) then cs:append(c) end
		end
	end
	return cs
end
function ThrowEquipArea(self,player,cancel,invoke,n,x)
	if self and type(self)~="string" then self = self:objectName() end
	local choices = {}
	n = n or 0
	x = x or 4
	for i=n,x do
		if player:hasEquipArea(i) then
			table.insert(choices,"@Equip"..i.."lose")
		end
	end
	if #choices>0 and (not invoke or player:askForSkillInvoke(self)) then
		if cancel then table.insert(choices,"cancel") end
    	choices = player:getRoom():askForChoice(player,self,table.concat(choices,"+"))
    	if choices~="cancel" then
	        choices = tonumber(string.sub(choices,7,7))
			player:throwEquipArea(choices)
    	    return choices
	    end
	end
	return -1
end
function ObtainEquipArea(self,player,cancel,invoke,n,x)
	if self and type(self)~="string" then self = self:objectName() end
	local choices = {}
	n = n or 0
	x = x or 4
	for i=n,x do
		if player:hasEquipArea(i) then continue end
		table.insert(choices,"@Equip"..i.."lose")
	end
	if #choices>0 and (not invoke or player:askForSkillInvoke(self)) then
    	if cancel then table.insert(choices,"cancel") end
		choices = player:getRoom():askForChoice(player,self,table.concat(choices,"+"))
    	if choices~="cancel" then
	        choices = tonumber(string.sub(choices,7,7))
	        player:obtainEquipArea(choices)
        	return choices
		end
	end
	return -1
end
function GetCardPlace(source,to_select)
    if source:getHandcards():contains(to_select)
	then return 1 end
    if source:getEquips():contains(to_select)
	then return 2 end
    if source:getJudgingArea():contains(to_select)
	then return 3 end
	return -1
end
function PatternsCard(name,islist,derivative)
  	local cards = {}
	if type(name)=="table" then
		for _,n in ipairs(name)do
			local c = PatternsCard(n,islist,derivative)
			if type(c)=="table" then InsertList(cards,c)
			elseif c then return c end
		end
		return islist and cards
	elseif name:match(",")~=nil then
		for _,n in ipairs(name:split(","))do
			local c = PatternsCard(n,islist,derivative)
			if type(c)=="table" then InsertList(cards,c)
			else return c end
		end
		return islist and cards
	end
	for _,id in sgs.qlist(sgs.Sanguosha:getRandomCards(derivative==true))do
		local c = sgs.Sanguosha:getEngineCard(id)
		if c:objectName()==name or c:isKindOf(name) then
			if islist then table.insert(cards,c)
			else return c end
		end
	end
	return islist and cards
end
function MarkRevises(player,mark1,mark2)
	local room = player:getRoom()
	if mark1:endsWith("_lun") then
		local mark = mark1:split("_lun")
		local c_m = mark[1].."+"..mark2
		for _,m in ipairs(player:getMarkNames())do
			local n = player:getMark(m)
			if n<1 then continue end
			local to_m = m:split("_lun")
			if m:startsWith(mark[1])
			and m:endsWith("_lun") then
				c_m = to_m[1].."+"..mark2
				room:setPlayerMark(player,m,0)
				room:setPlayerMark(player,c_m.."_lun",n)
				return true
			end
		end
		room:addPlayerMark(player,c_m.."_lun")
		return true
	end
	local mark = mark1:split("-")
	local c_m = mark[1].."+"..mark2
	for _,m in ipairs(player:getMarkNames())do
		local n = player:getMark(m)
		if n<1 then continue end
		local to_m = m:split("-")
		if m:startsWith(mark[1])
		and (#mark<2 or to_m[#to_m]==mark[#mark]) then
			c_m = to_m[1].."+"..mark2
			if #mark>1 then c_m = c_m.."-"..mark[#mark] end
			room:setPlayerMark(player,m,0)
			room:setPlayerMark(player,c_m,n)
			return true
		end
	end
	if #mark>1 then c_m = c_m.."-"..mark[#mark] end
	room:addPlayerMark(player,c_m)
	return true
end
function TransferMark(player,target,name,n)
	n = math.min(n or 1,player:getMark(name))
	if n<1 then return end
   	local log = sgs.LogMessage()
   	log.type = "$TransferMark"
    log.from = player
    log.to:append(target)
 	log.arg = name
	if name:match("&")~=nil then
		log.arg = string.gsub(name,"&","")
	end
	if log.arg:match("+")~=nil then
		log.arg = log.arg:split("+")[1]
	end
 	log.arg2 = n
	local room = player:getRoom()
 	room:sendLog(log)
	room:removePlayerMark(player,name,n)
	room:addPlayerMark(target,name,n)
end
function ExchangePileCard(self,player,name,n,can_equipped,will,compulsory)
	local can_equipped,compulsory = can_equipped or false,compulsory or false
	if can_equipped and player:getCardCount()<1
	or player:getHandcardNum()<1 then return end
	if self and type(self)~="string" then self = self:objectName() end
	local room = player:getRoom()
	if compulsory or player:askForSkillInvoke("Exchange",sgs.QVariant("Exchange:"..self..":"..name),false) then
		local cids = player:getPile(name)
		local c,ids = dummyCard(),sgs.IntList()
		local guojia = sgs.SPlayerList()
		guojia:append(player)
		local reason = sgs.CardMoveReason_S_REASON_PREVIEW
		local move = sgs.CardsMoveStruct(cids,player,player,sgs.Player_PlaceSpecial,sgs.Player_PlaceHand,
		sgs.CardMoveReason(reason,player:objectName(),self,nil))
		local moves = sgs.CardsMoveList()
		moves:append(move)
		room:notifyMoveCards(true,moves,false,guojia)
		room:notifyMoveCards(false,moves,false,guojia)
		local x = n
		if will then x = 1 end
		local ns = room:askForExchange(player,self,n,x,can_equipped,"Exchange0:"..name,compulsory)
		move = sgs.CardsMoveStruct(cids,player,nil,sgs.Player_PlaceHand,sgs.Player_PlaceTable,
		sgs.CardMoveReason(reason,player:objectName(),self,nil))
		moves = sgs.CardsMoveList()
		moves:append(move)
		room:notifyMoveCards(true,moves,false,guojia)
		room:notifyMoveCards(false,moves,false,guojia)
		if ns and ns:subcardsLength()>0 then
			ids = dummyCard()
			for i,id in sgs.list(ns:getSubcards())do
				if cids:contains(id) then continue end
				ids:addSubcard(id)
			end
			for i,id in sgs.qlist(cids)do
				if ns:getSubcards():contains(id)
				then continue end
				c:addSubcard(id)
			end
			player:addToPile(name,ids)
			room:obtainCard(player,c)
		end
	end
end
function PreviewCards(self,player,cards,x,n,optional,prompt,throw)
	if cards:length()<1 then return end
	if self and type(self)~="string" then self = self:objectName() end
	local room,optional = player:getRoom(),optional or false
	local guojia = sgs.SPlayerList()
	guojia:append(player)
	local prompt = prompt or self
	local reason = sgs.CardMoveReason_S_REASON_PREVIEW
	local owner,place = room:getCardOwner(cards:at(0)),room:getCardPlace(cards:at(0))
	local move = sgs.CardsMoveStruct(cards,owner,player,place,sgs.Player_PlaceHand,
	sgs.CardMoveReason(reason,player:objectName(),self,nil))
	local moves = sgs.CardsMoveList()
	moves:append(move)
	room:notifyMoveCards(true,moves,false,guojia)
	room:notifyMoveCards(false,moves,false,guojia)
	local ns = table.concat(sgs.QList2Table(cards),",")
	player:setTag("PreviewCards",ToData(ns))
	if throw then ns = room:askForDiscard(player,self,x,n,true,optional,prompt,ns,self)
	else ns = room:askForExchange(player,self,x,n,true,prompt,optional,ns) end
	player:removeTag("PreviewCards")
	move = sgs.CardsMoveStruct(cards,player,nil,sgs.Player_PlaceHand,sgs.Player_PlaceTable,
	sgs.CardMoveReason(reason,player:objectName(),self,nil))
	moves = sgs.CardsMoveList()
	moves:append(move)
	room:notifyMoveCards(true,moves,false,guojia)
	room:notifyMoveCards(false,moves,false,guojia)
	return ns and ns:subcardsLength()>0 and ns
end
function CanToCard(card,from,to,tos)
	local plist = sgs.PlayerList()
	for _,p in sgs.list(tos or {})do
		plist:append(p)
	end
  	return card:targetFilter(plist,to,from)
end
function CardVisible(player,id,special)
	if type(id)~="number" then id = id:getEffectiveId() end
	local place = player:getRoom():getCardPlace(id)
	if place==sgs.Player_PlaceEquip or place==sgs.Player_PlaceJudge or place==sgs.Player_PlaceTable
	or place==sgs.Player_DiscardPile or place==sgs.Player_PlaceDelayedTrick then return true
	elseif special and place==sgs.Player_PlaceSpecial then
		place = player:getRoom():getCardOwner(id)
		return place:pileOpen(place:getPileName(id),player:objectName())
	end
end
function ThrowArea(player,n)
	if n==1 then
		local room = player:getRoom()
		local log = sgs.LogMessage()
		log.type = "#ThrowArea"
		log.from = player
		log.arg = "hand_area"
		room:sendLog(log)
		log = dummyCard()
		log:addSubcards(player:handCards())
		room:throwCard(log,nil)
		player:setTag("ThrowArea_"..n,sgs.QVariant(true))
		room:setPlayerMark(player,"@Handlose",1)
		return true
	elseif n==2 then
		player:throwJudgeArea()
		return true
	elseif n==3 then
		player:throwEquipArea()
		return true
	end
end
function ObtainArea(player,n)
	if n==1 then
		local room = player:getRoom()
		local log = sgs.LogMessage()
		log.type = "#ObtainArea"
		log.from = player
		log.arg = "hand_area"
		room:sendLog(log)
		player:setTag("ThrowArea_"..n,sgs.QVariant(false))
		room:setPlayerMark(player,"@Handlose",0)
		return true
	elseif n== 2 then
		player:obtainJudgeArea()
		return true
	elseif n==3 then
		player:obtainEquipArea()
		return true
	end
end
function GetStringLength(inputstr)
    local i,n = 1,0
    while type(inputstr)=="string" and #inputstr>0 do
        local count = 1
        local cur = string.byte(inputstr,i)
        if cur>239 then count = 4 -- 4字节字符
        elseif cur>223 then count = 3 -- 汉字
        elseif cur>128 then count = 2 -- 双字节字符
        else count = 1 end -- 单字节字符
        i = i+count
        n = n+1
        if i>#inputstr
		then break end
    end
    return n
end
function string:stringLength()
	return GetStringLength(self)
end
function ZhengsuChoice(player)
	local choices = {}
	for i = 1,3 do
		if player:getTag("zhengsu"..i):toBool() then continue end
		table.insert(choices,"zhengsu"..i)
	end
	if #choices<1 then return -1 end
	local room = player:getRoom()
	choices = room:askForChoice(player,"zhengsu",table.concat(choices,"+"))
	Log_message("$zhengsu",player,nil,nil,"zhengsu",choices)
	player:setTag(choices,ToData(true))
	room:setPlayerMark(player,"&zhengsu+-+"..choices,1)
	return tonumber(string.sub(choices,8,8))
end
function SetShifa(self,player,x)
	local room = player:getRoom()
	if self and type(self)~="string" then self = self:objectName() end
	if type(x)~="number" then x = room:askForChoice(player,"shifa","shifa0=1+shifa0=2+shifa0=3") end
	if x=="shifa0=1" then x = 1 elseif x=="shifa0=2" then x = 2 elseif x=="shifa0=3" then x = 3 end
    for t,m in ipairs(sgs.shifa_skills)do
		if m.name==self and m.playerId==player:objectName()
		then table.remove(sgs.shifa_skills,t) end
	end
	local shifa = {name=self,x=x,m=x,playerId=player:objectName()}
	table.insert(sgs.shifa_skills,shifa)
	room:setPlayerMark(player,"&"..self.."+-+shifa",x)
	Log_message("$shifa",player,nil,nil,"shifa",x,self)
	return shifa
end
sgs.ZhinangClassName = {"ExNihilo","Dismantlement","Nullification","Qizhengxiangsheng","Mantianguohai","Tiaojiyanmei","Binglinchengxia"}
function GainOvBaonieNum(target,n)
	n = tonumber(n)
	if n>0 then
		local x = math.min(n,5-target:getTag("ov_baonieNum"):toInt())
		if x<1 then return end
		Log_message("$ov_baonieNum0",target,nil,nil,x,"ov_baonieNum")
		x = target:getTag("ov_baonieNum"):toInt()+x
		target:setTag("ov_baonieNum",ToData(x))
		target:getRoom():setPlayerMark(target,"@ov_baonieNum",x)
	elseif n<0 then
		local x = math.min(-n,target:getTag("ov_baonieNum"):toInt())
		if x<1 then return end
		Log_message("$ov_baonieNum1",target,nil,nil,x,"ov_baonieNum")
		x = target:getTag("ov_baonieNum"):toInt()-x
		target:setTag("ov_baonieNum",ToData(x))
		target:getRoom():setPlayerMark(target,"@ov_baonieNum",x)
	end
end
function SetWangxing(self,player,x)
	local room = player:getRoom()
	if self and type(self)~="string" then self = self:objectName() end
	if type(x)~="number" then x = tonumber(room:askForChoice(player,"wangxing","1+2+3+4")) end
    for t,m in ipairs(sgs.wangxing_skills)do
		if m.name==self and m.playerId==player:objectName()
		then table.remove(sgs.wangxing_skills,t) end
	end
	local wangxing = {name=self,x=x,playerId=player:objectName()}
	table.insert(sgs.wangxing_skills,wangxing)
	room:setPlayerMark(player,"&"..self.."+-+wangxing-Clear",x)
	Log_message("$wangxing",player,nil,nil,"wangxing",x,self)
	return wangxing
end
function targetsPindian(self,player,targets)
	if self and type(self)~="string" then self = self:objectName() end
    local log = sgs.LogMessage()
	local to_names = {}
	for _,to in sgs.list(targets)do
		table.insert(to_names,to:objectName())
		log.to:append(to)
	end
	if log.to:isEmpty() then return {} end
    log.type = "#Pindian"
    log.from = player
	local room = player:getRoom()
    room:sendLog(log)
	player:setTag("targetsPindian_"..self,ToData(table.concat(to_names,"+")))
	local pd = sgs.PindianStruct()
	pd.from = player
	pd.reason = self
	local pd_to_card = {}
	local data = sgs.QVariant()
	for _,t in sgs.qlist(log.to)do
		pd.to = t
		pd.to_card = nil
		data:setValue(pd)
		room:getThread():trigger(sgs.AskforPindianCard,room,player,data)
		pd = data:toPindian()
		pd_to_card[t:objectName()] = pd.to_card
	end
	local pd_to_number = {}
	local moves = sgs.CardsMoveList()
	for _,t in sgs.qlist(log.to)do
		if not pd_to_card[t:objectName()] and not pd.from_card then
			local cs = room:askForPindianRace(player,t,self)
			if cs:length()<2 then continue end
			pd.from_card = cs:first()
			pd_to_card[t:objectName()] = cs:last()
		elseif not pd.from_card then
			pd.from_card = room:askForPindian(player,player,self)
		elseif not pd_to_card[t:objectName()] then
			pd_to_card[t:objectName()] = room:askForPindian(t,player,self)
		end
		if pd_to_card[t:objectName()] then
			pd_to_number[t:objectName()] = pd_to_card[t:objectName()]:getNumber()
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),t:objectName(),pd.reason,"")
			moves:append(sgs.CardsMoveStruct(pd_to_card[t:objectName()]:getEffectiveId(),nil,sgs.Player_PlaceTable,reason))
		end
	end
	if pd.from_card then
		pd.from_number = pd.from_card:getNumber()
		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),pd.reason,"")
		moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_PlaceTable,reason))
	end
	if moves:length()<2 then return {} end
	room:moveCardsAtomic(moves,true)
    log.type = "$PindianResult"
    log.from = pd.from
    log.card_str = pd.from_card:toString()
    room:sendLog(log)
	for _,t in sgs.qlist(log.to)do
		if pd_to_card[t:objectName()] then
			log.from = t
			log.card_str = pd_to_card[t:objectName()]:toString()
			room:sendLog(log)
		end
	end
	local numbers = {}
	for _,t in sgs.qlist(log.to)do
		pd.to_card = pd_to_card[t:objectName()]
		if not pd.to_card then continue end
		pd.to_number = pd_to_number[t:objectName()]
		pd.to = t
		data:setValue(pd)
		room:getThread():trigger(sgs.PindianVerifying,room,player,data)
		pd = data:toPindian()
		pd_to_number[t:objectName()] = pd.to_number
		table.insert(numbers,pd.to_number)
		if t~=log.to:last() then
			pd.from_number = pd.from_card:getNumber()
		else
			table.insert(numbers,pd.from_number)
		end
	end
	local maxNumbers = function(a,b)
		return a>b
	end
	table.sort(numbers,maxNumbers)
	local pd_ = {}
	pd_.from = pd.from
	pd_.reason = pd.reason
	pd_.from_card = pd.from_card
	pd_.from_number = pd.from_number
	pd_.to = sgs.SPlayerList()
	pd_.to_number = sgs.IntList()
	pd_.to_card = sgs.CardList()
	if numbers[1]==numbers[2] then
		pd_.success_owner = nil
		room:setEmotion(player,"no-success")
	elseif numbers[1]==pd.from_number then
		pd_.success_owner = player
		room:setEmotion(player,"success")
	end
	pd.success = player==pd_.success_owner
	for _,t in sgs.qlist(log.to)do
		if pd_to_card[t:objectName()] then
			if numbers[1]~=numbers[2] and pd_to_number[t:objectName()]==numbers[1] then
				room:setEmotion(t,"success")
				pd_.success_owner = t
			else
				room:setEmotion(t,"no-success")
			end
			pd_.to:append(t)
			pd_.to_number:append(pd_to_number[t:objectName()])
			pd_.to_card:append(pd_to_card[t:objectName()])
		end
	end
	room:getThread():delay()
	log.arg = numbers[1]
	log.arg2 = "pindian"
	if pd_.success_owner then
		log.type = "$targetsPindian0"
		log.from = pd_.success_owner
	else
		log.type = "$targetsPindian1"
	end
	room:sendLog(log)
	for _,t in sgs.qlist(log.to)do
		pd.to_card = pd_to_card[t:objectName()]
		if not pd.to_card then continue end
		pd.to_number = pd_to_number[t:objectName()]
		pd.to = t
		data:setValue(pd)
		room:getThread():trigger(sgs.Pindian,room,player,data)
	end
	moves = sgs.CardsMoveList()
	if pd.from_card and room:getCardPlace(pd.from_card:getEffectiveId())==sgs.Player_PlaceTable then
		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),pd.reason,"")
		moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
	end
	for _,t in sgs.qlist(log.to)do
		local c = pd_to_card[t:objectName()]
		if not c or room:getCardPlace(c:getEffectiveId())~=sgs.Player_PlaceTable then continue end
		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),t:objectName(),pd.reason,"")
		moves:append(sgs.CardsMoveStruct(c:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
	end
	room:moveCardsAtomic(moves,true)
	player:removeTag("targetsPindian_"..self)
	room:getThread():delay()
	return pd_
end
function InstallEquip(eid,player,self,to)
	local e = eid
	if type(eid)~="number" then eid = eid:getEffectiveId()
	else e = sgs.Sanguosha:getCard(eid) end
	if e:getTypeId()~=3 then return end
	local n = e:getRealCard():toEquipCard():location()
	to = to or player
	if not to:hasEquipArea(n) then return end
	local ton = to~=player and to:objectName() or ""
	self = type(self)=="string" and self or self and self:objectName() or ""
	local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT,player:objectName(),ton,self,"")
	local move1 = sgs.CardsMoveStruct(eid,to,sgs.Player_PlaceEquip,reason)
	e = to:getEquip(n)
	local moves = sgs.CardsMoveList()
	if e and e:getEffectiveId()~=eid then
		reason.m_reason = sgs.CardMoveReason_S_REASON_CHANGE_EQUIP
		moves:append(sgs.CardsMoveStruct(e:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
	end
	moves:append(move1)
	player:getRoom():moveCardsAtomic(moves,true)
	return true
end
function MoveFieldCard(self,player,flags,froms,tos)
	local room = player:getRoom()
	if self and type(self)~="string" then self = self:objectName() end
	local mfc = {reason = self,owner = player}
	mfc.flags = flags or "ej"
	froms = froms or sgs.SPlayerList()
	if froms:isEmpty() then
		for i,p in sgs.qlist(room:getAlivePlayers())do
			if p:getCards(mfc.flags):length()>0
			then froms:append(p) end
		end
	end
	if froms:isEmpty() then return end
	mfc.from = room:askForPlayerChosen(player,froms,self.."_from","MoveField0:"..self)
	room:doAnimate(1,player:objectName(),mfc.from:objectName())
	local noids = sgs.IntList()
	tos = tos or room:getAlivePlayers()
	for _,c in sgs.qlist(mfc.from:getCards(mfc.flags))do
		local has = true
		for _,p in sgs.list(tos)do
			if player:isProhibited(p,c) then continue end
			if c:getTypeId()==3 then
				if p:getEquip(c:getRealCard():toEquipCard():location())
				then continue end
			end
			has = false
		end
		if has then
			noids:append(c:getEffectiveId())
		end
	end
	noids = room:askForCardChosen(player,mfc.from,mfc.flags,self,false,sgs.Card_MethodNone,noids)
	if noids<0 then return end
	mfc.to_place = room:getCardPlace(noids)
	mfc.card = sgs.Sanguosha:getCard(noids)
	local canTos = sgs.SPlayerList()
	for _,p in sgs.list(tos)do
		if player:isProhibited(p,mfc.card) then continue end
		if mfc.to_place==sgs.Player_PlaceEquip then
			if p:getEquip(mfc.card:getRealCard():toEquipCard():location())
			then continue end
		end
		canTos:append(p)
	end
	mfc.to = room:askForPlayerChosen(player,canTos,self.."_to","MoveField1:"..self..":"..mfc.card:objectName())
	room:doAnimate(1,player:objectName(),mfc.to:objectName())
	canTos = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TRANSFER,player:objectName(),mfc.from:objectName(),self,"")
	room:moveCardTo(mfc.card,mfc.from,mfc.to,mfc.to_place,canTos)
	return mfc
end
function InsertList(list1,list2)
	if type(list1)=="table" then
		for _,l in sgs.list(list2)do
			table.insert(list1,l)
		end
	else
		for _,l in sgs.list(list2)do
			list1:append(l)
		end
	end
	return list1
end
function string:contains(substr)
	local len = string.len(substr)
	local x = string.len(self)-len
	for i=1,x do
		if(string.sub(self,i,len+i-1)==substr)
		then return true end
	end
	return self==substr
end
function qUp(n,...)
	for _,t in ipairs({...})do
		n = n+t
	end
	return n
end

function delayedPingdian(self,player,target,from_card)
	if self and type(self)~="string" then self = self:objectName() end
    local log = sgs.LogMessage()
    log.type = "#Pindian"
    log.from = player
	log.to:append(target)
	local room = player:getRoom()
    room:sendLog(log)
	local pd = sgs.PindianStruct()
	pd.from = player
	pd.from_card = from_card
	pd.reason = self
	pd.to = target
	pd.to_card = nil
	local data = sgs.QVariant()
	data:setValue(pd)
	if pd.from_card==nil then
		room:getThread():trigger(sgs.AskforPindianCard,room,player,data)
		pd = data:toPindian()
	end
	if pd.to_card==nil and pd.from_card==nil then
		local cs = room:askForPindianRace(player,pd.to,self)
		if cs:length()<2 then return end
		pd.from_card = cs:first()
		pd.to_card = cs:last()
	elseif pd.from_card==nil then
		pd.from_card = room:askForPindian(player,player,self)
	elseif pd.to_card==nil then
		pd.to_card = room:askForPindian(pd.to,player,self)
	end
	local moves = sgs.CardsMoveList()
	local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),pd.to:objectName(),pd.reason,"")
	if pd.to_card then
		pd.to_number = pd.to_card:getNumber()
		moves:append(sgs.CardsMoveStruct(pd.to_card:getEffectiveId(),nil,sgs.Player_PlaceTable,reason))
	end
	if pd.from_card then
		pd.from_number = pd.from_card:getNumber()
		moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_PlaceTable,reason))
	end
	if moves:length()<2 then return end
	pd.success = pd.from_number>pd.to_number
	room:moveCardsAtomic(moves,false)
	local pds = room:getTag("delayedPingdians"):toString():split("+")
	local dpr = {"delayedPingdian",pd.reason,pd.from:objectName(),pd.from_card:toString(),pd.to:objectName(),pd.to_card:toString()}
	table.insert(pds,table.concat(dpr,":"))
	room:setTag("delayedPingdians",ToData(table.concat(pds,"+")))
	data:setValue(pd)
	room:setTag(pds[#pds],data)
	room:getThread():delay()
	return pd
end
function verifyPindian(pd)
	if pd==nil then return end
	local room = pd.from:getRoom()
	local pds = room:getTag("delayedPingdians"):toString():split("+")
	local dpr = {"delayedPingdian",pd.reason,pd.from:objectName(),pd.from_card:toString(),pd.to:objectName(),pd.to_card:toString()}
	table.removeOne(pds,table.concat(dpr,":"))
	room:setTag("delayedPingdians",ToData(table.concat(pds,"+")))
    local log = sgs.LogMessage()
    log.type = "$PindianResult"
    log.from = pd.from
    log.card_str = pd.from_card:toString()
    room:sendLog(log)
	log.from = pd.to
	log.card_str = pd.to_card:toString()
	room:sendLog(log)
	local data = sgs.QVariant()
	data:setValue(pd)
	--pd.to_number = pd.to_card:getNumber()
	--pd.from_number = pd.from_card:getNumber()
	room:getThread():trigger(sgs.PindianVerifying,room,pd.from,data)
	pd = data:toPindian()
	pd.success = pd.from_number>pd.to_number--[[
	if pd.success then room:setEmotion(pd.from,"success")
	else room:setEmotion(pd.from,"no-success") end
	if pd.to_number>pd.from_number then room:setEmotion(pd.to,"success")
	else room:setEmotion(pd.to,"no-success") end]]
	local jsonLog = {
		16,
		pd.from:objectName(),
		pd.from_card:getEffectiveId(),
		pd.to:objectName(),
		pd.to_card:getEffectiveId(),
		pd.success,
		pd.reason
	}
	room:doBroadcastNotify(sgs.CommandType.S_COMMAND_LOG_EVENT,json.encode(jsonLog))
    log.type = pd.success and "#PindianSuccess" or "#PindianFailure"
	log.from = pd.from
	log.to:append(pd.to)
	room:sendLog(log)
	room:getThread():delay()
	data:setValue(pd)
	room:getThread():trigger(sgs.Pindian,room,pd.from,data)
	local moves = sgs.CardsMoveList()
	local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),pd.to:objectName(),pd.reason,"")
	if pd.from_card and room:getCardPlace(pd.from_card:getEffectiveId())==sgs.Player_PlaceTable then
		moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
	end
	if pd.to_card and room:getCardPlace(pd.to_card:getEffectiveId())==sgs.Player_PlaceTable then
		moves:append(sgs.CardsMoveStruct(pd.to_card:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
	end
	room:moveCardsAtomic(moves,true)
	data = sgs.QVariant("pindian:"..pd.reason..":"..pd.from:objectName()..":"..pd.from_card:getEffectiveId()..":"..pd.to:objectName()..":"..pd.to_card:getEffectiveId())
	room:getThread():trigger(sgs.ChoiceMade,room,pd.from,data)
	return pd
end

function SPlayerList(...)
	local aps = sgs.SPlayerList()
	for _,p in ipairs({...})do
		aps:append(p)
	end
	return aps
end
function MoveList(...)
	local mps = sgs.CardsMoveList()
	for _,m in ipairs({...})do
		mps:append(m)
	end
	return mps
end
function IntList(...)
	local ips = sgs.IntList()
	for _,id in ipairs({...})do
		ips:append(id)
	end
	return ips
end
function CardList(...)
	local cs = sgs.CardList()
	for _,c in ipairs({...})do
		cs:append(c)
	end
	return cs
end


--[[
化身特效错误
神杀未实现功能：
控制回合
额外武器栏
一张坐骑占两栏
蓄谋牌在判定区和移动时不可见
自动调用原画生成武将制图&&半身图
本体只有基础资源，音频、武将图和卡牌图都托管到gitee仓库，当需要调用时才从仓库下载对应文件来保存并显示，以节省体积
正式安卓版
在对局中增加座次
lua创建剧情模式闪退
用ai生成脚本从网络获取信息制作皮肤
mashu-ogg
mashu-translate
nosqicai-ogg
nosqicai-translate
hongyan-translate
xueyi-ogg
xueyi-translate
guixin-translate
feiying-ogg
feiying-translate
kuangbao-translate
wumou-translate
ruoyu-translate
caiwenji-death_ogg
juejing-translate
renjie-translate
baiyin-translate
lianpo-translate
masu-death_ogg
xinzhan-translate
zhaofu-ogg
zhaofu-translate
yj_xiahoushi-death_ogg
shizhi-ogg
shizhi-translate
ol_xinxianying-death_ogg
jixian-translate
liexian-translate
rouxian-translate
hexian-translate
qicai-ogg
qicai-translate
st_huaxiong-death_ogg
nos_lingtong-death_ogg
nos_zhangchunhua-death_ogg
nos_zhonghui-card_jpg
nos_zhonghui-death_ogg
noszhenggong-ogg
noszhenggong-translate
nosquanji-ogg
nosquanji-translate
nosbaijiang-ogg
nosbaijiang-translate
noszili-ogg
noszili-translate
nosyexin-ogg
nosyexin-translate
nospaiyi-ogg
nospaiyi-translate
nos_wangyi-death_ogg
nos_caochong-card_jpg
new_shencaocao-card_jpg
mobile_shenlvbu-full_jpg
mobile_shenlvbu-card_jpg
mobile_shenlvbu-death_ogg
mobilewumou-ogg
mobilewumou-translate
mobilewuqian-ogg
mobilewuqian-translate
new_shenzhaoyun-card_jpg
new_caozhen-card_jpg
new_caozhen-death_ogg
new_chenqun-card_jpg
new_chenqun-death_ogg
new_zhoucang-card_jpg
new_zhoucang-death_ogg
new_zhuhuan-card_jpg
new_caorui-card_jpg
new_caorui-death_ogg
new_caoxiu-card_jpg
new_caoxiu-death_ogg
qianju-ogg
qianju-translate
new_quancong-card_jpg
new_quancong-death_ogg
new_zhuzhi-card_jpg
new_zhuzhi-death_ogg
sp_diaochan-death_ogg
ol_sp_gongsunzan-card_jpg
ol_sp_gongsunzan-death_ogg
sp_sunshangxiang-death_ogg
sp_pangde-death_ogg
sp_caiwenji-death_ogg
sp_machao-death_ogg
sp_jiaxu-death_ogg
sp_zhenji-death_ogg
sp_shenlvbu-death_ogg
yanyu-ogg
yanyu-translate
xiaode-ogg
xiaode-translate
sp_ganfuren-death_ogg
shenzhi-translate
huangjinleishi-death_ogg
fulu-ogg
fulu-translate
zhuji-ogg
zhuji-translate
wuji-translate
fenxin-translate
mobile_sunru-death_ogg
yinshiy-ogg
yinshiy-translate
shichangshi-death_ogg
danggu-ogg
danggu-translate
mowang-ogg
mowang-translate
cs_zhangrang-death_ogg
cs_zhaozhong-death_ogg
cs_sunzhang-death_ogg
cs_bilan-death_ogg
cs_xiayun-death_ogg
cs_hanli-death_ogg
cs_lisong-death_ogg
cs_duangui-death_ogg
cs_guosheng-death_ogg
cs_gaowang-death_ogg
mobile_luyu-death_ogg
dingfa-ogg
shuxing-ogg
mobile_zhouyu-death_ogg
shouyue-ogg
dieyin-ogg
mobile_caoxing-death_ogg
jinchu-ogg
mobileanxian-ogg
_crossbow-ogg
_crossbow-translate
_eight_diagram-ogg
_eight_diagram-translate
_renwang_shield-ogg
_renwang_shield-translate
_silver_lion-ogg
_silver_lion-translate
_vine-ogg
_vine-translate
secondxing_ganning-death_ogg
xing_fazheng-death_ogg
cangjia-ogg
duohui-ogg
yueyuan-ogg
xing_wanglang-death_ogg
fuyu-ogg
zhanshi-ogg
juyi-translate
weizhong-translate
sp_dingfeng-death_ogg
sp_hetaihou-death_ogg
new_mobile_maliang-card_jpg
mobile_guanyinping-death_ogg
mobilexuehen-ogg
mobilexuehen-translate
mobilehuxiao-ogg
mobilehuxiao-translate
mobilewuji-ogg
mobilewuji-translate
zhenlve-ogg
zhenlve-translate
luoyan-ogg
luoyan-translate
timobileanxiang-ogg
timobileanxiang-translate
mobile_heqi-card_jpg
mobile_heqi-death_ogg
mobileqizhou-ogg
mobileqizhou-translate
new_mayunlu-card_jpg
new_mayunlu-death_ogg
mobile_zhaoxiang-card_jpg
mobile_zhaoxiang-death_ogg
mobile_weiwenzhugezhi-death_ogg
xiefang-ogg
xiefang-translate
zhengnan-translate
mobile_wangyun-death_ogg
mobile_baosanniang-card_jpg
mobile_baosanniang-death_ogg
mobile_zhanggong-card_jpg
mobile_zhanggong-death_ogg
juliao-ogg
juliao-translate
huaizi-ogg
huaizi-translate
new_lifeng-card_jpg
new_lifeng-death_ogg
_piliche-ogg
_piliche-translate
second_liuye-death_ogg
_secondpiliche-ogg
_secondpiliche-translate
second_zhuling-card_jpg
second_zhuling-death_ogg
chijiec-translate
mobile_jianggan-death_ogg
mobiledaoshu-ogg
daizui-ogg
_dagongche_jinji-ogg
_dagongche_jinji-translate
_dagongche_shouyu-ogg
_dagongche_shouyu-translate
mobile_huangzhu-death_ogg
chizhang-ogg
duanyang-ogg
mobile_simazhao-death_ogg
xiezheng-ogg
qiantun-ogg
weisi-ogg
zhaoxiong-ogg
dangyi-ogg
mobile_xiahoudun-death_ogg
mobile_zhoutai-card_jpg
mobile_zhoutai-death_ogg
mobile_wolong-death_ogg
mobilejilve-ogg
mobilejilve-translate
mobile_guanqiujian-death_ogg
mobileyicong-ogg
mobileyicong-translate
mobile_zhangyi-death_ogg
mobilefurong-ogg
mobile_caoxiu-death_ogg
mobileqingxi-ogg
mobile_jikang-death_ogg
mobilecanyun-ogg
mobilecanyun-translate
thirdmobilezhifubi-ogg
_ov_tiaojiyanmei-ogg
_ov_tiaojiyanmei-translate
_qizhengxiangsheng-ogg
_qizhengxiangsheng-translate
xin_shentaishici-death_ogg
xindulie-ogg
xindulie-translate
xinpowei-ogg
xinpowei-translate
xinshenzhuo-ogg
xinshenzhuo-translate
yong_shenmachao-death_ogg
yuli-ogg
tingwei-ogg
jimie-ogg
mobilemou_guohuai-death_ogg
mobilemoujingce-ogg
mobilemou_lvbu-death_ogg
mobilemouwushuang-ogg
mobilemouliyu-ogg
mobilemou_xiahouyuan-death_ogg
mobilemoushensu-ogg
mobilemoushensu-translate
mobilemouzhengzi-ogg
mobilemouzhengzi-translate
mobilemou_zhuran-death_ogg
mobilemouzhenwei-ogg
mobilemouheyuan-ogg
mouhongyan-ogg
mouhongyan-translate
mobilebs_lougui-death_ogg
mobilebs_chenjiao-death_ogg
bsqingyan-ogg
ceduan-ogg
mobilebs_zhonghui-death_ogg
bsshizhi-ogg
xiezhi-ogg
yunan-ogg
kechang-ogg
mobilebs_huanjie-death_ogg
bsgongmou-ogg
zhengshuo-ogg
mobilebs_zanghong-death_ogg
bsliezhi-ogg
bsjugu-ogg
ol_caocao-death_ogg
olhujia-ogg
olhujia-translate
ol_xiahoudun-death_ogg
olqingjian-ogg
olqingjian-translate
ol_liubei-death_ogg
oljijiang-ogg
oljijiang-translate
ol_zhangfei-card_jpg
ol_zhangfei-death_ogg
ol_zhaoyun-card_jpg
ol_zhaoyun-death_ogg
oljie_huangyueying-card_jpg
oljie_huangyueying-death_ogg
oljizhi-ogg
oljizhi-translate
olqicai-ogg
olqicai-translate
ol_sunquan-death_ogg
oljiuyuan-ogg
oljiuyuan-translate
ol_lvmeng-card_jpg
ol_lvmeng-death_ogg
keoljie_lvmeng-death_ogg
keoljie_huaxiong-card_jpg
keoljie_huaxiong-death_ogg
second_ol_zhangjiao-death_ogg
olhuangtian-ogg
olhuangtian-translate
ol_shenguanyu-death_ogg
second_ol_yuanshao-death_ogg
secondolxueyi-ogg
secondolxueyi-translate
ol_sunliang-death_ogg
ol_luzhi-death_ogg
ol_guanqiujian-death_ogg
ol_shenzhangliao-card_jpg
ol_shenzhangliao-death_ogg
oljiushi-ogg
oljie_yujin-death_ogg
ol_caozhi-death_ogg
oljie_chengpu-death_ogg
ollihuo-ogg
ollihuo-translate
olchunlao-ogg
olchunlao-translate
ol_bulianshi-death_ogg
ol_wangyi-death_ogg
olmiji-ogg
olmiji-translate
ol_guohuai-death_ogg
oljie_guanping-full_jpg
oljie_guanping-death_ogg
oljiejieyong-ogg
oljiejieyong-translate
oljie_sunluban-death_ogg
olzenhui-ogg
olzenhui-translate
oljiaojin-ogg
oljiaojin-translate
ol_wuyi-card_jpg
ol_wuyi-death_ogg
oljie_zhangsong-full_jpg
oljie_zhangsong-card_jpg
ol_liuchen-death_ogg
ol_sunxiu-death_ogg
oljie_xiahoushi-full_jpg
oljie_xiahoushi-death_ogg
oljieqianshi-ogg
oljieqianshi-translate
oljieyanyu-ogg
oljieyanyu-translate
oljie_caoxiu-death_ogg
oljieqianju-ogg
oljieqianju-translate
olqingxi-ogg
olqingxi-translate
oljie_qiancong-death_ogg
olyaoming-ogg
olyaoming-translate
olzhenshan-ogg
olzhenshan-translate
oljie_guohuanghou-death_ogg
oljiaozhao-ogg
oldanxin-ogg
oljie_xinxianying-death_ogg
oljiecaishi-ogg
oljiecaishi-translate
oljiezhongjian-ogg
oljiezhongjian-translate
qiangshou-ogg
qiangshou-translate
_sichengliangyu-ogg
_sichengliangyu-translate
_tiejixuanyu-ogg
_tiejixuanyu-translate
_feilunzhanyu-ogg
_feilunzhanyu-translate
qixian-ogg
qixian-translate
ol_guansuo-card_jpg
ol_guansuo-death_ogg
olzhengnan-translate
ol_baosanniang-death_ogg
ol_caochun-death_ogg
ol2_caochun-death_ogg
ol2shanjia-ogg
ol2shanjia-translate
second_caoshuang-death_ogg
second_panshu-card_jpg
second_panshu-death_ogg
jsp_machao-death_ogg
zhuiji-ogg
zhuiji-translate
cihuai-ogg
cihuai-translate
nuzhan-ogg
nuzhan-translate
newzhuiji-ogg
newzhuiji-translate
ol_new_spmachao-death_ogg
olnewzhuiji-ogg
olnewzhuiji-translate
olnewshichou-ogg
olnewshichou-translate
sp_guanyu-death_ogg
danji-translate
chixin-translate
suiren-translate
chongzhen-translate
ol_ii_caiwenji-death_ogg
olchenqing-ogg
olchenqing-translate
ol_sunhao-death_ogg
ol_sunluyu-death_ogg
ol2_sunluyu-card_jpg
ol2_sunluyu-death_ogg
olmeibu2-translate
olmumu2-translate
olzhixi-ogg
olzhixi-translate
zhihu-ogg
sp_zhugejin-death_ogg
ol_shixie-death_ogg
olbiluan-ogg
olbiluan-translate
ollixia-ogg
ollixia-translate
new_maliang-card_jpg
xunchen-death_ogg
ol_wangyun-death_ogg
second_ol_wangyun-death_ogg
sp_panfeng-death_ogg
ol_zhugedan-death_ogg
oljuyi-translate
olweizhong-translate
ol_fanchou-death_ogg
ol_tadun-death_ogg
sp_lingju-card_jpg
sp_lingju-death_ogg
spfenxin-ogg
spfenxin-translate
ol_xingcai-death_ogg
olshenxian-ogg
olshenxian-translate
ol_erqiao-death_ogg
olluoyan-ogg
olluoyan-translate
xiahui-ogg
xiahui-translate
ol_zhaoxiang-card_jpg
ol_zhaoxiang-death_ogg
second_huaman-death_ogg
new_zhangbao-card_jpg
new_zhangbao-death_ogg
jianjiehuoji-ogg
jianjiehuoji-translate
jianjielianhuan-ogg
jianjielianhuan-translate
jianjieyeyan-ogg
jianjieyeyan-translate
baobian-ogg
baobian-translate
sp_yuejin-death_ogg
litong-death_ogg
ol_heqi-card_jpg
ol_heqi-death_ogg
olqizhou-ogg
olqizhou-translate
second_gaolan-death_ogg
ol_furong-death_ogg
tielun-ogg
tielun-translate
ol_peixiu-death_ogg
maozhu-ogg
maozhu-translate
jinlan-ogg
jinlan-translate
budugen-death_ogg
kouchao-ogg
kouchao-translate
leiluan-translate
fuchao-translate
ol_xingdaorong-death_ogg
olxuhe-ogg
olxuhe-translate
ol_liuzhang-death_ogg
fengwei-ogg
fengwei-translate
zonghu-ogg
zonghu-translate
fanshi-death_ogg
zhuole-ogg
zhuole-translate
qiaowu-ogg
qiaowu-translate
qiaoxuan-death_ogg
tingji-ogg
tingji-translate
xuanliu-ogg
xuanliu-translate
dongyuan-death_ogg
hexu-ogg
hexu-translate
zheguang-ogg
zheguang-translate
chengen-ogg
chengen-translate
ol_liuye-death_ogg
pinghuan-ogg
pinghuan-translate
liaoyi-ogg
liaoyi-translate
_ol_piliche-ogg
_ol_piliche-translate
ol_cuiyuan-full_jpg
ol_cuiyuan-death_ogg
shutong-ogg
shutong-translate
ol_duanwei-full_jpg
ol_duanwei-card_jpg
taohuai-ogg
ol_huangfusong-death_ogg
yanjing-ogg
yanjing-translate
olfenyue-ogg
olfenyue-translate
ol_caojinyu-death_ogg
chunhui-ogg
chunhui-translate
xiacheng-ogg
xiacheng-translate
qiumu-ogg
qiumu-translate
tangtang-death_ogg
zexing-ogg
zexing-translate
olzhiyi-ogg
olzhiyi-translate
ol_mazhong-death_ogg
second_liuqi-death_ogg
secondtunjiang-ogg
ol_wangrong-death_ogg
makiol_zhangzhi-death_ogg
olmo_sunquan-death_ogg
quanyu-ogg
tianen-ogg
qiangang-ogg
olmo_zhangfei-death_ogg
zhuohun-ogg
zhuohun-translate
chenshi-ogg
chenshi-translate
jigu-translate
jiewan-translate
olmou_jvshou-death_ogg
guliang-ogg
guliang-translate
xutu-ogg
xutu-translate
bingcai-translate
lixian-translate
olmou_zhangxiu-death_ogg
olmou_guojia-death_ogg
dinglun-ogg
jieli-ogg
olquxi-ogg
olmou_dongzhao-death_ogg
shunji-ogg
olyishi-ogg
olmou_chengyu-death_ogg
liduan-ogg
liduan-translate
danchi-ogg
danchi-translate
olmou_tianfeng-death_ogg
olmouzhijian-ogg
olmouzhijian-translate
olxiaojie-ogg
olxiaojie-translate
olmou_zhurong-death_ogg
rence-ogg
yalian-ogg
_keolsizhaojian-ogg
_keolsizhaojian-translate
olmou_gongsunzan-death_ogg
olmoujiaodi-ogg
olmoujiaodi-translate
olmoubaojing-ogg
olmoubaojing-translate
tenyear_liubei-card_jpg
tenyear_guanyu-card_jpg
tenyear_guanyu-death_ogg
tenyear_zhangfei-card_jpg
tenyear_zhangfei-death_ogg
tenyear_zhaoyun-card_jpg
tenyear_zhaoyun-death_ogg
tenyear_huangyueying-card_jpg
tenyear_caocao-card_jpg
tenyear_caocao-death_ogg
tenyear_xiahoudun-card_jpg
tenyear_xiahoudun-death_ogg
tenyear_xuchu-card_jpg
tenyear_xuchu-death_ogg
tenyear_guojia-card_jpg
tenyear_guojia-death_ogg
tenyear_zhangliao-death_ogg
tenyear_huatuo-death_ogg
tenyear_lvbu-death_ogg
tenyear_diaochan-death_ogg
tenyear_huangzhong-death_ogg
tenyear_xiahouyuan-death_ogg
tenyear_caoren-death_ogg
tenyear_xiaoqiao-death_ogg
tenyear_zhangjiao-card_jpg
tenyear_zhangjiao-death_ogg
thmiji-ogg
tenyear_handang-death_ogg
tenyear_guohuai-death_ogg
tenyear_fuhuanghou-death_ogg
tenyear_caozhen-death_ogg
tenyear_zhangyi-death_ogg
secondtenyearshizhi-ogg
tenyear_gongsunyuan-death_ogg
qizhou-ogg
qizhou-translate
tenyear_baosanniang-card_jpg
tenyear_baosanniang-death_ogg
tenyearzhennan-ogg
second_tenyear_baosanniang-death_ogg
tenyear_zhaoxiang-card_jpg
tenyear_zhaoxiang-death_ogg
tenyear_guansuo-card_jpg
tenyear_guansuo-death_ogg
tenyearzhengnan-translate
tenyear_zhangqiying-death_ogg
tenyear_wanglang-death_ogg
wumiao_lukang-death_ogg
thshenduan-ogg
thshenduan-translate
thkegou-ogg
thkegou-translate
dixian-ogg
dixian-translate
thxing_zhangrang-death_ogg
duhai-ogg
lingse-ogg
thxing_yanliang-death_ogg
thjizhan-ogg
chuxia-ogg
thxing_zhangsong-full_jpg
thmou_xusheng-death_ogg
qinqiang-ogg
yizhen-ogg
thmou_liuzhang-death_ogg
thjutu-ogg
renshan-ogg
yizhi-ogg
thzhuitao-ogg
zhujun-death_ogg
second_liuhong-death_ogg
secondzhihu-ogg
tenyear_quyi-death_ogg
hanfu-death_ogg
panshi-ogg
second_caosong-death_ogg
second_zhangmiao-death_ogg
second_qiuliju-death_ogg
thsuishi-ogg
tenyear_fanchou-death_ogg
second_duanwei-death_ogg
sp_hejin-death_ogg
spyanhuo-ogg
tenyear_zhangrang-card_jpg
tenyear_zhangrang-death_ogg
zhaozhong-death_ogg
tenyear_sunluyu-death_ogg
tenyearzhixi-ogg
tenyearzhixi-translate
second_tenyear_sunluyu-death_ogg
tenyear_dongbai-death_ogg
tenyearxiahui-ogg
tenyearxiahui-translate
second_zhanghu-death_ogg
tenyearlongyuan-translate
qizi-ogg
tenyear_tangzi-death_ogg
th_sunziliufang-death_ogg
qinshen-ogg
weidang-ogg
yl_lequan-ogg
yl_lequan-translate
yl_huoxi-ogg
yl_huoxi-translate
yl_zhangqi-ogg
yl_zhangqi-translate
yl_yunxiang-ogg
yl_yunxiang-translate
liuchongluojun-death_ogg
minze-ogg
jini-ogg
manyi-ogg
manyi-translate
th_zhurong-death_ogg
manhou-ogg
tanluan-ogg
tenyear_wutugu-death_ogg
tenyear_xiahouba-death_ogg
tenyearbaobian-ogg
tenyearbaobian-translate
wangshuang-death_ogg
tenyear_liuzan-death_ogg
huzhun-death_ogg
zhantao-ogg
zhantao-translate
anjing-ogg
anjing-translate
tenyear_zhangbao-death_ogg
tenyear_guanlu-death_ogg
_hongduanqiang-ogg
_hongduanqiang-translate
_tianleiren-ogg
_tianleiren-translate
_shuibojian-ogg
_shuibojian-translate
_liecuidao-ogg
_liecuidao-translate
_hunduwanbi-ogg
_hunduwanbi-translate
th_chengyu-full_jpg
th_chengyu-card_jpg
th_chengyu-death_ogg
thspshefu-ogg
thspshefu-translate
tenyear_wangyun-death_ogg
_tenyearpiliche-ogg
_tenyearpiliche-translate
tenyear_zhugeguo-death_ogg
tenyear_xinxianying-death_ogg
tenyear_shixie-death_ogg
tenyear_sunhao-card_jpg
tenyear_sunhao-death_ogg
yuwei-ogg
liuxuan-full_jpg
liuxuan-card_jpg
tenyear_erqiao-death_ogg
second_fanyufeng-death_ogg
shawu-ogg
tenyear_zhugeke-death_ogg
tenyear_chenlin-card_jpg
tenyear_chenlin-death_ogg
tenyear_yangxiu-card_jpg
jilie-ogg
shouze-ogg
renwan-death_ogg
juanji-ogg
juanji-translate
renshuang-ogg
renshuang-translate
second_tangji-death_ogg
nhyinbing-ogg
nhyinbing-translate
nhhuoqi-ogg
nhhuoqi-translate
nhguizhu-ogg
nhguizhu-translate
nhxianshou-ogg
nhxianshou-translate
nhlundao-ogg
nhlundao-translate
nhguanyue-ogg
nhguanyue-translate
nhyanzheng-ogg
nhyanzheng-translate
xiongyi-translate
huoshui-ogg
huoshui-translate
heg_caopi-death_ogg
heg_zhenji-death_ogg
heg_zhugeliang-death_ogg
heg_huangyueying-death_ogg
heg_zhouyu-death_ogg
heg_xiaoqiao-death_ogg
heg_lvbu-death_ogg
heg_diaochan-death_ogg
heg_dengai-death_ogg
ziliang-ogg
ziliang-translate
heg_jiangwei-death_ogg
tianfu-ogg
tianfu-translate
jiangwanfeiyi-death_ogg
shengxi-ogg
shengxi-translate
shoucheng-ogg
shoucheng-translate
niaoxiang-translate
heg_madai-death_ogg
heg_sunce-death_ogg
yingyang-ogg
yingyang-translate
chenwudongxi-death_ogg
duanxie-ogg
fenming-ogg
fengshi-ogg
kof_nos_zhangliao-death_ogg
koftuxi-ogg
koftuxi-translate
kof_nos_xuchu-death_ogg
xiechan-ogg
xiechan-translate
kof_zhenji-death_ogg
kof_xiahouyuan-death_ogg
suzi-ogg
suzi-translate
kof_nos_liubei-death_ogg
renwang-ogg
renwang-translate
kof_nos_guanyu-death_ogg
huwei-ogg
huwei-translate
kof_nos_huangyueying-death_ogg
cangji-ogg
cangji-translate
kof_huangzhong-death_ogg
kofliegong-ogg
kofliegong-translate
kof_weiyan-death_ogg
kofkuanggu-ogg
kofkuanggu-translate
kof_jiangwei-death_ogg
kof_menghuo-death_ogg
kof_zhurong-death_ogg
kof_nos_lvmeng-death_ogg
shenju-ogg
shenju-translate
botu-ogg
botu-translate
kof_nos_daqiao-death_ogg
wanrong-ogg
wanrong-translate
kof_nos_huatuo-death_ogg
puji-ogg
puji-translate
kof_nos_diaochan-death_ogg
pianyi-ogg
pianyi-translate
niujin-death_ogg
cuorui-ogg
cuorui-translate
liewei-ogg
liewei-translate
hansui-death_ogg
niluan-ogg
niluan-translate
vs_nos_xiahoudun-card_jpg
vs_nos_xiahoudun-death_ogg
vsganglie-ogg
vsganglie-translate
vs_nos_guanyu-death_ogg
vs_nos_zhaoyun-death_ogg
vs_nos_lvbu-death_ogg
leitong-death_ogg
wulan-death_ogg
jgjingfan-ogg
jgjingfan-translate
jgzhenxi-ogg
jgzhenxi-translate
jgfanshi-ogg
jgfanshi-translate
jgleili-ogg
jgleili-translate
jgfengxing-ogg
jgfengxing-translate
jgjueji-ogg
jgjueji-translate
jg_soul_zhangliao-death_ogg
jgjiaoxie-ogg
jgjiaoxie-translate
jgshuailing-ogg
jgshuailing-translate
jg_soul_xiahoudun-death_ogg
jgbashi-ogg
jgbashi-translate
jgdanjing-ogg
jgdanjing-translate
jgtongjun-ogg
jgtongjun-translate
jg_soul_dianwei-death_ogg
jgyingji-ogg
jgyingji-translate
jgzhene-ogg
jgzhene-translate
jgweizhu-ogg
jgweizhu-translate
jg_soul_yujin-death_ogg
jghanjun-ogg
jghanjun-translate
jgpigua-ogg
jgpigua-translate
jg_machine_tuntianchiwen-death_ogg
jgjiguan-ogg
jgjiguan-translate
jgtanshi-ogg
jgtanshi-translate
jgtunshi-ogg
jgtunshi-translate
jg_machine_shihuosuanni-death_ogg
jglianyu-ogg
jglianyu-translate
jg_machine_fudibian-death_ogg
jgdidong-ogg
jgdidong-translate
jg_machine_lieshiyazi-death_ogg
jgdixian-ogg
jgdixian-translate
jgqinzhen-ogg
jgqinzhen-translate
jg_soul_zhugeliang-death_ogg
jgbiantian-ogg
jgbiantian-translate
jgjingmiao-ogg
jgjingmiao-translate
jgyuhuo-ogg
jgyuhuo-translate
jg_soul_guanyu-death_ogg
jgxiaorui-ogg
jgxiaorui-translate
jghuchen-ogg
jghuchen-translate
jgtianjiang-ogg
jgtianjiang-translate
jg_soul_zhaoyun-death_ogg
jgfengjian-ogg
jgfengjian-translate
jgkeding-ogg
jgkeding-translate
jglongwei-ogg
jglongwei-translate
jg_soul_zhangfei-death_ogg
jgmengwu-ogg
jgmengwu-translate
jghupo-ogg
jghupo-translate
jgshuhun-ogg
jgshuhun-translate
jg_soul_huangzhong-death_ogg
jgqixian-ogg
jgqixian-translate
jgjinggong-ogg
jgjinggong-translate
jg_machine_yunpingqinglong-death_ogg
jgmojian-ogg
jgmojian-translate
jg_machine_jileibaihu-death_ogg
jgbenlei-ogg
jgbenlei-translate
jg_machine_lingjiaxuanwu-death_ogg
jglingyu-ogg
jglingyu-translate
jg_machine_chiyuzhuque-death_ogg
jgtianyun-ogg
jgtianyun-translate
boss_chi-death_ogg
bossguimei-ogg
bossguimei-translate
bossdidong-ogg
bossdidong-translate
bossshanbeng-ogg
bossshanbeng-translate
boss_mei-death_ogg
bossbeiming-ogg
bossbeiming-translate
boss_wang-death_ogg
bossluolei-ogg
bossluolei-translate
boss_liang-death_ogg
bossguihuo-ogg
bossguihuo-translate
bossmingbao-ogg
bossmingbao-translate
boss_niutou-death_ogg
bossbaolian-ogg
bossbaolian-translate
bossmanjia-ogg
bossmanjia-translate
bossxiaoshou-ogg
bossxiaoshou-translate
boss_mamian-death_ogg
bossguiji-ogg
bossguiji-translate
bosslianyu-ogg
bosslianyu-translate
boss_heiwuchang-death_ogg
bosstaiping-ogg
bosstaiping-translate
bosssuoming-ogg
bosssuoming-translate
bossxixing-ogg
bossxixing-translate
boss_baiwuchang-death_ogg
bossqiangzheng-ogg
bossqiangzheng-translate
bosszuijiu-ogg
bosszuijiu-translate
boss_luocha-death_ogg
bossqushou-ogg
bossqushou-translate
boss_yecha-death_ogg
bossmojian-ogg
bossmojian-translate
bossdanshu-ogg
bossdanshu-translate
wz_nos_daqiao-death_ogg
wz_xiaoqiao-death_ogg
pr_shencaocao-death_ogg
pr_nos_simayi-death_ogg
xd_shenzhangfei-death_ogg
xdbaohe-ogg
xdbaohe-translate
xdrenhai-ogg
xdrenhai-translate
xdtiantong-ogg
xdtiantong-translate
xd_shenzhangjiao-death_ogg
xdyifu-ogg
xdyifu-translate
xdtianjie-ogg
xdtianjie-translate
xd_shenjiaxu-death_ogg
xdjiandai-ogg
xdjiandai-translate
xdfangchan-ogg
xdfangchan-translate
xdjuemei-ogg
xdjuemei-translate
xdluoshu-ogg
xdluoshu-translate
_wuqibingfa-ogg
_wuqibingfa-translate
xdfenbo-ogg
xdfenbo-translate
huoyan-ogg
huoyan-translate
ddz_jingubang-ogg
ddz_jingubang-translate
ddz_taoshen-death_ogg
nutao-ogg
nutao-translate
ddz_shenzhaoyun-death_ogg
gdjuejing-ogg
gdjuejing-translate
gdlonghun-translate
zhanjian-ogg
zhanjian-translate
ddz_wuyi-death_ogg
ddzbenxi-ogg
ddzbenxi-translate
ddz_wuming-death_ogg
chushan-ogg
chushan-translate
ddz_liuxiecaojie-death_ogg
juanlv-ogg
juanlv-translate
qixin-ogg
qixin-translate
ddz_erxun-death_ogg
zhinang-ogg
zhinang-translate
gouzhu-ogg
gouzhu-translate
shenji-translate
ddz_yuanshaoyuanshu-death_ogg
lieti-ogg
lieti-translate
shigong-ogg
shigong-translate
luankui-ogg
luankui-translate
as_fuhuanghou-death_ogg
as_jiben-death_ogg
as_fuwan-death_ogg
as_mushun-death_ogg
as_liuxie-death_ogg
as_lingju-death_ogg
zhuyin-death_ogg
xiongshou-ogg
xiongshou-translate
hundun-death_ogg
wuzang-ogg
wuzang-translate
xiangde-ogg
xiangde-translate
yinzei-ogg
yinzei-translate
qiongqi-death_ogg
zhue-ogg
zhue-translate
futai-ogg
futai-translate
yandu-ogg
yandu-translate
taowu-death_ogg
mingwan-ogg
mingwan-translate
nitai-ogg
nitai-translate
luanchang-ogg
luanchang-translate
taotie-death_ogg
tanyu-ogg
tanyu-translate
cangmu-ogg
cangmu-translate
jicai-ogg
jicai-translate
yingzhao-death_ogg
yaoshou-ogg
yaoshou-translate
fengdong-ogg
fengdong-translate
boss_xunyou-ogg
boss_xunyou-translate
sipu-ogg
sipu-translate
xiangliu-death_ogg
duqu-ogg
duqu-translate
jiushou-ogg
jiushou-translate
echou-ogg
echou-translate
zhuyan-death_ogg
bingxian-ogg
bingxian-translate
juyuan-ogg
juyuan-translate
boss_xushi-ogg
boss_xushi-translate
bifang-death_ogg
boss_zhaohuo-ogg
boss_zhaohuo-translate
honglian-ogg
honglian-translate
boss_yanyu-ogg
boss_yanyu-translate
godlai_zhangji-death_ogg
mojun-ogg
mojun-translate
jielve-ogg
jielve-translate
godlai_longxiang-death_ogg
longying-ogg
longying-translate
godlai_fanchou-death_ogg
fangong-ogg
fangong-translate
godlai_huben-death_ogg
huying-ogg
huying-translate
godlai_niufudongxie-death_ogg
boss_tunjun-ogg
boss_tunjun-translate
jiaoxia-ogg
jiaoxia-translate
godlai_fengyao-death_ogg
boss_fengying-ogg
boss_fengying-translate
godlai_dongyue-death_ogg
kuangxi-ogg
kuangxi-translate
godlai_baolve-death_ogg
baoying-ogg
baoying-translate
godlai_lijue-death_ogg
yangwu-ogg
yangwu-translate
godlai_guosi-death_ogg
yanglie-ogg
yanglie-translate
godlai_feixiong_left-death_ogg
jingqi-ogg
jingqi-translate
godlai_feixiong_right-death_ogg
ruiqi-ogg
ruiqi-translate
shenlvbu1-death_ogg
jingjia-ogg
jingjia-translate
bossaozhan-ogg
bossaozhan-translate
xiuluo-ogg
xiuluo-translate
tw_caocao-death_ogg
tw_simayi-death_ogg
tw_xiahoudun-death_ogg
tw_zhangliao-death_ogg
tw_xuchu-death_ogg
tw_guojia-death_ogg
tw_zhenji-death_ogg
tw_liubei-death_ogg
tw_guanyu-death_ogg
tw_zhangfei-death_ogg
tw_zhugeliang-death_ogg
tw_zhaoyun-death_ogg
tw_machao-death_ogg
tw_huangyueying-death_ogg
tw_sunquan-death_ogg
tw_ganning-death_ogg
tw_lvmeng-death_ogg
tw_huanggai-death_ogg
tw_zhouyu-death_ogg
tw_daqiao-death_ogg
tw_luxun-death_ogg
tw_sunshangxiang-death_ogg
tw_huatuo-death_ogg
tw_lvbu-death_ogg
tw_diaochan-death_ogg
tw_xiaoqiao-death_ogg
tw_yuanshu-death_ogg
twyj_xiahouba-death_ogg
yinqin-ogg
yinqin-translate
twbaobian-ogg
twbaobian-translate
twyj_zumao-death_ogg
tijin-ogg
tijin-translate
twyj_caoang-death_ogg
xiaolian-ogg
xiaolian-translate
kuiwei-translate
yanzheng-translate
manjuan-translate
zuixiang-translate
dahe-translate
mouduan-translate
shichou-translate
diy_simazhao-death_ogg
diy_wangyuanji-death_ogg
fuluan-ogg
fuluan-translate
shude-translate
diy_liuxie-death_ogg
diy_gongsunzan-death_ogg
diyyicong-ogg
diyyicong-translate
diy_zhugeke-death_ogg
zhiba_sunquan-death_ogg
wuxing_zhugeliang-death_ogg
super_guanxing-translate
gaodayihao-death_ogg
super_yuanshu-death_ogg
super_yongsi-translate
super_caoren-death_ogg
super_jushou-translate
nobenghuai_dongzhuo-death_ogg
sujiang-death_ogg
sujiangf-death_ogg
shicai-ogg
wis_shuijing-death_ogg
neo_xiahoudun-full_jpg
neo_xiahoudun-death_ogg
neoganglie-ogg
neoganglie-translate
neo_xuchu-full_jpg
neo_xuchu-death_ogg
neoluoyi-ogg
neoluoyi-translate
neo_caoren-full_jpg
neo_caoren-death_ogg
neojushou-translate
neo_guanyu-death_ogg
neo_zhangfei-death_ogg
tannang-ogg
tannang-translate
neo_zhaoyun-death_ogg
neo_zhouyu-full_jpg
neo_zhouyu-death_ogg
neofanjian-ogg
neofanjian-translate
neo_gongsunzan-full_jpg
neo_gongsunzan-death_ogg
yt_caochong-death_ogg
liqian-ogg
liqian-translate
shenjun-ogg
shenjun-translate
shenli-ogg
ytzhenwei-ogg
yh_zhangwenyuan-death_ogg
yhshecuo-ogg
yhshecuo-translate
yh_sunquan-death_ogg
yhyingfu-ogg
yhyingfu-translate
yhnabi-ogg
yhnabi-translate
yhhuanglong-ogg
yhhuanglong-translate
yh_liuguanzhang-death_ogg
yhyijie-ogg
yhyijie-translate
yhxinghan-ogg
yhxinghan-translate
yh_chenshou-death_ogg
yhzhushi-ogg
yhzhushi-translate
yhqubi-ogg
yhqubi-translate
yhshijin-ogg
yhshijin-translate
yh_zhugeliang-death_ogg
yhbianzhan-ogg
yhbianzhan-translate
yhjifeng-ogg
yhjifeng-translate
yh_wangfan-death_ogg
yhhuntian-ogg
yhhuntian-translate
yhceri-ogg
yhceri-translate
yh_caocao-death_ogg
yhsancai-ogg
yhsancai-translate
yhjuyi-ogg
yhjuyi-translate
yh_xunyu-death_ogg
yhhanjie-ogg
yhhanjie-translate
yhjuxian-ogg
yhjuxian-translate
yh_zhanghua-death_ogg
yhdujian-ogg
yhdujian-translate
yhbuque-ogg
yhbuque-translate
yhchenzhen-ogg
yhchenzhen-translate
yh_liushan-death_ogg
yhsigong-ogg
yhsigong-translate
yhxijian-ogg
yhxijian-translate
yh_shenxuchu-death_ogg
yhboben-ogg
yhboben-translate
yhhankai-ogg
yhhankai-translate
yh_shenmachao-death_ogg
yhfeisha-ogg
yhfeisha-translate
yhjuantu-ogg
yhjuantu-translate
yhquanwang-ogg
yhquanwang-translate
yhchouxi-ogg
yhchouxi-translate
yh_nvzhuangsimayi-death_ogg
yhchenwen-ogg
yhchenwen-translate
yhshouzhuang-ogg
yhshouzhuang-translate
yhpodi-ogg
yhpodi-translate
yh_dingfuren-death_ogg
yhduwei-ogg
yhduwei-translate
yhsiku-ogg
yhsiku-translate
yh_cuifuren-death_ogg
yhqingsi-ogg
yhqingsi-translate
yhchuzhu-ogg
yhchuzhu-translate
yh_liumu-death_ogg
yhhuairen-ogg
yhhuairen-translate
yhyuren-ogg
yhyuren-translate
yh_zhupeilan-death_ogg
yhrangwei-ogg
yhrangwei-translate
yhposi-ogg
yhposi-translate
yh_sunlubansunluyu-death_ogg
yhxiaoyun-ogg
yhxiaoyun-translate
yhmeiying-ogg
yhmeiying-translate
yh_liufuren-death_ogg
yhkudu-ogg
yhkudu-translate
yhkunmo-ogg
yhkunmo-translate
yhtanyou-ogg
yhtanyou-translate
yh_zhenji-death_ogg
yhbozhi-ogg
yhbozhi-translate
yhjixiang-ogg
yhjixiang-translate
yh_jiananfeng-death_ogg
yhguidu-ogg
yhguidu-translate
yhdaobi-ogg
yhdaobi-translate
yhshanhai-ogg
yhshanhai-translate
yh_weihuacun-death_ogg
yhyanglian-ogg
yhyanglian-translate
yhxiandao-ogg
yhxiandao-translate
yh_shenerqiao-death_ogg
yhqizu-ogg
yhqizu-translate
yhshoulu-ogg
yhshoulu-translate
yh_shencaiwenji-death_ogg
yhqupai-ogg
yhqupai-translate
yhyange-ogg
yhyange-translate
mt_wenhui-death_ogg
mtliaoshi-ogg
mtliaoshi-translate
mttongyi-ogg
mttongyi-translate
mt_xiahouba-death_ogg
mtxianzheng-ogg
mtxianzheng-translate
mtnianchou-ogg
mtnianchou-translate
mt_zhugeshang-card_jpg
mt_zhugeshang-death_ogg
mtjieli-ogg
mtjieli-translate
mtfuyi-ogg
mtfuyi-translate
mt_luoxian-death_ogg
mtzhongyi-ogg
mtzhongyi-translate
mt_zhaoshuang-death_ogg
mtweiqie-ogg
mtweiqie-translate
mtguanda-ogg
mtguanda-translate
mt_weizhao-death_ogg
mtzhilie-ogg
mtzhilie-translate
mtchuanjiu-ogg
mtchuanjiu-translate
mt_liubei-death_ogg
mtdianpei-ogg
mtdianpei-translate
mtrenyi-ogg
mtrenyi-translate
mt_zhurong-death_ogg
mtfeiren-ogg
mtfeiren-translate
mtfuzhan-ogg
mtfuzhan-translate
mt_simayan-death_ogg
mtrenyu-ogg
mtrenyu-translate
mtfengshang-ogg
mtfengshang-translate
mtjiawei-ogg
mtjiawei-translate
mt_wangjun-death_ogg
mtguzhao-ogg
mtguzhao-translate
mt_shenzhouyu-death_ogg
mtguqu-ogg
mtguqu-translate
mtlunhuan-ogg
mtlunhuan-translate
mt_shencaopi-death_ogg
mtjiye-ogg
mtjiye-translate
mtzhihe-ogg
mtzhihe-translate
mtwenqi-ogg
mtwenqi-translate
mt_zhugedan-death_ogg
mtyanyi-ogg
mtyanyi-translate
mtjishi-ogg
mtjishi-translate
mtyitao-ogg
mtyitao-translate
mt_mengda-death_ogg
mtjuyuan-ogg
mtjuyuan-translate
mtfupan-ogg
mtfupan-translate
mt_zhangyan-death_ogg
mtfeiyan-ogg
mtfeiyan-translate
mt_liuling-death_ogg
mtjiukuang-ogg
mtjiukuang-translate
mtzongqing-ogg
mtzongqing-translate
mt_zhangwen-death_ogg
mtzanzhang-ogg
mtzanzhang-translate
mthongya-ogg
mthongya-translate
mt_sunfuren-death_ogg
mtyinglve-ogg
mtyinglve-translate
mtxianding-ogg
mtxianding-translate
mt_luji-death_ogg
mtwanghe-ogg
mtwanghe-translate
mtchunzu-ogg
mtchunzu-translate
mt_zhugejun-death_ogg
mtbishi-ogg
mtbishi-translate
mtchushi-ogg
mtchushi-translate
mt_limi-death_ogg
mtjijing-ogg
mtjijing-translate
mtbiancai-ogg
mtbiancai-translate
mtchenxiao-ogg
mtchenxiao-translate
mt_liuyuan-death_ogg
mtzhulu-ogg
mtzhulu-translate
mtzhengwang-ogg
mtzhengwang-translate
mtzhuizun-ogg
mtzhuizun-translate
mt_shendiaochan-full_jpg
if_liuxie-death_ogg
ifanxu-ogg
ifanxu-translate
ifmishou-ogg
ifmishou-translate
ifdianbian-ogg
ifdianbian-translate
ifpiyong-ogg
ifpiyong-translate
if_pangtong-death_ogg
ifxiance-ogg
ifxiance-translate
ifzhenshi-ogg
ifzhenshi-translate
ifjiusuo-ogg
ifjiusuo-translate
if_zhouyu-death_ogg
ifyinglve-ogg
ifyinglve-translate
ifbihe-ogg
ifbihe-translate
if_zhangjiao-death_ogg
ifshiji-ogg
ifshiji-translate
ifanjie-ogg
ifanjie-translate
iflitian-ogg
iflitian-translate
ifhuangchu-ogg
ifhuangchu-translate
_iffeileijia-ogg
_iffeileijia-translate
if_liushan-death_ogg
ifrenli-ogg
ifrenli-translate
ifmingduan-ogg
ifmingduan-translate
ifsixiang-ogg
ifsixiang-translate
ifjizhi-ogg
ifjizhi-translate
if_guanyu-death_ogg
ifhantian-ogg
ifhantian-translate
ifshenfeng-ogg
ifshenfeng-translate
if_liubei-death_ogg
ifxiechang-ogg
ifxiechang-translate
iftianmin-ogg
iftianmin-translate
ifjianxiao-ogg
ifjianxiao-translate
if_lvbu-death_ogg
ifshenwu-ogg
ifshenwu-translate
ifbashi-ogg
ifbashi-translate
if_liuhong-death_ogg
ifyinjue-ogg
ifyinjue-translate
ifbaqi-ogg
ifbaqi-translate
ifhuanghuang-ogg
ifhuanghuang-translate
if_caopi-death_ogg
iftunshi-ogg
iftunshi-translate
iftianwei-ogg
iftianwei-translate
ifxiongzheng-ogg
ifxiongzheng-translate
if_caocao-death_ogg
ifejiang-ogg
ifejiang-translate
ifpini-ogg
ifpini-translate
iflianque-ogg
iflianque-translate
if_fazheng-death_ogg
ifmoran-ogg
ifmoran-translate
ifjilve-ogg
ifjilve-translate
ifbujia-ogg
ifbujia-translate
zombie-death_ogg
xunmeng-ogg
xunmeng-translate
ganran-ogg
ganran-translate
zaibian-ogg
zaibian-translate
ge_zhuque-death_ogg
ge_shenyi-ogg
ge_fentian-ogg
ge_zhurong-death_ogg
ge_xingxia-ogg
ge_yanling-death_ogg
ge_huihuo-ogg
ge_furan-ogg
ge_yandi-death_ogg
ge_shenen-ogg
ge_chiyi-ogg
ge_qinglong-death_ogg
ge_tengyun-ogg
ge_goumang-death_ogg
ge_buchun-ogg
ge_shujing-death_ogg
ge_cuidu-ogg
ge_zhongdu-ogg
ge_taihao-death_ogg
ge_qingyi-ogg
ge_baihu-death_ogg
ge_kuangxiao-ogg
ge_kuangxiao-translate
ge_rushou-death_ogg
xingqiu-ogg
xingqiu-translate
jiding-ogg
jiding-translate
ge_zhu-death_ogg
ge_qingzhu-ogg
ge_qingzhu-translate
ge_jiazu-ogg
ge_jiazu-translate
ge_shaohao-death_ogg
ge_baiyi-ogg
ge_baiyi-translate
ge_xuanwu-death_ogg
ge_lingqu-ogg
ge_lingqu-translate
ge_gonggong-death_ogg
ge_juehong-ogg
ge_juehong-translate
ge_xuanming-death_ogg
ge_zirun-ogg
ge_zirun-translate
ge_chuanxi-death_ogg
ge_zaoyi-ogg
ge_zaoyi-translate
yl_qinguang-death_ogg
yl_chujiang-death_ogg
yl_songdi-death_ogg
yl_yanluo-death_ogg
yl_biancheng-death_ogg
yl_taishan-death_ogg
yl_dushi-death_ogg
yl_pingdeng-death_ogg
yl_mengpo-death_ogg
yl_shiyou-ogg
yl_shiyou-translate
yl_wanghun-ogg
yl_wanghun-translate
yl_wangshi-ogg
yl_wangshi-translate
yl_dizang-death_ogg
yl_bufo-ogg
yl_bufo-translate
yl_wuliang-ogg
yl_wuliang-translate
yl_dayuan-ogg
yl_dayuan-translate
yl_diting-ogg
yl_diting-translate
jl_sandazhugong-death_ogg
jl_zhugong-ogg
jl_zhugong-translate
jl_sizhugong-death_ogg
jl_sanyuanse-death_ogg
jl_wuhujiang-death_ogg
jl_wuzijiang-death_ogg
jl_wuguogai-death_ogg
jl_yuxun-death_ogg
jl_zhenjiao-death_ogg
jl_simaji-death_ogg
jl_dengren-death_ogg
jl_zhenggong-ogg
jl_zhenggong-translate
jl_zgyy-death_ogg
jl_wumeinv-death_ogg
jl_qingshen-ogg
jl_qingshen-translate
jl_liyue-ogg
jl_liyue-translate
jl_liuse-ogg
jl_liuse-translate
jl_tianyan-ogg
jl_tianyan-translate
jl_xiaoyin-ogg
jl_xiaoyin-translate
jl_wuzhinang-death_ogg
jl_guikui-ogg
jl_guikui-translate
jl_tianji-ogg
jl_tianji-translate
jl_quming-ogg
jl_quming-translate
jl_luoshi-ogg
jl_luoshi-translate
jl_shangqing-ogg
jl_shangqing-translate
jl_lvbu-death_ogg
jl_zhugeliang-death_ogg
jl_qizhang-death_ogg
jl_leidao-ogg
jl_leidao-translate
jl_zhizheng-ogg
jl_zhizheng-translate
jl_sijin-death_ogg
jl_lubei-death_ogg
jl_sanjunshi-death_ogg
jl_weimou-ogg
jl_weimou-translate
jl_sidudu-death_ogg
jl_yingjian-ogg
jl_yingjian-translate
jl_haomeng-ogg
jl_haomeng-translate
jl_qianying-ogg
jl_qianying-translate
jl_jiangjiao-death_ogg
jl_sihai-death_ogg
jl_liuxz-death_ogg
jl_hongfa-ogg
jl_hongfa-translate
jl_shawo-death_ogg
jl_huanggaigai-death_ogg
jl_sancao-death_ogg
jl_liubei-death_ogg
jl_deren-ogg
jl_deren-translate
jl_qiangji-ogg
jl_qiangji-translate
jl_shusixiang-death_ogg
jl_guancheng-ogg
jl_guancheng-translate
jl_zhencui-ogg
jl_zhencui-translate
jl_bingyan-ogg
jl_bingyan-translate
jl_jianxi-ogg
jl_jianxi-translate
jl_sicai-death_ogg
jl_wolong-ogg
jl_wolong-translate
jl_fengcu-ogg
jl_fengcu-translate
jl_shuijing-ogg
jl_shuijing-translate
jl_xuanjian-ogg
jl_xuanjian-translate
jl_simahuini-death_ogg
jl_jianjie-ogg
jl_jianjie-translate
jl_chengcha-ogg
jl_chengcha-translate
jl_yinshi-ogg
jl_yinshi-translate
jl_liuzhang-death_ogg
jl_fuhun-ogg
jl_fuhun-translate
jl_jutu-ogg
jl_jutu-translate
jl_jugong-death_ogg
jl_youka-death_ogg
jl_wuma-ogg
jl_wuma-translate
jl_yinbing-ogg
jl_yinbing-translate
jl_pianke-ogg
jl_pianke-translate
jl_sunbb-death_ogg
jl_jiang-ogg
jl_jiang-translate
jl_yingzi-ogg
jl_yingzi-translate
jl_yinghun-ogg
jl_yinghun-translate
jl_jianzheng-ogg
jl_jianzheng-translate
jl_lvmeng-death_ogg
jl_keji-ogg
jl_keji-translate
jl_weihe-ogg
jl_weihe-translate
jl_houqi-ogg
jl_houqi-translate
jl_caoang-death_ogg
jl_yangguang-ogg
jl_yangguang-translate
jl_sanyinxiang-death_ogg
jl_yuanyan-death_ogg
jl_gouhuo-death_ogg
jl_yedu-ogg
jl_yedu-translate
jl_lijie-ogg
jl_lijie-translate
jl_sunben-death_ogg
jl_yedus-ogg
jl_yedus-translate
jl_lijies-ogg
jl_lijies-translate
jl_shengsheng-death_ogg
jl_luxun-death_ogg
jl_qianxun-ogg
jl_qianxun-translate
jl_lianying-ogg
jl_lianying-translate
jl_sunce-death_ogg
jl_baiban-ogg
jl_baiban-translate
jl_caojinyu-death_ogg
jl_jinghun-ogg
jl_jinghun-translate
jl_guiying-ogg
jl_guiying-translate
jl_sangg-death_ogg
jl_shehuo-ogg
jl_shehuo-translate
jl_huiqing-ogg
jl_huiqing-translate
jl_siyishou-death_ogg
jl_huoqi-ogg
jl_huoqi-translate
jl_qiangxuan-ogg
jl_qiangxuan-translate
jl_kouren-ogg
jl_kouren-translate
jl_chaiqiandui-death_ogg
jl_chaixie-ogg
jl_chaixie-translate
jl_shuapaiji-death_ogg
jl_zhuanhuaqi-death_ogg
jl_xishua-ogg
jl_xishua-translate
jl_baxianding-death_ogg
jl_xianfa-ogg
jl_xianfa-translate
jl_liuyan-death_ogg
jl_tuse-ogg
jl_tuse-translate
jl_limu-ogg
jl_limu-translate
jl_womensa-death_ogg
jl_xingtuo-ogg
jl_xingtuo-translate
jl_xianchou-ogg
jl_xianchou-translate
jl_yuerqiao-death_ogg
jl_sexiang-ogg
jl_sexiang-translate
jl_yanyin-ogg
jl_yanyin-translate
jl_wudaoshi-death_ogg
jl_daoshu-ogg
jl_daoshu-translate
jl_miansha-death_ogg
jl_yegui-ogg
jl_yegui-translate
jl_zhouyu-death_ogg
jl_xiongzi-translate
jl_xixiong-translate
jl_shenma-death_ogg
jl_shenzhu-ogg
jl_shenzhu-translate
jl_zhaoyun-death_ogg
jl_wuyi-death_ogg
jl_mingqi-ogg
jl_mingqi-translate
jl_ceyu-death_ogg
jl_jiaoxin-ogg
jl_jiaoxin-translate
jl_xusheng-death_ogg
jl_judao-ogg
jl_judao-translate
jl_shensunben-death_ogg
jl_kuangang-ogg
jl_kuangang-translate
jl_yingang-ogg
jl_yingang-translate
jl_wangang-ogg
jl_wangang-translate
jl_kuang-ogg
jl_kuang-translate
jl_fanang-ogg
jl_fanang-translate
jl_keang-ogg
jl_keang-translate
jl_guiang-ogg
jl_guiang-translate
jl_guang-ogg
jl_guang-translate
jl_qiangang-ogg
jl_qiangang-translate
jl_zhiang-ogg
jl_zhiang-translate
jl_erciyuan-death_ogg
jl_neifa-ogg
jl_neifa-translate
jl_caocao-death_ogg
jl_zhijun-ogg
jl_zhijun-translate
jl_fushi-ogg
jl_fushi-translate
jl_jianxiong-ogg
jl_jianxiong-translate
jl_nengchen-ogg
jl_nengchen-translate
jl_canzheng-ogg
jl_canzheng-translate
jl_daishou-ogg
jl_daishou-translate
jl_bianjie-ogg
jl_bianjie-translate
jl_qiangzhen-ogg
jl_qiangzhen-translate
jl_yitian-ogg
jl_yitian-translate
jl_shewei-ogg
jl_shewei-translate
jl_jixu-ogg
jl_jixu-translate
jl_mengsha-ogg
jl_mengsha-translate
jl_jianshi-ogg
jl_jianshi-translate
jl_lvxun-death_ogg
jl_yuji-death_ogg
jl_zhuzhou-ogg
jl_zhuzhou-translate
jl_zhoutai-death_ogg
jl_buhui-ogg
jl_buhui-translate
jl_wangtaoyue-death_ogg
jl_huguan-ogg
jl_huguan-translate
jl_luanpei-ogg
jl_luanpei-translate
jl_zhanshen-death_ogg
jl_poying-ogg
jl_poying-translate
jl_shenji-ogg
jl_shenji-translate
jl_longjiang-ogg
jl_longjiang-translate
jl_shenchong-death_ogg
jl_jiejun-ogg
jl_jiejun-translate
jl_chousi-translate
jl_shenci-death_ogg
jl_jice-ogg
jl_jice-translate
jl_xiongyi-ogg
jl_xiongyi-translate
jl_kuangshe-ogg
jl_kuangshe-translate
jl_xyy-death_ogg
jl_yangxi-translate
jl_yisuan-ogg
jl_yisuan-translate
jl_liuxu-death_ogg
jl_boji-ogg
jl_boji-translate
jl_jiuxue-ogg
jl_jiuxue-translate
jl_shiyi-ogg
jl_shiyi-translate
jl_sunce1-death_ogg
jl_sunben-ogg
jl_sunben-translate
jl_bashen-death_ogg
jl_wuxing-death_ogg
jl_siju-death_ogg
jl_chenshou-death_ogg
jl_zhendian-ogg
jl_zhendian-translate
jl_qianxue-ogg
jl_qianxue-translate
jl_chailu-ogg
jl_chailu-translate
jl_2_liubei-death_ogg
jl_zebing-ogg
jl_zebing-translate
jl_caochong-death_ogg
jl_chengxiang-ogg
jl_chengxiang-translate
jl_renxin-ogg
jl_renxin-translate
jl_guanyu-death_ogg
jl_wusheng-ogg
jl_wusheng-translate
jl_xingdaorong-death_ogg
jl_wuyong-ogg
jl_wuyong-translate
jl_wumou-ogg
jl_wumou-translate
jl_wudu-ogg
jl_wudu-translate
jl_wuliang-ogg
jl_wuliang-translate
jl_tianzi-death_ogg
jl_weiye-ogg
jl_weiye-translate
jl_shuitu-ogg
jl_shuitu-translate
jl_wuce-ogg
jl_wuce-translate
jl_qunli-ogg
jl_qunli-translate
jl_made-death_ogg
jl_mengma-ogg
jl_mengma-translate
jl_pangshu-ogg
jl_pangshu-translate
jl_ningma-death_ogg
jl_qixi-ogg
jl_qixi-translate
jl_fenwei-ogg
jl_fenwei-translate
jl_zhangjiao-death_ogg
jl_leiji-ogg
jl_leiji-translate
jl_guidao-ogg
jl_guidao-translate
jl_huangtian-ogg
jl_huangtian-translate
jl_weiyan-death_ogg
jl_yiyan-ogg
jl_yiyan-translate
jl_dingzhen-ogg
jl_dingzhen-translate
jl_mouliubei-death_ogg
jl_gaojian-ogg
jl_gaojian-translate
jl_qiangzheng-ogg
jl_qiangzheng-translate
jl_duzhan-ogg
jl_duzhan-translate
jl_dengjiao-death_ogg
jl_guanning-death_ogg
jl_dunshi-ogg
jl_dunshi-translate
jl_shenxiyun-death_ogg
jl_xiance-ogg
jl_xiance-translate
jl_juehun-ogg
jl_juehun-translate
jl_yuanshen-death_ogg
jl_hexin-translate
jl_zhuhou-death_ogg
jl_huimeng-ogg
jl_huimeng-translate
jl_taodong-ogg
jl_taodong-translate
jlZHluanda-ogg
jlZHluanda-translate
jlZHjianren-ogg
jlZHjianren-translate
jlZHxiangzun-ogg
jlZHxiangzun-translate
jlZHyinhun-ogg
jlZHyinhun-translate
jlZHrangli-ogg
jlZHrangli-translate
jlZHyishi-ogg
jlZHyishi-translate
jlZHqiaomeng-ogg
jlZHqiaomeng-translate
jlZHmashu-ogg
jlZHmashu-translate
jlZHmubing-ogg
jlZHmubing-translate
jlZHmoufa-ogg
jlZHmoufa-translate
jlZHyingjie-ogg
jlZHyingjie-translate
jlZHcaifei-ogg
jlZHcaifei-translate
jlZHjingbing-ogg
jlZHjingbing-translate
jlZHzhaonan-ogg
jlZHzhaonan-translate
jlZHjieming-ogg
jlZHjieming-translate
jlZHzuyi-ogg
jlZHzuyi-translate
jlZHcongji-ogg
jlZHcongji-translate
jlZHwuyong-ogg
jlZHwuyong-translate
jl_tenyear_sunquan-death_ogg
jl_huiwan-ogg
jl_huiwan-translate
jl_wudi-ogg
jl_wudi-translate
jl_wangjun-death_ogg
jl_changqu-ogg
jl_changqu-translate
jl_zhiru-ogg
jl_zhiru-translate
jl_guojia-death_ogg
jl_dingmou-ogg
jl_dingmou-translate
jl_yishi-ogg
jl_yishi-translate
jl_liushan-death_ogg
jl_mingzhi-ogg
jl_mingzhi-translate
jl_xiaosha-ogg
jl_xiaosha-translate
jl_xiangxiu-death_ogg
jl_liangzhuo-ogg
jl_liangzhuo-translate
jl_zhuyi-ogg
jl_zhuyi-translate
jl_zhiqi-ogg
jl_zhiqi-translate
jl_feixian-ogg
jl_feixian-translate
jl_zhugeshang-death_ogg
jl_shangguo-ogg
jl_shangguo-translate
jl_yeyin-ogg
jl_yeyin-translate
jl_chengui-death_ogg
jl_yingtu-ogg
jl_yingtu-translate
jl_chongshi-ogg
jl_chongshi-translate
jl_jiananfeng-death_ogg
jl_duliao-ogg
jl_duliao-translate
jl_huidu-ogg
jl_huidu-translate
jl_fushou-ogg
jl_fushou-translate
jl_shihouliang-death_ogg
jl_yizhi-ogg
jl_yizhi-translate
jl_kuolun-ogg
jl_kuolun-translate
jl_caomao-death_ogg
jl_qianlong-ogg
jl_qianlong-translate
jl_weitong-ogg
jl_weitong-translate
jl_juejin-ogg
jl_juejin-translate
jl_shenmi-death_ogg
jl_smwusheng-ogg
jl_smwusheng-translate
jl_duoshou-ogg
jl_duoshou-translate
jl_liaohua-death_ogg
jl_fuli-ogg
jl_fuli-translate
jl_liru-death_ogg
jl_shelei-ogg
jl_shelei-translate
jl_baiquan-ogg
jl_baiquan-translate
jl_zhongjie-ogg
jl_zhongjie-translate
jlnew_diaochan-full_jpg
jlnew_diaochan-card_jpg
jlnew_diaochan-death_ogg
jl_lipu-ogg
jl_lipu-translate
jl_bichi-ogg
jl_bichi-translate
jlnew_liubei-death_ogg
jl_renyi-ogg
jl_renyi-translate
jl_tianyi-ogg
jl_tianyi-translate
jl_ziwen-ogg
jl_ziwen-translate
jl_gexiaojie-full_jpg
jl_gexiaojie-card_jpg
jl_gexiaojie-death_ogg
jl_furu-ogg
jl_furu-translate
jl_mousuan-ogg
jl_mousuan-translate
jl_chencao-death_ogg
jl_lunzhan-ogg
jl_lunzhan-translate
jlnew_sunce-death_ogg
jlnewjiang-ogg
jlnewjiang-translate
jlnewquanjin-ogg
jlnewquanjin-translate
jlnewchengdi-ogg
jlnewchengdi-translate
jlnew_chengong-death_ogg
jl_guandou-ogg
jl_guandou-translate
jl_quyi-ogg
jl_quyi-translate
jlif_liushan-full_jpg
jlif_liushan-card_jpg
jlif_liushan-death_ogg
ifxingce-ogg
ifxingce-translate
ifzhizheng-ogg
ifzhizheng-translate
ifqinke-ogg
ifqinke-translate
_ifhuolongfeixing-ogg
_ifhuolongfeixing-translate
keqijulian-ogg
keqijulian-translate
keqitongjue-ogg
keqitongjue-translate
kechengguanjue-ogg
kechengchengxu-ogg
kechengchengxu-translate
kechengyirang-ogg
kechengyirang-translate
kezhuanjiemeng-ogg
kezhuanjiemeng-translate
_kezhuan_chixueqingfeng-ogg
_kezhuan_chixueqingfeng-translate
keshuaiyuanshao-death_ogg
keshuaizhimeng-ogg
keshuaitianyu-ogg
keshuaitianyu-translate
keshuaizhuni-ogg
keshuaizhuni-translate
keshuaihezhi-ogg
keshuaihezhi-translate
keshuaizhangjiao-death_ogg
keshuaixiangru-ogg
keshuaiwudao-ogg
keshuaiwudao-translate
keshuaijinglei-ogg
keshuaijinglei-translate
keshuaizhanghuan-death_ogg
keshuaizhushou-ogg
keshuaiyangge-ogg
keshuaiyangge-translate
keshuaisonghuanghou-death_ogg
keshuaizhongzen-ogg
keshuaixuchong-ogg
keshuaichenfan-death_ogg
keshuaigangfen-ogg
keshuaigangfen-translate
keshuaidangren-ogg
keshuaidangren-translate
keshuaizhangju-death_ogg
keshuaiqiluan-ogg
keshuaixiangjia-ogg
keshuaicaojiewangfu-death_ogg
keshuaizonghai-ogg
keshuaizonghai-translate
keshuaijueyin-ogg
keshuaijueyin-translate
xing_simazhao-death_ogg
xingweisi-ogg
xingdangyi-ogg
xing_simaliang-death_ogg
xingsheju-ogg
xingsheju-translate
xingzuwang-ogg
xingzuwang-translate
xing_wangjun-death_ogg
xingchengliu-ogg
xingchengliu-translate
xingjianchuan-ogg
xingjianchuan-translate
xing_malong-death_ogg
xingfennan-ogg
xingfennan-translate
xingxunji-ogg
xingxunji-translate
xing_jiananfeng-death_ogg
xingshanzheng-ogg
xingshanzheng-translate
xingxiongbao-ogg
xingxiongbao-translate
xingliedu-ogg
xingliedu-translate
xing_tufashujineng-death_ogg
xingqinrao-ogg
xingqinrao-translate
xingfuran-ogg
xingfuran-translate
xing_limi-death_ogg
xingciying-ogg
xingciying-translate
xingchendu-ogg
xingchendu-translate
xing_dengai-death_ogg
xingpiqi-ogg
xingpiqi-translate
xingzhoulin-ogg
xingzhoulin-translate
xing_zhugedan-death_ogg
xingzuodan-ogg
xingzuodan-translate
xingcuibing-ogg
xingcuibing-translate
xinglangan-ogg
xinglangan-translate
xing_wenyang-death_ogg
xingfuzhen-ogg
xingfuzhen-translate
xing_lukang-death_ogg
xingzhuwei-ogg
xingzhuwei-translate
xingkuangjian-ogg
xingkuangjian-translate
kelqlvchang-death_ogg
kelqjuwu-ogg
kelqshouxiang-ogg
ty_guanyu-death_ogg
tywusheng-ogg
tywusheng-translate
tychengshi-ogg
tychengshi-translate
tyfuwei-ogg
tyfuwei-translate
ty_sunquan-death_ogg
tyfuhan-ogg
tyfuhan-translate
tychende-ogg
tychende-translate
tywansu-ogg
tywansu-translate
ty_tanxiong-death_ogg
tylengjian-ogg
tylengjian-translate
tysheju-ogg
tysheju-translate
ty_liue-death_ogg
tyxiyu-ogg
tyxiyu-translate
ty_zhangda-death_ogg
tyxingsha-ogg
tyxingsha-translate
tyxianshou-ogg
tyxianshou-translate
tyxiezhan-ogg
tyxiezhan-translate
ty_fanjiang-death_ogg
tybianwo-ogg
tybianwo-translate
tybenxiang-ogg
tybenxiang-translate
ty_chengji-death_ogg
tyzhongen-ogg
tyzhongen-translate
tyliebao-ogg
tyliebao-translate
ty_zhangnan-death_ogg
tyfenwu-ogg
tyfenwu-translate
ty_fengxi-death_ogg
tyqingkou-ogg
tyqingkou-translate
ty_zhaorong-death_ogg
tyyuantao-ogg
tyyuantao-translate
ty_guanxing-death_ogg
tychonglong-ogg
tychonglong-translate
ty2chengshi-ogg
ty2chengshi-translate
ty_luxun-death_ogg
tyqianshou-ogg
tyqianshou-translate
tytanlong-ogg
tytanlong-translate
tyxibei-ogg
tyxibei-translate
ty_liubei-death_ogg
tyqingshi-ogg
tyqingshi-translate
tyyilin-ogg
tyyilin-translate
tychengming-ogg
tychengming-translate
ty_shamoke-death_ogg
tymanyong-ogg
tymanyong-translate
_tytiejiliguduo-ogg
_tytiejiliguduo-translate
ty_huangzhong-death_ogg
tyyizhuang-ogg
tyyizhuang-translate
ty_yanque-death_ogg
tysiji-ogg
tysiji-translate
tycangshen-ogg
tycangshen-translate
ty_wangque-death_ogg
tydaifa-ogg
tydaifa-translate
ty_wuque-death_ogg
tyansha-ogg
tyansha-translate
tyxiongren-ogg
tyxiongren-translate
ty_anying-death_ogg
tyliupo-ogg
tyliupo-translate
tyzhuiling-ogg
tyzhuiling-translate
tyxihun-ogg
tyxihun-translate
tyxianqi-ogg
tyxianqi-translate
kesxyouqi-ogg
kesxyouqi-translate
sx_guanxing-death_ogg
sxwuyou-ogg
sxwuyou-translate
sx_jiangwan-death_ogg
sxbeiwu-ogg
sxbeiwu-translate
sxchengshi-ogg
sxchengshi-translate
sx_maliang-death_ogg
sxxiemu-ogg
sxxiemu-translate
sxnaman-ogg
sxnaman-translate
sx_xushu-death_ogg
sxwuyan-ogg
sxwuyan-translate
sxjujian-ogg
sxjujian-translate
sx_zhonghui-death_ogg
sxxingfa-ogg
sxxingfa-translate
sx_wangyuanji-death_ogg
sxqianchong-ogg
sxqianchong-translate
sxshangjian-ogg
sxshangjian-translate
sx_xuezong-death_ogg
sxfunan-ogg
sxfunan-translate
sxjiexun-ogg
sxjiexun-translate
sx_sunshao-death_ogg
sxdingyi-ogg
sxdingyi-translate
sxzuici-ogg
sxzuici-translate
sx_liuzang-death_ogg
sxyinge-ogg
sxyinge-translate
sxshiren-ogg
sxshiren-translate
sxjuyi-ogg
sxjuyi-translate
sx_liubiao-death_ogg
sxzishou-ogg
sxzishou-translate
sxzongshi-ogg
sxzongshi-translate
sxjujing-ogg
sxjujing-translate
sx_gongsunyuan-death_ogg
sxhuaiyi-ogg
sxhuaiyi-translate
sxfengbai-ogg
sxfengbai-translate
sx_fuhuanghou-death_ogg
sxzhuikong-ogg
sxzhuikong-translate
sxqiuyuan-ogg
sxqiuyuan-translate
sx_cenhun-death_ogg
sxwudu-ogg
sxwudu-translate
sx_wanglang-death_ogg
sxgushe-ogg
sxgushe-translate
sxjici-ogg
sxjici-translate
sx_huaxin-death_ogg
sxyuanqing-ogg
sxyuanqing-translate
sxshuchen-ogg
sxshuchen-translate
sx_simashi-death_ogg
sxjinglve-ogg
sxjinglve-translate
sx_zhangbao-death_ogg
sxjuezhu-ogg
sxjuezhu-translate
sxchengji-ogg
sxchengji-translate
sx_guansuo-death_ogg
sxzhengnan-ogg
sxzhengnan-translate
sx_liuchen-death_ogg
sxzhanjue-ogg
sxzhanjue-translate
sxqinwang-ogg
sxqinwang-translate
sx_caorui-death_ogg
sxhuituo-ogg
sxhuituo-translate
sxmingjian-ogg
sxmingjian-translate
sx_guohuanghou-death_ogg
sxjiaozhao-ogg
sxjiaozhao-translate
sxdanxin-ogg
sxdanxin-translate
sx_liuye-death_ogg
sxpolu-ogg
sxpolu-translate
sxchoulve-ogg
sxchoulve-translate
sx_dingfeng-death_ogg
sxduanbing-ogg
sxduanbing-translate
sxfenxun-ogg
sxfenxun-translate
sx_sunluban-death_ogg
sxzenhui-ogg
sxzenhui-translate
sxchuyi-ogg
sxchuyi-translate
sx_xiahouba-death_ogg
sxbaobian-ogg
sxbaobian-translate
sx_lvfan-death_ogg
sxdiancai-ogg
sxdiancai-translate
sx_sunyi-death_ogg
sxzaoli-ogg
sxzaoli-translate
sx_liuzan-death_ogg
sxfenyin-ogg
sxfenyin-translate
sx_jiling-death_ogg
sxshuangren-ogg
sxshuangren-translate
sx_liru-death_ogg
sxmieji-ogg
sxmieji-translate
sxjuece-ogg
sxjuece-translate
sx_wangyun-death_ogg
sxlianji-ogg
sxlianji-translate
sxzongji-ogg
sxzongji-translate
sx_taoqian-death_ogg
sxyirang-ogg
sxyirang-translate
sx_tianfeng-death_ogg
sxgangjian-ogg
sxgangjian-translate
sxguijie-ogg
sxguijie-translate
sx_liuxie-death_ogg
sxtianming-ogg
sxtianming-translate
sxmizhao-ogg
sxmizhao-translate
sxzhongyan-ogg
sxzhongyan-translate
sx_simazhao-death_ogg
sxzhaoxin-ogg
sxzhaoxin-translate
sx_guonvwang-death_ogg
sxwufei-ogg
sxwufei-translate
sxjiaochong-ogg
sxjiaochong-translate
sx_jiakui-death_ogg
sxzhongzuo-ogg
sxzhongzuo-translate
sxwanlan-ogg
sxwanlan-translate
sx_yufan-death_ogg
sxzongxuan-ogg
sxzongxuan-translate
sxzhiyan-ogg
sxzhiyan-translate
sx_zhugeke-death_ogg
sxaocai-ogg
sxaocai-translate
sxduwu-ogg
sxduwu-translate
sx_mengda-death_ogg
sxzhuan-ogg
sxzhuan-translate
sx_caozhen-death_ogg
sxsidi-ogg
sxsidi-translate
sx_dongyun-death_ogg
sxbingzheng-ogg
sxbingzheng-translate
sxduliang-ogg
sxduliang-translate
sx_baosanniang-death_ogg
sxzhennan-ogg
sxzhennan-translate
sxshuyong-ogg
sxshuyong-translate
sx_liuba-death_ogg
sxduanbi-ogg
sxduanbi-translate
sx_kongrong-death_ogg
sxlirang-ogg
sxlirang-translate
sx_zoushi-death_ogg
sxhuoshui-ogg
sxhuoshui-translate
sxqingcheng-ogg
sxqingcheng-translate
sx_sunluyu-death_ogg
sxmumu-ogg
sxmumu-translate
sxmeibu-ogg
sxmeibu-translate
sx_zhoufang-death_ogg
sxqijian-ogg
sxqijian-translate
sxyoudi-ogg
sxyoudi-translate
sx_nanhua-death_ogg
sxxianlu-ogg
sxxianlu-translate
sxtianshu-ogg
sxtianshu-translate
sx_zerong-death_ogg
sxcansi-ogg
sxcansi-translate
sx_pangdegong-death_ogg
sxlingjian-ogg
sxlingjian-translate
sxmingshi-ogg
sxmingshi-translate
sx_yangbiao-death_ogg
sxyizheng-ogg
sxyizheng-translate
sxrangjie-ogg
sxrangjie-translate
sx_peixiu-death_ogg
sxzhitu-ogg
sxzhitu-translate
sx_baoxin-death_ogg
sxyimou-ogg
sxyimou-translate
sxmutao-ogg
sxmutao-translate
sx_huangfusong-death_ogg
sxtaoluan-ogg
sxtaoluan-translate
sx_majun-death_ogg
sxgongqiao-ogg
sxgongqiao-translate
sx_zhangfen-death_ogg
sxwanglu-ogg
sxwanglu-translate
sx_zhaoyan-death_ogg
sxjinhui-ogg
sxjinhui-translate
sxqingman-ogg
sxqingman-translate
sx_zhengxuan-death_ogg
sxzhengjing-ogg
sxzhengjing-translate
sx_simahui-death_ogg
sxjianjie-ogg
sxjianjie-translate
sxchenghao-ogg
sxchenghao-translate
sx_miheng-death_ogg
sxkuangcai-ogg
sxkuangcai-translate
sxshejian-ogg
sxshejian-translate
sx_liuli-death_ogg
sxfuli-ogg
sxfuli-translate
sxdehua-ogg
sxdehua-translate
sx_qinghe-death_ogg
sxzengou-ogg
sxzengou-translate
sxfeili-ogg
sxfeili-translate
sx_huangwudie-death_ogg
sxshuangrui-ogg
sxshuangrui-translate
sx_quyi-death_ogg
sxfuqi-ogg
sxfuqi-translate
sxjiaozi-ogg
sxjiaozi-translate
sx_wenyuan-death_ogg
sxkengqiang-ogg
sxkengqiang-translate
sxshangjue-ogg
sxshangjue-translate
sx_jushou-death_ogg
sxjianying-ogg
sxjianying-translate
sxshibei-ogg
sxshibei-translate
sx_zhangxuan-death_ogg
sxtongli-ogg
sxtongli-translate
sxshezang-ogg
sxshezang-translate
sx_xushao-death_ogg
sxyingmen-ogg
sxyingmen-translate
sxpingjian-ogg
sxpingjian-translate
sx_lvboshe-death_ogg
sxfushi-ogg
sxfushi-translate
sx_caojinyu-death_ogg
sxyuqi-ogg
sxyuqi-translate
sxshanshen-ogg
sxshanshen-translate
sx_kebineng-death_ogg
sxkoujing-ogg
sxkoujing-translate
sx_ganfuren-death_ogg
sxzhijie-ogg
sxzhijie-translate
sxshushen-ogg
sxshushen-translate
sx_niujin-death_ogg
sxcuorui-ogg
sxcuorui-translate
sx_wuke-death_ogg
sxanda-ogg
sxanda-translate
sxzhuguo-ogg
sxzhuguo-translate
sx_wangshen-death_ogg
sxanran-ogg
sxanran-translate
sxgaoban-ogg
sxgaoban-translate
zc_zhengcong-death_ogg
zcqiyue-ogg
zcqiyue-translate
zcjieji-ogg
zcjieji-translate
_zc_xuanhuafu-ogg
_zc_xuanhuafu-translate
zc_jiangjie-death_ogg
zcfengzhan-ogg
zcfengzhan-translate
zcruixi-ogg
zcruixi-translate
_zc_baipishuangbi-ogg
_zc_baipishuangbi-translate
zc_zhangmeiren-death_ogg
zclianrong-ogg
zclianrong-translate
zcyuanzhuo-ogg
zcyuanzhuo-translate
zc_wangmeiren-death_ogg
zcbizun-ogg
zcbizun-translate
zcqiangong-ogg
zcqiangong-translate
zc_maohuanghou-death_ogg
zcdechong-ogg
zcdechong-translate
zcyinzu-ogg
zcyinzu-translate
zc_caoxiong-death_ogg
zcwuwei-ogg
zcwuwei-translate
zcleiruo-ogg
zcleiruo-translate
zc_huangchong-death_ogg
zcjuxian-ogg
zcjuxian-translate
zclijun-ogg
zclijun-translate
zc_panglin-death_ogg
zczhuying-ogg
zczhuying-translate
zczhongshi-ogg
zczhongshi-translate
shenjiaxu-death_ogg
lianpojx-ogg
lianpojx-translate
zhaoluan-ogg
zhaoluan-translate
jin_simayan-death_ogg
juqi-ogg
juqi-translate
fengtu-ogg
fengtu-translate
taishi-ogg
taishi-translate
jdmou_sunquan-death_ogg
jiudingmouzhiheng-ogg
jiudingmoutongye-ogg
jiudingmoujiuyuan-ogg
chenshou-death_ogg
chenzhi-ogg
chenzhi-translate
dianmo-ogg
dianmo-translate
zaibi-ogg
zaibi-translate
_chunqiubi-ogg
_chunqiubi-translate
of_liuxuan-death_ogg
ofsifen-ogg
ofsifen-translate
offunan-ogg
offunan-translate
of_caohuan-death_ogg
ofjunwei-ogg
ofjunwei-translate
ofmoran-ogg
ofmoran-translate
of_sunhao-death_ogg
ofshezuo-ogg
ofshezuo-translate
of_liuxie-death_ogg
ofjixu-ogg
ofjixu-translate
ofyouchong-ogg
ofyouchong-translate
thnew_zhangqiying-full_jpg
thnew_zhangqiying-card_jpg
thnew_zhangqiying-death_ogg
thfalu-ogg
thfalu-translate
thzhenyi-ogg
thzhenyi-translate
thdianhua-ogg
thdianhua-translate
mengdebenchu-death_ogg
guibei-ogg
guibei-translate
jiechu-ogg
jiechu-translate
daojue-ogg
daojue-translate
tuonan-ogg
tuonan-translate
quaxiaojiang-death_ogg
yingzhen-ogg
yingzhen-translate
yuanjue-ogg
yuanjue-translate
aoyong-ogg
aoyong-translate
tongkai-ogg
tongkai-translate
shenhuangyueying-death_ogg
cangqiao-ogg
cangqiao-translate
godshenji-ogg
godshenji-translate
huaxiu-ogg
huaxiu-translate
_ofhun_crossbow-ogg
_ofhun_crossbow-translate
_ofhun_eight_diagram-ogg
_ofhun_eight_diagram-translate
_of_lingling-ogg
_of_lingling-translate
of_zhonghui-death_ogg
ofquanwei-ogg
ofquanwei-translate
ofquanshu-ogg
ofquanshu-translate
ofquanqing-ogg
ofquanqing-translate
ofqiangyi-ogg
ofqiangyi-translate
ofjie_yuji-death_ogg
ofguhuo-ogg
ofguhuo-translate
ofhuinu-ogg
ofhuinu-translate
ofjie_xiaoqiao-death_ogg
oftianxiang-ogg
oftianxiang-translate
ofhongyuan-ogg
ofhongyuan-translate
ofxi_kaisa-death_ogg
ofducai-ogg
ofducai-translate
ofzhitong-ogg
ofzhitong-translate
ofjiquan-ogg
ofjiquan-translate
ofxi_aer-death_ogg
ofwanwang-ogg
ofwanwang-translate
ofsashan-ogg
ofsashan-translate
ofnagong-ogg
ofnagong-translate
ofxi_make-death_ogg
ofdengtian-ogg
ofdengtian-translate
ofmingshu-ogg
ofmingshu-translate
ofjiaodou-ogg
ofjiaodou-translate
ofxi_makang-death_ogg
ofxiru-ogg
ofxiru-translate
ofzongma-ogg
ofzongma-translate
n_anjiang-full_jpg
n_anjiang-card_jpg
n_anjiang-death_ogg
zu_xunyu-death_ogg
zudingan-ogg
zufuning-ogg
zu_xunshi-death_ogg
zuqingjue-ogg
zuxunyingxiang-ogg
zu_xunguan-death_ogg
zudunying-ogg
zuyunying-ogg
_zuhuntianyi-ogg
_zuhuntianyi-translate
zu_luyusheng-full_jpg
zu_luyusheng-card_jpg
zu_lukang-death_ogg
zuxiubei-ogg
zugucheng-ogg
zu_lutan-death_ogg
zukuanqu-ogg
zuanliu-ogg
zu_chenqun-death_ogg
zugezhi-ogg
zumingdian-ogg
zushize-ogg
zu_chentai-death_ogg
zufenjian-ogg
zufenjian-translate
zudongxu-ogg
zudongxu-translate
zu_zhugeguo-full_jpg
zu_zhugeguo-card_jpg
zu_zhugeguo-death_ogg
zufuyao-ogg
zufuyao-translate
zufenshi-ogg
zufenshi-translate
ov_guanqiujian-death_ogg
ov_zhengrong-ogg
ov_zhengrong-translate
ov_hongju-ogg
ov_hongju-translate
ov_qingce-ogg
ov_qingce-translate
ov_saotao-ogg
ov_saotao-translate
ov_zhangxiu-death_ogg
ov_juxiang-ogg
ov_shenguanyu-death_ogg
ov_wushen-ogg
ov_wushen-translate
ov_wuhun-ogg
ov_wuhun-translate
ov_shenlvmeng-death_ogg
ov_shelie-ogg
ov_shelie-translate
ov_gongxin-ogg
ov_gongxin-translate
ov_simashi-death_ogg
ov_jinglve-ogg
ov_jinglve-translate
ov_shanli-ogg
ov_shanli-translate
ov_zhanghe-death_ogg
ov_zhilve-ogg
ov_zhilve-translate
ov_beimihu-death_ogg
ov_bingzhao-ogg
ov_bingzhao-translate
ov_liuyu-death_ogg
ov_chongwang-ogg
_ov_lingbaoxianhu-ogg
_ov_lingbaoxianhu-translate
_ov_taijifuchen-ogg
_ov_taijifuchen-translate
_ov_chongyingshenfu-ogg
_ov_chongyingshenfu-translate
_ov_mantianguohai-ogg
_ov_mantianguohai-translate
ov_mayulu-death_ogg
ov_fengpo-ogg
ov_fengpo-translate
ov_fuwan-death_ogg
ov_moukui-ogg
ov_moukui-translate
ov_hejin-death_ogg
ov_mouzhu-ogg
ov_mouzhu-translate
ov_yanhuo-ogg
ov_yanhuo-translate
ov_hucheer-death_ogg
ov_shenxing-ogg
ov_shenxing-translate
ov_daoji-ogg
ov_daoji-translate
ov_hengjiang-ogg
ov_fengqi-ogg
ov_fengqi-translate
ov_sfzhouhu-ogg
ov_sfzhouhu-translate
ov_sffengqi-ogg
ov_sffengqi-translate
ov_sfzuhuo-ogg
ov_sfzuhuo-translate
ov_mazhong-death_ogg
ov_fuman-ogg
ov_fuman-translate
ov_wujing-death_ogg
ov_fenghan-ogg
ov_congji-ogg
ov_wangcan-death_ogg
ov_niujin-death_ogg
ov_cuorui-ogg
ov_cuorui-translate
ov_liewei-ogg
ov_liewei-translate
ov_jiling-death_ogg
ov_shuangren-ogg
ov_shuangren-translate
ov_linglu-ogg
ov_linglu-translate
ov_furong-death_ogg
ov_xiewei-ogg
ov_xiewei-translate
ov_liechi-ogg
ov_liechi-translate
ov_chenwudongxi-death_ogg
ov_fenming-ogg
ov_fenming-translate
ov_caohong-death_ogg
ov_yuanhu-ogg
ov_yuanhu-translate
ov_liuxie-death_ogg
ov_zhuiting-ogg
ov_liuyao-death_ogg
ov_niju-ogg
ov_zhanglu-death_ogg
ov_shijun-ogg
ov_fanchou-death_ogg
ov_xingluan-ogg
ov_xingluan-translate
ov_zhugeguo-death_ogg
ov_qirang-ogg
ov_qirang-translate
ov_yuhua-ogg
ov_yuhua-translate
ov_zhaoxiang-death_ogg
ov_queshi-ogg
ov_queshi-translate
ov_erqiao-death_ogg
ov_xingwu-ogg
ov_xingwu-translate
ov_pingting-ogg
ov_pingting-translate
ov_yanliang-death_ogg
ov_duwang-ogg
ov_duwang-translate
ov_yanshiYL-ogg
ov_yanshiYL-translate
ov_zhugejun-death_ogg
ov_shouzhu-ogg
ov_daigui-ogg
ov_cairu-ogg
ov_zhangyun-death_ogg
ov_huiyu-ogg
ov_huiyu-translate
ov_beixing-ogg
ov_beixing-translate
ov_weipo-ogg
ov_weipo-translate
ov_moushi-ogg
ov_moushi-translate
_ov_binglinchengxia-ogg
_ov_binglinchengxia-translate
ov_xujing-death_ogg
ov_boming-ogg
ov_boming-translate
ov_ejian-ogg
ov_ejian-translate
ov_sunshao-death_ogg
ov_zuici-ogg
ov_zuici-translate
ov_fubi-ogg
ov_fubi-translate
ov_feiyi-death_ogg
ov_shengxi-ogg
ov_shengxi-translate
ov_kuanji-ogg
ov_kuanji-translate
ov_gonghuan-ogg
ov_gonghuan-translate
ov_bianfuren-death_ogg
ov_wanwei-ogg
ov_wanwei-translate
ov_yuejian-ogg
ov_yuejian-translate
ov_chenzhen-death_ogg
ov_muyue-ogg
ov_muyue-translate
ov_chayi-ogg
ov_chayi-translate
ov_fuhuanghou-death_ogg
ov_handang-death_ogg
ov_gongqi-ogg
ov_gongqi-translate
ov_jiefan-ogg
ov_jiefan-translate
ov_chengpu-death_ogg
ov_lihuo-ogg
ov_lihuo-translate
ov_chunlao-ogg
ov_chunlao-translate
ov_madai-death_ogg
ov_qianxi-ogg
ov_qianxi-translate
ov_fazheng-death_ogg
ov_enyuan-ogg
ov_enyuan-translate
ov_xuanhuo-ogg
ov_xuanhuo-translate
ov_sunluban-death_ogg
ov_zenhui-ogg
ov_zenhui-translate
ov_jiaojin-ogg
ov_jiaojin-translate
ov_sunjian-death_ogg
ov_polu-ogg
ov_polu-translate
ov_menghuo-death_ogg
ov_qiushou-ogg
ov_zhangfei-death_ogg
ov_xuhe-ogg
ov_xuhe-translate
ov_caoxiu-death_ogg
ov_qianju-ogg
ov_qianju-translate
ov_qingxi-ogg
ov_qingxi-translate
ov_guohuai-death_ogg
ov_jingce-ogg
ov_jingce-translate
ov_pengqi-death_ogg
ov_jushou-ogg
ov_jushou-translate
ov_liaoluan-ogg
ov_liaoluan-translate
ov_huaying-ogg
ov_huaying-translate
ov_jizhong-ogg
ov_jizhong-translate
ov_qiyiju-ogg
ov_qiyiju-translate
ov_penghu-death_ogg
ov_juqian-ogg
ov_juqian-translate
ov_kanpo-ogg
ov_kanpo-translate
ov_yizhong-ogg
ov_yizhong-translate
ov_luoli-death_ogg
ov_juluan-ogg
ov_juluan-translate
ov_xianxing-ogg
ov_xianxing-translate
ov_zulang-death_ogg
ov_xijun-ogg
ov_xijun-translate
ov_haokou-ogg
ov_haokou-translate
ov_ronggui-ogg
ov_ronggui-translate
ov_cuilian-death_ogg
ov_tanlu-ogg
ov_tanlu-translate
ov_jubian-ogg
ov_jubian-translate
ov_shanfu-death_ogg
ov_bimeng-ogg
ov_bimeng-translate
ov_zhue-ogg
ov_zhue-translate
ov_fuzhu-ogg
ov_fuzhu-translate
ov_caopi-death_ogg
ov_qinyi-ogg
ov_qinyi-translate
ov_jixin-ogg
ov_jixin-translate
ov_jiwei-ogg
ov_jiwei-translate
ovhuan_huanggai-death_ogg
ov_fenxian-ogg
ov_fenxian-translate
ov_juyan-ogg
ov_juyan-translate
ovhuan_dingfuren-death_ogg
ov_shiyi-ogg
ov_shiyi-translate
ov_chunhui-ogg
ov_chunhui-translate
ovhuan_caochong-death_ogg
ov_fushu-ogg
ov_fushu-translate
ov_xiumu-ogg
ov_xiumu-translate
ovhuan_sunce-death_ogg
ov_luwu-ogg
ov_luwu-translate
ov_saoting-ogg
ov_saoting-translate
ov_jianyan-ogg
ov_jianyan-translate
ovhuan_daqiao-death_ogg
ov_guose-ogg
ov_guose-translate
ov_liuli-ogg
ov_liuli-translate
ovhuan_zhouyu-death_ogg
ov_dumou-ogg
ov_dumou-translate
ov_hantian-ogg
ov_hantian-translate
ovhuan_xiaoqiao-death_ogg
ov_shuyin-ogg
ov_shuyin-translate
ov_fangyan-ogg
ov_fangyan-translate
_ny_tenth_piliche-ogg
_ny_tenth_piliche-translate
ny_10th_lima-ogg
ny_10th_lima-translate
ny_10th_lidian-death_ogg
ny_10th_zhanjiang-ogg
ny_10th_duyu_second-death_ogg
ny10thsecond_panghui-death_ogg
ny_10th_yiyong-ogg
ny_10th_suchou-ogg
yi_huatuo-death_ogg
yimiehai-ogg
yimiehai-translate
yi_lvboshe-death_ogg
yiqingjun-ogg
yiqingjun-translate
yi_wanghou-death_ogg
yijugu-ogg
yijugu-translate
yi_caopi-death_ogg
yizhengsi-ogg
yizhengsi-translate
yichengming-ogg
yichengming-translate
yi_xunyu-death_ogg
yihuice-ogg
yihuice-translate
yiyihe-ogg
yiyihe-translate
yijizhi-ogg
yijizhi-translate
yi_fuhuanghou-death_ogg
yimitu-ogg
yimitu-translate
yiqianliu-ogg
yiqianliu-translate
yi_liubei-death_ogg
yichengbian-ogg
yichengbian-translate
yi_jiangguan-death_ogg
yizongheng-ogg
yizongheng-translate
yiduibian-ogg
yiduibian-translate
man_guanyu-death_ogg
manhanguo-ogg
manhanguo-translate
manweiwo-ogg
manweiwo-translate
man_yanliangwenchou-death_ogg
manhaibian-ogg
manhaibian-translate
manqiewang-ogg
manqiewang-translate
man_luxun-death_ogg
manchanyu-ogg
manchanyu-translate
mancongfeng-ogg
mancongfeng-translate
man_lvmeng-death_ogg
mankongzhi-ogg
mankongzhi-translate
manbizha-ogg
manbizha-translate
man_pangde-death_ogg
mannuozhan-ogg
mannuozhan-translate
man_koufeng-death_ogg
manhuaibing-ogg
manhuaibing-translate
man_mifang-death_ogg
manhuoe-ogg
manhuoe-translate
mantanduo-ogg
mantanduo-translate
man_yujin-death_ogg
mansuwu-ogg
mansuwu-translate
manrenwang-ogg
manrenwang-translate
man_guanyinping-death_ogg
manyinmou-ogg
manyinmou-translate
manquchi-ogg
manquchi-translate
chen_zhouyu-death_ogg
chenjiehuo-ogg
chenjiehuo-translate
chenxianger-ogg
chenxianger-translate
chenmieguo-ogg
chenmieguo-translate
chen_zhugeliang-death_ogg
chenbingqu-ogg
chenbingqu-translate
chenfanxin-ogg
chenfanxin-translate
chen_zhaoyun-death_ogg
chenzhaduo-ogg
chenzhaduo-translate
chen_zhangzhao-death_ogg
chenxiezhong-ogg
chenxiezhong-translate
chenqishi-ogg
chenqishi-translate
chen_lusu-death_ogg
chenwanli-ogg
chenwanli-translate
chenlishuo-ogg
chenlishuo-translate
chen_jiahua-death_ogg
chenfubei-ogg
chenfubei-translate
chendancui-ogg
chendancui-translate
chen_caocao-death_ogg
chenlanjiao-ogg
chenlanjiao-translate
chen_caoren-death_ogg
chenyangbei-ogg
chenyangbei-translate
chenyinfeng-ogg
chenyinfeng-translate
chen_sunshangxiang-death_ogg
chenjiaozong-ogg
chenjiaozong-translate
chenfusui-ogg
chenfusui-translate
chenbiyi-ogg
chenbiyi-translate
tan_lvbu-death_ogg
tanwuyan-ogg
tanwuyan-translate
tanjumo-ogg
tanjumo-translate
tanqikuan-ogg
tanqikuan-translate
tanshinie-ogg
tanshinie-translate
tanmeng_lvbu-death_ogg
tanlulu-ogg
tanlulu-translate
tanzezhu-ogg
tanzezhu-translate
tanleixun-ogg
tanleixun-translate
tan_chengong-death_ogg
tanxiace-ogg
tanxiace-translate
tanmangfu-ogg
tanmangfu-translate
tan_lisu-death_ogg
tanhuiduan-ogg
tanhuiduan-translate
tanshanyou-ogg
tanshanyou-translate
tan_dingyuan-death_ogg
tanjifu-ogg
tanjifu-translate
tan_diaochan-death_ogg
tanmihui-ogg
tanmihui-translate
tansizhi-ogg
tansizhi-translate
tan_erchen-death_ogg
tanyuzhu-ogg
tanyuzhu-translate
tanqingsang-ogg
tanqingsang-translate
tan_yanfuren-card_jpg
tan_yanfuren-death_ogg
tanbaocheng-ogg
tanbaocheng-translate
tanchangzui-ogg
tanchangzui-translate
tan_lvlingqi-death_ogg
tanjiayi-ogg
tanjiayi-translate
tansigu-ogg
tansigu-translate
_tan_nvzhuang-ogg
_tan_nvzhuang-translate
--]]



local nx = 0
local banPs = ""
equip_patterns = {}
local cardNames = {}
local class2Name = {}
function patterns(class)
	if type(class)=="string" then
		return class2Name[class] or class
	end
	local bp = sgs.Sanguosha:getBanPackages()
	if table.concat(bp,"+")~=banPs then
		banPs = table.concat(bp,"+")
		nx = nx+1
		cardNames = {}
		equip_patterns = {}
		for id=0,sgs.Sanguosha:getCardCount()-1 do
			local c = sgs.Sanguosha:getEngineCard(id)
			if table.contains(cardNames,c:objectName()) then continue end
			if class2Name[c:getClassName()]==nil then class2Name[c:getClassName()] = c:objectName() end
			if string.sub(c:objectName(),1,1)=="_" or table.contains(bp,c:getPackage()) then continue end
			if c:getTypeId()<3 then table.insert(cardNames,c:objectName())
			else table.insert(equip_patterns,c:objectName()) end
		end
	end
	if class==true then return class2Name end
	return cardNames
end

local hcv = io.open("lua/ai/cstring")
if hcv then
	hcv:close()
	sgs.aiHandCardVisible = true
end
OnSkillTrigger = sgs.CreateTriggerSkill{
    name = "OnSkillTrigger",
	global = true,
	priority = {9,9,9,0,1},
	frequency = sgs.Skill_Compulsory,
    events = {sgs.EventPhaseStart,sgs.EventPhaseProceeding,sgs.CardsMoveOneTime,
	sgs.EventPhaseChanging,sgs.PreCardUsed,sgs.HpChanged},
    on_trigger = function(self,event,player,data,room)
		if event==sgs.CardsMoveOneTime then
	    	local move = data:toMoveOneTime()
			if move.to_place==sgs.Player_DiscardPile
			and (move.reason.m_reason&sgs.CardMoveReason_S_MASK_BASIC_REASON)==sgs.CardMoveReason_S_REASON_DISCARD
			and player:getPhase()==sgs.Player_Discard and player:getTag("zhengsu3"):toBool() then
				local suits = player:getTag("zhengsu_3"):toIntList()
				for _,id in sgs.qlist(move.card_ids)do
					suits:append(sgs.Sanguosha:getEngineCard(id):getSuit())
				end
				player:setTag("zhengsu_3",ToData(suits))
			end
   		elseif event==sgs.HpChanged then
		    local damage = data:toDamage()
			if damage.card then room:setTag("damage_caused_"..damage.card:toString(),data) end
			if damage.from and damage.from:isAlive() then
				for _,skill in sgs.qlist(damage.from:getVisibleSkillList())do
					if skill:property("ov_baonieNum"):toBool() then
						GainOvBaonieNum(damage.from,damage.damage)
						break
					end
				end
			end
			if damage.to and damage.to:isAlive() then
				for _,skill in sgs.qlist(damage.to:getVisibleSkillList())do
					if skill:property("ov_baonieNum"):toBool() then
						GainOvBaonieNum(damage.to,damage.damage)
						break
					end
				end
			end
        elseif event==sgs.PreCardUsed then
	       	local use = data:toCardUse()
			room:removeTag("damage_caused_"..use.card:toString())
			if use.from==player and use.card:getTypeId()>0
			and player:getPhase()==sgs.Player_Play then
				--player:speak("patterns="..use.card:objectName())
				for i=1,2 do
					if player:getTag("zhengsu"..i):toBool() then
						local zhengsu = player:getTag("zhengsu_"..i):toIntList()
						if i<2 then zhengsu:append(use.card:getNumber())
						else zhengsu:append(use.card:getSuit()) end
						player:setTag("zhengsu_"..i,ToData(zhengsu))
					end
				end
			end
        elseif event==sgs.EventPhaseChanging then
	     	local change = data:toPhaseChange()
			if change.to==sgs.Player_NotActive then
	         	for _,p in sgs.qlist(room:getAllPlayers())do
					for t,sf in pairs(sgs.shifa_skills)do
					   	if sf.m<1 or sf.playerId~=p:objectName() then continue end
						sf.m = sf.m-1
						room:setPlayerMark(p,"&"..sf.name.."+-+shifa",sf.m)
						if sf.m>0 then continue end
						Log_message("$shifa0",p,nil,nil,sf.name,"shifa")
						sf.effect(p,sf.x)
					end
					for t,wx in pairs(sgs.wangxing_skills)do
					   	if wx.x<1 or wx.playerId~=p:objectName() then continue end
						Log_message("$wangxing0",p,nil,nil,wx.x,"wangxing",wx.name)
						change = p:getCardCount()>=wx.x and p:canDiscard("he")
						if change then
							p:setTag("wangxing_ai",ToData(wx.name))
							change = room:askForDiscard(p,"wangxing",wx.x,wx.x,true,true,"wangxing0:"..wx.x..":"..wx.name)
						end
						wx.x = 0
						if change then continue end
						room:loseMaxHp(p,1,"wangxing")
					end
				end
				change = room:getTag("delayedPingdians"):toString():split("+")
				room:removeTag("delayedPingdians")
				for _,pdn in ipairs(change)do
					local moves = sgs.CardsMoveList()
					local pd = room:getTag(pdn):toPindian()
					if pd.from_card and room:getCardPlace(pd.from_card:getEffectiveId())==sgs.Player_PlaceTable then
						local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),pd.reason,"")
						moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
					end
					if pd.to_card and room:getCardPlace(pd.to_card:getEffectiveId())==sgs.Player_PlaceTable then
						local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),pd.to:objectName(),pd.reason,"")
						moves:append(sgs.CardsMoveStruct(pd.to_card:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
					end
					room:moveCardsAtomic(moves,true)
				end
			elseif change.from==sgs.Player_Discard then
				for i=1,3 do
					if player:getTag("zhengsu"..i):toBool() then
						local ids = player:getTag("zhengsu_"..i):toIntList()
						local can = true
						if i==1 then
							local n = 0
							for _,c in sgs.qlist(ids)do
								if c<=n then can = false end
								n = c
							end
							can = can and ids:length()>2
						elseif i==2 then
							local n = ids:first()
							for _,c in sgs.qlist(ids)do
								if c~=n then can = false end
								n = c
							end
							can = can and ids:length()>1
						elseif i==3 then
							local n = {}
							for _,c in sgs.qlist(ids)do
								if n[c] then can = false end
								n[c] = true
							end
							can = can and ids:length()>1
						end
						local msg = sgs.LogMessage()
						msg.type = "$zhengsu0"
						msg.from = player
						msg.arg = "zhengsu"
						msg.arg2 = "zhengsu_fail"
						ids = "zhengsu:"..i..":zhengsu_fail"
						player:removeTag("zhengsu"..i)
						if can then
							msg.arg2 = "zhengsu_successful"
							room:sendLog(msg)
							msg = room:getTag("zhengsuChoices"):toString()
							if msg=="" then msg = "drawCards_2+recover_1" end
							msg = room:askForChoice(player,"zhengsu",msg,data)
							if msg=="drawCards_2" or msg=="beishui" then player:drawCards(2,"zhengsu") end
							if msg=="recover_1" or msg=="beishui" then room:recover(player,sgs.RecoverStruct("zhengsu")) end
							ids = "zhengsu:"..i..":zhengsu_successful:"..msg
						else room:sendLog(msg) end
						local data2 = ToData(ids)
						player:removeTag("zhengsu_"..i)
						room:getThread():trigger(sgs.EventForDiy,room,player,data2)
						room:setPlayerMark(player,"&zhengsu+-+zhengsu"..i,0)
					end
				end
			end
        elseif event==sgs.EventPhaseStart
		or event==sgs.EventPhaseProceeding then
			local n = player:getTag("FinishPhase"):toInt()
			if n>0 then
				if n>=player:getPhase() then
					player:removeTag("FinishPhase")
				end
				return n==player:getPhase()
			end
 		end
    end,
}
IsProhibited = sgs.CreateProhibitSkill{
	name = "IsProhibited",
	is_prohibited = function(self,from,to,card)
		return card:getTypeId()>0 and to and to:property("aiNoTo"):toBool()
	end
}
addToSkills(OnSkillTrigger,IsProhibited)