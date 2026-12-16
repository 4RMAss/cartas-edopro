--Delta Crow - Anti Reverse (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo mientras controles un "Blackwing" boca arriba: destruye todas las cartas boca abajo del rival. Si controlas 3 o
	--más "Blackwing", puedes activarla desde tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(function(e,tp) return s.bwcount(tp)>0 end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=Duel.GetMatchingGroup(Card.IsFacedown,tp,0,LOCATION_ONFIELD,nil)
		if chk==0 then return #g>0 end
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,#g,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(Card.IsFacedown,tp,0,LOCATION_ONFIELD,nil)
		if #g>0 then Duel.Destroy(g,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_TRAP_ACT_IN_HAND)
	e2:SetCondition(function(e) return s.bwcount(e:GetHandlerPlayer())>=3 end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_BLACKWING}
function s.bwcount(tp)
	return Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_BLACKWING) end,tp,LOCATION_MZONE,0,nil)
end
