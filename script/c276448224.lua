--King's Consonance (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Niega un ataque directo de un monstruo del rival; luego destierra 4 monstruos de tu Cementerio (con al menos 1 Cantante)
	--e invoca 1 Monstruo de Sincronía de Nivel 8 o menor de tu Deck Extra
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_REMOVE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) and Duel.GetAttackTarget()==nil end)
	e1:SetOperation(function(e,tp)
		if not Duel.NegateAttack() then return end
		local g=Duel.GetMatchingGroup(aux.NecroValleyFilter(s.rmfilter),tp,LOCATION_GRAVE,0,nil)
		if #g<4 or not g:IsExists(Card.IsType,1,nil,TYPE_TUNER)
			or not Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_EXTRA,0,1,nil,e,tp) then return end
		if not Duel.SelectYesNo(tp,aux.Stringid(id,0)) then return end
		Duel.BreakEffect()
		local rg=aux.SelectUnselectGroup(g,e,tp,4,4,function(sg) return sg:IsExists(Card.IsType,1,nil,TYPE_TUNER) end,1,tp,HINTMSG_REMOVE)
		if #rg<4 or Duel.Remove(rg,POS_FACEUP,REASON_EFFECT)<4 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local sg=Duel.SelectMatchingCard(tp,s.spfilter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp)
		if #sg>0 then Duel.SpecialSummon(sg,0,tp,tp,false,false,POS_FACEUP) end
	end)
	c:RegisterEffect(e1)
end
function s.rmfilter(c)
	return c:IsMonster() and c:IsAbleToRemove()
end
function s.spfilter(c,e,tp)
	return c:IsType(TYPE_SYNCHRO) and c:IsLevelBelow(8) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
		and Duel.GetLocationCountFromEx(tp,tp,nil,c)>0
end
