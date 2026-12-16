--Black Magic Ritual (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_RELEASE+CATEGORY_TOGRAVE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={30208479,46986414}
function s.matfilter(c)
	return c:IsMonster() and c:IsAttackBelow(1500) and c:IsReleasable() and (c:IsFaceup() or c:IsLocation(LOCATION_HAND))
		and not c:IsCode(46986414)
end
function s.needfilter(c)
	return c:IsFaceup() and c:IsCode(46986414) and c:IsAbleToGrave()
end
function s.rfilter(c,e,tp)
	return c:IsCode(30208479) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_RITUAL,tp,false,true)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then
		local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
		local ng=Duel.GetMatchingGroup(s.needfilter,tp,LOCATION_MZONE,0,nil)
		if #mg<2 or #ng==0 then return false end
		local onfield=mg:FilterCount(Card.IsLocation,nil,LOCATION_MZONE)
		return Duel.GetLocationCount(tp,LOCATION_MZONE)+math.min(onfield,2)+1>0
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
	local ng=Duel.GetMatchingGroup(s.needfilter,tp,LOCATION_MZONE,0,nil)
	if #mg<2 or #ng==0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RELEASE)
	local rg=mg:Select(tp,2,2,nil)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local gg=ng:Select(tp,1,1,nil)
	--el monstruo de Ritual puede estar en la mano o el Deck; si no está, aparece igual
	local sc=nil
	local sg=Duel.GetMatchingGroup(s.rfilter,tp,LOCATION_HAND|LOCATION_DECK,0,nil,e,tp)
	if #sg>0 then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		sc=sg:Select(tp,1,1,nil):GetFirst()
	else
		sc=Duel.CreateToken(tp,30208479)
	end
	sc:SetMaterial(rg)
	Duel.ReleaseRitualMaterial(rg)
	Duel.SendtoGrave(gg,REASON_EFFECT)
	Duel.BreakEffect()
	if Duel.GetLocationCount(tp,LOCATION_MZONE)>0
		and Duel.SpecialSummon(sc,SUMMON_TYPE_RITUAL,tp,tp,false,true,POS_FACEUP)>0 then
		sc:CompleteProcedure()
	end
end
