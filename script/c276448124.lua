--Grandram (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si el rival controla un Monstruo Xyz, puedes invocar esta carta de tu mano en Ataque boca arriba
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_SPSUMMON_PROC)
	e1:SetProperty(EFFECT_FLAG_UNCOPYABLE+EFFECT_FLAG_SPSUM_PARAM)
	e1:SetTargetRange(POS_FACEUP_ATTACK,0)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,c)
		if c==nil then return true end
		local tp=c:GetControler()
		return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsType(TYPE_XYZ) end,tp,0,LOCATION_MZONE,1,nil)
	end)
	c:RegisterEffect(e1)
	--No puede ser usado como Material Xyz excepto para la Invocación por Xyz de un monstruo de TIERRA
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e2:SetCode(EFFECT_CANNOT_BE_XYZ_MATERIAL)
	e2:SetValue(function(e,xc) if not xc then return false end return not xc:IsAttribute(ATTRIBUTE_EARTH) end)
	c:RegisterEffect(e2)
end
