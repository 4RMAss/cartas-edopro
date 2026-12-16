--Ruthless Denial (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Manda al Cementerio 1 monstruo al azar que controles y 1 carta al azar de la mano del rival
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TOGRAVE+CATEGORY_HANDES)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(Card.IsAbleToGrave,tp,LOCATION_MZONE,0,1,nil)
			and Duel.GetFieldGroupCount(tp,0,LOCATION_HAND)>0 end
		Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,nil,1,tp,LOCATION_MZONE)
		Duel.SetOperationInfo(0,CATEGORY_HANDES,nil,0,1-tp,1)
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(Card.IsAbleToGrave,tp,LOCATION_MZONE,0,nil)
		if #g==0 or Duel.SendtoGrave(g:RandomSelect(tp,1),REASON_EFFECT)==0 then return end
		local hg=Duel.GetFieldGroup(tp,0,LOCATION_HAND)
		if #hg>0 then Duel.SendtoGrave(hg:RandomSelect(tp,1),REASON_EFFECT|REASON_DISCARD) end
	end)
	c:RegisterEffect(e1)
end
