--Overlay Owl (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Paga 600 LP: quita 1 material Xyz de un monstruo en el campo
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCost(Cost.PayLP(600))
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.CheckRemoveOverlayCard(tp,1,1,1,REASON_EFFECT) end
	end)
	e1:SetOperation(function(e,tp) Duel.RemoveOverlayCard(tp,1,1,1,1,REASON_EFFECT) end)
	c:RegisterEffect(e1)
end
