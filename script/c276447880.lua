--Meklord Emperor Creation (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Manda "Wise Core", "Grand Core" y "Sky Core" de tu mano al Cementerio; invoca 1 "Meklord Astro Mekanikle" de tu mano,
	--Deck o Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=Duel.GetMatchingGroup(Card.IsAbleToGraveAsCost,tp,LOCATION_HAND,0,nil)
		if chk==0 then return g:IsExists(Card.IsCode,1,nil,100000055) and g:IsExists(Card.IsCode,1,nil,100000067) and g:IsExists(Card.IsCode,1,nil,100000066) end
		local sg=Group.CreateGroup()
		for _,code in ipairs({100000055,100000067,100000066}) do
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
			sg:Merge(g:FilterSelect(tp,Card.IsCode,1,1,nil,code))
		end
		Duel.SendtoGrave(sg,REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,nil,e,tp) end
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE)
	end)
	e1:SetOperation(function(e,tp)
		if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local g=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.spfilter),tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,1,nil,e,tp)
		if #g>0 then Duel.SpecialSummon(g,0,tp,tp,true,false,POS_FACEUP) end
	end)
	c:RegisterEffect(e1)
end
s.listed_names={100000055,100000067,100000066,63468625}
function s.spfilter(c,e,tp)
	return c:IsCode(63468625) and c:IsCanBeSpecialSummoned(e,0,tp,true,false)
end
