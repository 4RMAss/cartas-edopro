--Curse of the Masked Beast (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Se usa para Invocar por Ritual "The Masked Beast" de tu mano o Deck
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_RELEASE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={49064413}
function s.matfilter(c)
	return c:IsMonster() and c:HasLevel() and c:IsReleasable() and (c:IsFaceup() or c:IsLocation(LOCATION_HAND))
end
function s.rfilter(c,e,tp)
	return c:IsCode(49064413) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_RITUAL,tp,false,true)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then
		local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
		local rg=Duel.GetMatchingGroup(s.rfilter,tp,LOCATION_HAND|LOCATION_DECK,0,nil,e,tp)
		mg:Sub(rg)
		return #rg>0 and mg:IsExists(Card.IsAttribute,1,nil,ATTRIBUTE_LIGHT) and mg:IsExists(Card.IsAttribute,1,nil,ATTRIBUTE_DARK)
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local sc=Duel.SelectMatchingCard(tp,s.rfilter,tp,LOCATION_HAND|LOCATION_DECK,0,1,1,nil,e,tp):GetFirst()
	if not sc then return end
	local mg=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,e:GetHandler())
	mg:RemoveCard(sc)
	if not (mg:IsExists(Card.IsAttribute,1,nil,ATTRIBUTE_LIGHT) and mg:IsExists(Card.IsAttribute,1,nil,ATTRIBUTE_DARK)) then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RELEASE)
	local rg=mg:FilterSelect(tp,Card.IsAttribute,1,1,nil,ATTRIBUTE_LIGHT)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RELEASE)
	rg:Merge(mg:FilterSelect(tp,Card.IsAttribute,1,1,rg:GetFirst(),ATTRIBUTE_DARK))
	if not rg or #rg==0 then return end
	sc:SetMaterial(rg)
	Duel.ReleaseRitualMaterial(rg)
	Duel.BreakEffect()
	if Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.SpecialSummon(sc,SUMMON_TYPE_RITUAL,tp,tp,false,true,POS_FACEUP)>0 then
		sc:CompleteProcedure()
	end
end
