--Raidraptor - Nest (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Si controlas 2 monstruos "Raidraptor" con el mismo nombre: añade 1 "Raidraptor" con ese nombre de tu Deck o Cementerio a tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_SZONE)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.pairfilter,tp,LOCATION_MZONE,0,1,nil,tp) end
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK|LOCATION_GRAVE)
	end)
	e1:SetOperation(function(e,tp)
		if not e:GetHandler():IsRelateToEffect(e) then return end
		local pg=Duel.GetMatchingGroup(s.pairfilter,tp,LOCATION_MZONE,0,nil,tp)
		if #pg==0 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		local code=pg:Select(tp,1,1,nil):GetFirst():GetCode()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
		local g=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.thfilter),tp,LOCATION_DECK|LOCATION_GRAVE,0,1,1,nil,code)
		if #g>0 then
			Duel.SendtoHand(g,nil,REASON_EFFECT)
			Duel.ConfirmCards(1-tp,g)
		end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_RAIDRAPTOR}
function s.thfilter(c,code)
	return c:IsSetCard(SET_RAIDRAPTOR) and c:IsMonster() and c:IsCode(code) and c:IsAbleToHand()
end
function s.pairfilter(c,tp)
	return c:IsFaceup() and c:IsSetCard(SET_RAIDRAPTOR)
		and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(c:GetCode()) end,tp,LOCATION_MZONE,0,1,c)
		and Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK|LOCATION_GRAVE,0,1,nil,c:GetCode())
end
