--Destruction Trigger (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando una carta que controlas es destruida por el efecto de una Magia/Trampa: el rival manda al Cementerio las 5
	--cartas superiores de su Deck
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DECKDES)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_DESTROYED)
	e1:SetProperty(EFFECT_FLAG_DAMAGE_STEP+EFFECT_FLAG_DELAY)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
		return (r&REASON_EFFECT)~=0 and re and re:IsSpellTrapEffect()
			and eg:IsExists(function(tc) return tc:IsPreviousControler(tp) and tc:IsPreviousLocation(LOCATION_ONFIELD) end,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return Duel.IsPlayerCanDiscardDeck(1-tp,1) end
		Duel.SetOperationInfo(0,CATEGORY_DECKDES,nil,0,1-tp,5) end)
	e1:SetOperation(function(e,tp) Duel.DiscardDeck(1-tp,5,REASON_EFFECT) end)
	c:RegisterEffect(e1)
end
