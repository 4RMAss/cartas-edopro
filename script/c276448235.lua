--Mirage (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Hasta el final de tu 3er turno (este cuenta como el 1º): los monstruos del rival no pueden atacarte directamente, y el
	--rival no puede activar efectos de Magias/Trampas que te elijan como objetivo
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local ct=Duel.IsTurnPlayer(tp) and 3 or 2
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetCode(EFFECT_CANNOT_DIRECT_ATTACK)
		e1:SetTargetRange(0,LOCATION_MZONE)
		e1:SetReset(RESET_PHASE|PHASE_END|RESET_SELF_TURN,ct)
		Duel.RegisterEffect(e1,tp)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD)
		e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e2:SetCode(EFFECT_CANNOT_ACTIVATE)
		e2:SetTargetRange(0,1)
		e2:SetValue(function(e,re) return re:IsSpellTrapEffect() and re:IsHasProperty(EFFECT_FLAG_PLAYER_TARGET) end)
		e2:SetReset(RESET_PHASE|PHASE_END|RESET_SELF_TURN,ct)
		Duel.RegisterEffect(e2,tp)
	end)
	c:RegisterEffect(e1)
end
