--Black Magic Ritual (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_RELEASE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={30208479}
function s.matfilter(c)
	return c:IsMonster() and c:HasLevel() and c:IsReleasable() and (c:IsFaceup() or c:IsLocation(LOCATION_HAND))
end
function s.rfilter(c,e,tp)
	return c:IsCode(30208479) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_RITUAL,tp,false,true)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then
		local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
		return mg:GetSum(Card.GetLevel)>=8 and (Duel.GetLocationCount(tp,LOCATION_MZONE)>0 or mg:IsExists(Card.IsLocation,1,nil,LOCATION_MZONE))
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
	if mg:GetSum(Card.GetLevel)<8 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RELEASE)
	local rg=mg:SelectWithSumGreater(tp,Card.GetLevel,8)
	if not rg or #rg==0 then return end
	local sc
	local sg=Duel.GetMatchingGroup(s.rfilter,tp,LOCATION_HAND|LOCATION_DECK,0,nil,e,tp)
	if #sg>0 then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		sc=sg:Select(tp,1,1,nil):GetFirst()
	else
		sc=Duel.CreateToken(tp,30208479)
	end
	sc:SetMaterial(rg)
	Duel.ReleaseRitualMaterial(rg)
	Duel.BreakEffect()
	if Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.SpecialSummon(sc,SUMMON_TYPE_RITUAL,tp,tp,false,true,POS_FACEUP)>0 then
		sc:CompleteProcedure()
	end
end
