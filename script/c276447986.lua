--Defenders Intersect (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo en la Battle Phase: cada jugador elige 1 monstruo en Defensa que controle; sus efectos quedan negados hasta la End
	--Phase, pasan a Ataque y batallan entre sí
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DISABLE+CATEGORY_POSITION)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetHintTiming(0,TIMING_BATTLE_START|TIMING_BATTLE_END)
	e1:SetCondition(function() return Duel.IsBattlePhase() and not Duel.IsDamageStep() and not Duel.GetAttacker() end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(Card.IsDefensePos,tp,LOCATION_MZONE,0,1,nil)
			and Duel.IsExistingMatchingCard(Card.IsDefensePos,tp,0,LOCATION_MZONE,1,nil) end
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_POSCHANGE)
		local m1=Duel.SelectMatchingCard(tp,Card.IsDefensePos,tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
		Duel.Hint(HINT_SELECTMSG,1-tp,HINTMSG_POSCHANGE)
		local m2=Duel.SelectMatchingCard(1-tp,Card.IsDefensePos,1-tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
		if not (m1 and m2) then return end
		for tc in aux.Next(Group.FromCards(m1,m2)) do
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_DISABLE)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			tc:RegisterEffect(e1)
			local e2=e1:Clone()
			e2:SetCode(EFFECT_DISABLE_EFFECT)
			tc:RegisterEffect(e2)
		end
		Duel.ChangePosition(Group.FromCards(m1,m2),POS_FACEUP_ATTACK)
		if m1:IsAttackPos() and m2:IsAttackPos() and m1:IsLocation(LOCATION_MZONE) and m2:IsLocation(LOCATION_MZONE) then
			local a,d=m1,m2
			if not Duel.IsTurnPlayer(tp) then a,d=m2,m1 end
			Duel.CalculateDamage(a,d)
		end
	end)
	c:RegisterEffect(e1)
end
