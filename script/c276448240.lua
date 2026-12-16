--Gallis the Star Beast (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Revela esta carta de tu mano: manda la carta superior de tu Deck al Cementerio; si es un monstruo, daño al rival igual
	--a su Nivel x 100 e invoca esta carta; si no, destruye esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DECKDES+CATEGORY_DAMAGE+CATEGORY_SPECIAL_SUMMON+CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_HAND)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return not e:GetHandler():IsPublic() end end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return Duel.IsPlayerCanDiscardDeck(tp,1) and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and c:IsCanBeSpecialSummoned(e,0,tp,false,false) end
		Duel.SetOperationInfo(0,CATEGORY_DECKDES,nil,0,tp,1)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		Duel.ConfirmCards(1-tp,c)
		if Duel.DiscardDeck(tp,1,REASON_EFFECT)==0 then return end
		local tc=Duel.GetOperatedGroup():GetFirst()
		if not c:IsRelateToEffect(e) then return end
		if tc:IsMonster() then
			if tc:GetLevel()>0 then Duel.Damage(1-tp,tc:GetLevel()*100,REASON_EFFECT) end
			if Duel.GetLocationCount(tp,LOCATION_MZONE)>0 then Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP) end
		else
			Duel.Destroy(c,REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
end
