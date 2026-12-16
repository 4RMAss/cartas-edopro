--Eternal Reverse (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	aux.AddEquipProcedure(c,0)
	--Una vez por turno: pon boca abajo 1 Magia/Trampa boca arriba del rival; no puede activarse este turno
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_POSITION)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCountLimit(1)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.filter,tp,0,LOCATION_ONFIELD,1,nil) end
	end)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
	--Si el monstruo equipado fuera a ser destruido en batalla, puedes mandar esta carta al Cementerio en su lugar
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_EQUIP+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EFFECT_DESTROY_REPLACE)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		local ec=c:GetEquipTarget()
		if chk==0 then return ec and ec:IsReason(REASON_BATTLE) and not ec:IsReason(REASON_REPLACE) and c:IsAbleToGrave()
			and not c:IsStatus(STATUS_DESTROY_CONFIRMED) end
		return Duel.SelectEffectYesNo(tp,c,aux.Stringid(id,1))
	end)
	e2:SetOperation(function(e) Duel.SendtoGrave(e:GetHandler(),REASON_EFFECT|REASON_REPLACE) end)
	c:RegisterEffect(e2)
end
function s.filter(c)
	return c:IsFaceup() and c:IsSpellTrap() and c:IsCanTurnSet() and not c:IsLocation(LOCATION_PZONE)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SET)
	local tc=Duel.SelectMatchingCard(tp,s.filter,tp,0,LOCATION_ONFIELD,1,1,nil):GetFirst()
	if not tc then return end
	tc:CancelToGrave()
	if Duel.ChangePosition(tc,POS_FACEDOWN)>0 then
		Duel.RaiseEvent(tc,EVENT_SSET,e,REASON_EFFECT,tp,tp,0)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_CANNOT_TRIGGER)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
		tc:RegisterEffect(e1)
	end
end
