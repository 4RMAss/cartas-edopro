--Overlay Chain (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	aux.AddEquipProcedure(c,0,s.eqfilter)
	--Si el monstruo equipado no tiene materiales Xyz: destruye esta carta y roba 1 carta
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_ADJUST)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCondition(function(e)
		local ec=e:GetHandler():GetEquipTarget()
		return ec and ec:GetOverlayCount()==0 and not e:GetHandler():IsStatus(STATUS_DESTROY_CONFIRMED)
	end)
	e1:SetOperation(function(e,tp)
		Duel.Hint(HINT_CARD,0,id)
		if Duel.Destroy(e:GetHandler(),REASON_EFFECT)>0 then Duel.Draw(tp,1,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
	--Los materiales Xyz del monstruo equipado no son afectados por efectos de cartas del rival
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_IMMUNE_EFFECT)
	e2:SetRange(LOCATION_SZONE)
	e2:SetTargetRange(LOCATION_OVERLAY,0)
	e2:SetTarget(function(e,tc) local ec=e:GetHandler():GetEquipTarget() return ec and tc:GetOverlayTarget()==ec end)
	e2:SetValue(function(e,te) return te:GetOwnerPlayer()~=e:GetHandlerPlayer() end)
	c:RegisterEffect(e2)
end
function s.eqfilter(c)
	return c:IsFaceup() and c:IsType(TYPE_XYZ)
end
