--Chain Close (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando una carta del campo es destruida: el rival no puede activar Magias ni Trampas hasta la End Phase; no se pueden
	--activar Magias ni Trampas en respuesta a esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_DESTROYED)
	e1:SetCondition(function(e,tp,eg) return eg:IsExists(Card.IsPreviousLocation,1,nil,LOCATION_ONFIELD) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetChainLimit(function(ce) return not ce:IsSpellTrapEffect() end) end)
	e1:SetOperation(function(e,tp)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e1:SetCode(EFFECT_CANNOT_ACTIVATE)
		e1:SetTargetRange(0,1)
		e1:SetValue(function(e,re) return re:IsSpellTrapEffect() and re:IsHasType(EFFECT_TYPE_ACTIVATE) end)
		e1:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e1,tp)
	end)
	c:RegisterEffect(e1)
end
