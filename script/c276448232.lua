--Tuning Collapse (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un Monstruo de Sincronía del rival es destruido en batalla: manda al Cementerio cartas de la parte superior del
	--Deck del rival iguales a su Nivel
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DECKDES)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BATTLE_DESTROYED)
	e1:SetProperty(EFFECT_FLAG_DAMAGE_STEP)
	e1:SetCondition(function(e,tp,eg) return eg:IsExists(s.filter,1,nil,tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local tc=eg:Filter(s.filter,nil,tp):GetMaxGroup(Card.GetLevel):GetFirst()
		if chk==0 then return Duel.IsPlayerCanDiscardDeck(1-tp,1) end
		e:SetLabel(tc:GetLevel())
		Duel.SetOperationInfo(0,CATEGORY_DECKDES,nil,0,1-tp,tc:GetLevel())
	end)
	e1:SetOperation(function(e,tp) Duel.DiscardDeck(1-tp,e:GetLabel(),REASON_EFFECT) end)
	c:RegisterEffect(e1)
end
function s.filter(c,tp)
	return c:IsPreviousControler(1-tp) and c:IsType(TYPE_SYNCHRO) and c:GetLevel()>0
end
