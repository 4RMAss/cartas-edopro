--Power Break (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo mientras controles "Power Tool Dragon" boca arriba: devuelve todas las Cartas de Equipo del campo al Deck de sus
	--dueños; 500 de daño al rival por cada carta devuelta
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TODECK+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(function(e,tp)
		return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(2403771) end,tp,LOCATION_MZONE,0,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=Duel.GetMatchingGroup(s.filter,tp,LOCATION_SZONE,LOCATION_SZONE,nil)
		if chk==0 then return #g>0 end
		Duel.SetOperationInfo(0,CATEGORY_TODECK,g,#g,0,0)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,#g*500)
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(s.filter,tp,LOCATION_SZONE,LOCATION_SZONE,nil)
		if #g==0 then return end
		Duel.SendtoDeck(g,nil,SEQ_DECKSHUFFLE,REASON_EFFECT)
		local ct=Duel.GetOperatedGroup():FilterCount(Card.IsLocation,nil,LOCATION_DECK|LOCATION_EXTRA)
		if ct>0 then Duel.Damage(1-tp,ct*500,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
s.listed_names={2403771}
function s.filter(c)
	return c:IsFaceup() and c:IsType(TYPE_EQUIP) and c:IsAbleToDeck()
end
