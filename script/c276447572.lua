--Inferno Reckless Summon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
--only while there is a face-up monster on each player's side of the field
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsExistingMatchingCard(Card.IsFaceup,tp,LOCATION_MZONE,0,1,nil)
		and Duel.IsExistingMatchingCard(Card.IsFaceup,tp,0,LOCATION_MZONE,1,nil)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,PLAYER_ALL,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE)
end
function s.spfilter(c,code,e,p)
	return c:IsCode(code) and c:IsCanBeSpecialSummoned(e,0,p,false,false,POS_FACEUP_ATTACK)
end
function s.selfilter(c,e,p)
	return c:IsFaceup() and Duel.IsExistingMatchingCard(s.spfilter,p,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,nil,c:GetCode(),e,p)
end
--a player selects 1 monster on their side of the field and Special Summons all cards with that same name
function s.summon(e,p)
	local ft=Duel.GetLocationCount(p,LOCATION_MZONE)
	if ft<=0 then return end
	if ft>1 and Duel.IsPlayerAffectedByEffect(p,CARD_BLUEEYES_SPIRIT) then ft=1 end
	Duel.Hint(HINT_SELECTMSG,p,HINTMSG_FACEUP)
	local tc=Duel.SelectMatchingCard(p,s.selfilter,p,LOCATION_MZONE,0,1,1,nil,e,p):GetFirst()
	if not tc then return end
	local g=Duel.GetMatchingGroup(aux.NecroValleyFilter(s.spfilter),p,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,nil,tc:GetCode(),e,p)
	if #g>ft then
		Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
		g=g:Select(p,ft,ft,nil)
	end
	for sc in g:Iter() do
		Duel.SpecialSummonStep(sc,0,p,p,false,false,POS_FACEUP_ATTACK)
	end
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	s.summon(e,tp)
	s.summon(e,1-tp)
	Duel.SpecialSummonComplete()
end
