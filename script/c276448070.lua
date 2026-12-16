--Commander of Swords (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando el rival roba en su robo normal, si hay un Guerrero de LUZ boca arriba en el campo: revela lo robado; si es una
	--Magia/Trampa, aplica 1: destruir la carta revelada, o destruir 1 Magia/Trampa que controle el rival
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_DRAW)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
		return ep==1-tp and (r&REASON_RULE)~=0 and Duel.IsPhase(PHASE_DRAW)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_WARRIOR) and tc:IsAttribute(ATTRIBUTE_LIGHT) end,tp,LOCATION_MZONE,LOCATION_MZONE,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetTargetCard(eg)
	end)
	e1:SetOperation(function(e,tp,eg)
		local g=eg:Filter(Card.IsLocation,nil,LOCATION_HAND)
		if #g==0 then return end
		Duel.ConfirmCards(tp,g)
		local sg=g:Filter(Card.IsSpellTrap,nil)
		if #sg>0 then
			local b2=Duel.IsExistingMatchingCard(Card.IsSpellTrap,tp,0,LOCATION_ONFIELD,1,nil)
			local op=Duel.SelectEffect(tp,{true,aux.Stringid(id,0)},{b2,aux.Stringid(id,1)})
			if op==1 then
				Duel.Destroy(sg,REASON_EFFECT)
			else
				Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
				local dg=Duel.SelectMatchingCard(tp,Card.IsSpellTrap,tp,0,LOCATION_ONFIELD,1,1,nil)
				Duel.HintSelection(dg)
				Duel.Destroy(dg,REASON_EFFECT)
			end
		end
		Duel.ShuffleHand(1-tp)
	end)
	c:RegisterEffect(e1)
end
