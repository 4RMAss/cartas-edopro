--Dramatic Rescue (DM)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando se activa el efecto de una Trampa que elige como objetivo a un monstruo que controlas: devuélvelo a la mano y,
	--si lo haces, invoca 1 otro monstruo de tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TOHAND+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_CHAINING)
	e1:SetCondition(function(e,tp,eg,ep,ev,re)
		if not (re:IsTrapEffect() and re:IsHasProperty(EFFECT_FLAG_CARD_TARGET)) then return false end
		local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
		return g and g:IsExists(s.tfilter,1,nil,tp)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS):Filter(s.tfilter,nil,tp)
		if chk==0 then return #g>0 end
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND)
	end)
	e1:SetOperation(function(e,tp,eg,ep,ev)
		local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS):Filter(s.tfilter,nil,tp)
		if #g==0 then return end
		local tc=g:GetFirst()
		if #g>1 then Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RTOHAND) tc=g:Select(tp,1,1,nil):GetFirst() end
		if Duel.SendtoHand(tc,nil,REASON_EFFECT)==0 or not tc:IsLocation(LOCATION_HAND) then return end
		if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local sg=Duel.SelectMatchingCard(tp,Card.IsCanBeSpecialSummoned,tp,LOCATION_HAND,0,1,1,tc,e,0,tp,false,false)
		if #sg>0 then Duel.SpecialSummon(sg,0,tp,tp,false,false,POS_FACEUP) end
	end)
	c:RegisterEffect(e1)
end
function s.tfilter(c,tp)
	return c:IsLocation(LOCATION_MZONE) and c:IsControler(tp) and c:IsAbleToHand()
end
