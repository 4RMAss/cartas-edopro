--Malevolent Catastrophe (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo del rival declara un ataque: manda todas las cartas del campo al Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TOGRAVE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=Duel.GetMatchingGroup(Card.IsAbleToGrave,tp,LOCATION_ONFIELD,LOCATION_ONFIELD,e:GetHandler())
		if chk==0 then return #g>0 end
		Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,g,#g,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(Card.IsAbleToGrave,tp,LOCATION_ONFIELD,LOCATION_ONFIELD,e:GetHandler())
		if #g>0 then Duel.SendtoGrave(g,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
