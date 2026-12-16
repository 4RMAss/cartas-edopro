--Shine Palace (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo puede activarse si controlas "Toon World"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	e0:SetCondition(function(e,tp) return Duel.IsExistingMatchingCard(s.twfilter,tp,LOCATION_ONFIELD,0,1,nil) end)
	c:RegisterEffect(e0)
	--Tus monstruos de LUZ ganan 500 ATK
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetRange(LOCATION_SZONE)
	e1:SetTargetRange(LOCATION_MZONE,0)
	e1:SetTarget(function(e,tc) return tc:IsAttribute(ATTRIBUTE_LIGHT) end)
	e1:SetValue(500)
	c:RegisterEffect(e1)
	--Cuando "Toon World" deja el campo: destruye esta carta
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_LEAVE_FIELD)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e,tp,eg) return eg:IsExists(function(tc) return tc:IsPreviousPosition(POS_FACEUP) and tc:IsPreviousCodeOnField(15259703) end,1,nil) end)
	e2:SetOperation(function(e) Duel.Destroy(e:GetHandler(),REASON_EFFECT) end)
	c:RegisterEffect(e2)
end
s.listed_names={15259703}
function s.twfilter(c)
	return c:IsFaceup() and c:IsCode(15259703)
end
