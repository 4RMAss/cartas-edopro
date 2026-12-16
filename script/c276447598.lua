--Photon Delta Wing (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Mientras controles otro "Photon Delta Wing", el rival no puede declarar ataques
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(0,LOCATION_MZONE)
	e1:SetCondition(s.condition)
	c:RegisterEffect(e1)
end
s.listed_names={47051709}
function s.condition(e)
	local c=e:GetHandler()
	return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(47051709) end,
		c:GetControler(),LOCATION_MZONE,0,1,c)
end
