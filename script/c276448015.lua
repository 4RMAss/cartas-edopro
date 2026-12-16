--Stinging Swordsman (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando ataca directamente al rival: devuelve a la mano todas las Magias y Trampas boca arriba de sus Zonas de Magias y Trampas
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOHAND)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function() return Duel.GetAttackTarget()==nil end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local g=Duel.GetMatchingGroup(s.filter,tp,0,LOCATION_SZONE,nil)
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,#g,0,0) end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(s.filter,tp,0,LOCATION_SZONE,nil)
		if #g>0 then Duel.SendtoHand(g,nil,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
function s.filter(c)
	return c:IsFaceup() and c:GetSequence()<5 and c:IsAbleToHand()
end
