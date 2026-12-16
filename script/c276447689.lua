--Stray Cat (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Mientras esté boca arriba en Ataque, el rival no puede elegir como objetivo de un ataque a otros monstruos
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(0,LOCATION_MZONE)
	e1:SetCondition(function(e) local c=e:GetHandler() return c:IsFaceup() and c:IsAttackPos() end)
	e1:SetValue(function(e,tc) return tc~=e:GetHandler() end)
	c:RegisterEffect(e1)
end
