--Black Illusion Ritual (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Invoca por Ritual "Relinquished" ofreciendo monstruos de tu mano o campo cuyos Niveles sumen 1 o más; "Relinquished"
	--no tiene que estar en tu mano ni en tu Deck
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_RELEASE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then
			local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
			return #mg>0 and (Duel.GetLocationCount(tp,LOCATION_MZONE)>0 or mg:IsExists(Card.IsLocation,1,nil,LOCATION_MZONE))
		end
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK)
	end)
	e1:SetOperation(function(e,tp)
		local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
		if #mg==0 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RELEASE)
		local rg=mg:Select(tp,1,#mg,nil)
		if #rg==0 then return end
		local sc
		local sg=Duel.GetMatchingGroup(s.rfilter,tp,LOCATION_HAND|LOCATION_DECK,0,nil,e,tp)
		if #sg>0 then
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
			sc=sg:Select(tp,1,1,nil):GetFirst()
		else
			sc=Duel.CreateToken(tp,64631466)
		end
		sc:SetMaterial(rg)
		Duel.ReleaseRitualMaterial(rg)
		Duel.BreakEffect()
		if Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.SpecialSummon(sc,SUMMON_TYPE_RITUAL,tp,tp,false,true,POS_FACEUP)>0 then
			sc:CompleteProcedure()
		end
	end)
	c:RegisterEffect(e1)
end
s.listed_names={64631466}
function s.matfilter(c)
	return c:IsMonster() and c:HasLevel() and c:GetLevel()>=1 and c:IsReleasable() and (c:IsFaceup() or c:IsLocation(LOCATION_HAND))
end
function s.rfilter(c,e,tp)
	return c:IsCode(64631466) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_RITUAL,tp,false,true)
end
