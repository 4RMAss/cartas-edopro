--Test Fusion (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Manda 2 monstruos de tu mano al Cementerio: invoca 1 Monstruo de Fusión "Gladiator Beast" de tu Extra Deck que tenga
	--exactamente 2 Materiales de Fusión, ignorando sus condiciones de Invocación
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=Duel.GetMatchingGroup(function(tc) return tc:IsMonster() and tc:IsAbleToGraveAsCost() end,tp,LOCATION_HAND,0,nil)
		if chk==0 then return #g>=2 end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		Duel.SendtoGrave(g:Select(tp,2,2,nil),REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.filter,tp,LOCATION_EXTRA,0,1,nil,e,tp) end
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
	end)
	e1:SetOperation(function(e,tp)
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local g=Duel.SelectMatchingCard(tp,s.filter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp)
		if #g>0 then Duel.SpecialSummon(g,0,tp,tp,true,false,POS_FACEUP) end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_GLADIATOR_BEAST}
function s.filter(c,e,tp)
	return c:IsType(TYPE_FUSION) and c:IsSetCard(SET_GLADIATOR_BEAST) and c.min_material_count==2 and c.max_material_count==2
		and Duel.GetLocationCountFromEx(tp,tp,nil,c)>0 and c:IsCanBeSpecialSummoned(e,0,tp,true,false)
end
