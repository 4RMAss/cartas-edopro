--Dark Magic Curtain (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Este turno cada jugador puede invocar 1 "Dark Magician" de su Deck pagando la mitad de sus LP
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={CARD_DARK_MAGICIAN}
function s.filter(c,e,p)
	return c:IsCode(CARD_DARK_MAGICIAN) and c:IsCanBeSpecialSummoned(e,0,p,false,false)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	for _,p in ipairs({tp,1-tp}) do
		if Duel.GetLocationCount(p,LOCATION_MZONE)>0 and Duel.IsExistingMatchingCard(s.filter,p,LOCATION_DECK,0,1,nil,e,p)
			and Duel.SelectYesNo(p,aux.Stringid(id,0)) then
			Duel.PayLPCost(p,Duel.GetLP(p)//2)
			Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
			local g=Duel.SelectMatchingCard(p,s.filter,p,LOCATION_DECK,0,1,1,nil,e,p)
			if #g>0 then Duel.SpecialSummon(g,0,p,p,false,false,POS_FACEUP) end
		end
	end
end
