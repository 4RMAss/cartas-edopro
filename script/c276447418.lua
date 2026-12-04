--Meteor of Destruction (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
--Basado en los scripts oficiales de Project Ignis (EDOPro), con licencia AGPL-3.0.
local s,id=GetID()
function s.initial_effect(c)
	--damage
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(Cost.PayLP(500))
	e1:SetTarget(s.damtg)
	e1:SetOperation(s.damop)
	c:RegisterEffect(e1)
end
function s.damtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetTargetPlayer(1-tp)
	Duel.SetTargetParam(1000)
	Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,1000)
end
function s.atkfilter(c)
	return c:IsAttackPos()
end
function s.damop(e,tp,eg,ep,ev,re,r,rp)
	local p,d=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER,CHAININFO_TARGET_PARAM)
	Duel.Damage(p,d,REASON_EFFECT)
	--Then, you can select 1 monster your opponent controls and force it to attack:
	--it must attack a monster you control (its controller chooses which), or you directly if you control no monsters
	local g=Duel.GetMatchingGroup(s.atkfilter,tp,0,LOCATION_MZONE,nil)
	if #g>0 and Duel.SelectYesNo(tp,aux.Stringid(id,0)) then
		Duel.BreakEffect()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		local tc=g:Select(tp,1,1,nil):GetFirst()
		Duel.HintSelection(tc)
		if Duel.GetFieldGroupCount(tp,LOCATION_MZONE,0)==0 then
			Duel.CalculateDamage(tc,nil)
			return
		end
		local tg=Duel.GetMatchingGroup(Card.IsCanBeBattleTarget,tp,LOCATION_MZONE,0,nil,tc)
		if #tg==0 then return end
		Duel.Hint(HINT_SELECTMSG,1-tp,HINTMSG_ATTACKTARGET)
		local at=tg:Select(1-tp,1,1,nil):GetFirst()
		Duel.HintSelection(at)
		--attack outside of the Battle Phase (it does not use up your Battle Phase)
		Duel.CalculateDamage(tc,at)
	end
end
