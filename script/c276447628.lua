--Celtic Guardian (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Inmune a las ilusiones: no le afectan los efectos de los monstruos de Tipo Ilusión
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_IMMUNE_EFFECT)
	e1:SetValue(function(e,te) return te:IsMonsterEffect() and te:GetHandler():IsRace(RACE_ILLUSION) end)
	c:RegisterEffect(e1)
end
