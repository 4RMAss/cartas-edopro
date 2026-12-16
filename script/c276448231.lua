--Convert Ghost (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando exactamente 1 monstruo que controlas es elegido por el efecto de una carta: puedes cambiar ese objetivo a 1
	--monstruo de tu Cementerio; después, esta carta se vuelve a colocar boca abajo en vez de ir al Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_CHAINING)
	e1:SetCondition(function(e,tp,eg,ep,ev,re)
		if not re:IsHasProperty(EFFECT_FLAG_CARD_TARGET) then return false end
		local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
		return g and #g==1 and g:GetFirst():IsLocation(LOCATION_MZONE) and g:GetFirst():IsControler(tp)
	end)
	e1:SetOperation(function(e,tp,eg,ep,ev)
		local c=e:GetHandler()
		local g=Duel.GetMatchingGroup(aux.NecroValleyFilter(Card.IsMonster),tp,LOCATION_GRAVE,0,nil)
		if #g>0 and Duel.SelectYesNo(tp,aux.Stringid(id,0)) then
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
			local tc=g:Select(tp,1,1,nil):GetFirst()
			Duel.HintSelection(tc)
			Duel.ChangeTargetCard(ev,Group.FromCards(tc))
		end
		if c:IsRelateToEffect(e) then
			c:CancelToGrave()
			Duel.ChangePosition(c,POS_FACEDOWN)
			Duel.RaiseEvent(c,EVENT_SSET,e,REASON_EFFECT,tp,tp,0)
		end
	end)
	c:RegisterEffect(e1)
end
