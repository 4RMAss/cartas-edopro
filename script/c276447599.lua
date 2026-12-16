--Kaitoptera (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si ataca, el rival no puede activar efectos de Monstruos de Efecto hasta el final del Damage Step
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e1:SetCode(EFFECT_CANNOT_ACTIVATE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(0,1)
	e1:SetCondition(function(e) return Duel.GetAttacker()==e:GetHandler() end)
	e1:SetValue(function(e,re,tp) return re:IsMonsterEffect() end)
	c:RegisterEffect(e1)
end
