-- 司天紫成·注略篇 AI
-- 依据：extensions/sitianzicheng.lua 及 sitianzichengwu.lua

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
