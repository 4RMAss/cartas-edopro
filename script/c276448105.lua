--Blade Bounzer (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si atacó y el rival controla un monstruo al final del Damage Step: descarta 1 carta; puede atacar otra vez a un
	--monstruo del rival en esta Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_DAMAGE_STEP_END)
	e1:SetCondition(function(e,tp)
		local c=e:GetHandler()
		return Duel.GetAttacker()==c and c:IsRelateToBattle() and c:CanChainAttack(0,true) and Duel.GetFieldGroupCount(tp,0,LOCATION_MZONE)>0
	end)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(Card.IsDiscardable,tp,LOCATION_HAND,0,1,nil) end
		Duel.DiscardHand(tp,Card.IsDiscardable,1,1,REASON_COST|REASON_DISCARD)
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		if not c:IsRelateToEffect(e) then return end
		Duel.ChainAttack()
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_CANNOT_DIRECT_ATTACK)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE)
		c:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
end
