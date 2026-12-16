--Topologina Sassabee (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local SET_TOPOLOGINA=0x57b
function s.initial_effect(c)
	c:EnableReviveLimit()
	--2+ monstruos "Topologina"
	Link.AddProcedure(c,aux.FilterBoolFunctionEx(Card.IsSetCard,SET_TOPOLOGINA),2,99)
	--Cuando es Invocada por Enlace: puedes devolver a tu mano los monstruos "Topologina" usados para su Invocación
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOHAND)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetCondition(function(e) return e:GetHandler():IsSummonType(SUMMON_TYPE_LINK) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=e:GetHandler():GetMaterial():Filter(s.filter,nil,tp)
		if chk==0 then return #g>0 end
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,#g,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local g=e:GetHandler():GetMaterial():Filter(aux.NecroValleyFilter(s.filter),nil,tp)
		if #g>0 then Duel.SendtoHand(g,nil,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
function s.filter(c,tp)
	return c:IsSetCard(SET_TOPOLOGINA) and c:IsLocation(LOCATION_GRAVE) and c:IsControler(tp) and c:IsAbleToHand()
end
