--Rai Rider (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si batalla contra un monstruo del rival: ese monstruo no puede atacar durante el siguiente turno del rival
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_BATTLED)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local bc=c:GetBattleTarget()
		if not (bc and bc:IsRelateToBattle() and bc:IsControler(1-tp)) then return end
		local turn=Duel.GetTurnCount()+(Duel.IsTurnPlayer(tp) and 1 or 2)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_CANNOT_ATTACK)
		e1:SetLabel(turn)
		e1:SetCondition(function(e) return Duel.GetTurnCount()==e:GetLabel() end)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,3)
		bc:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
end
