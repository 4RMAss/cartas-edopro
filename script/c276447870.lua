--Absolute Buster (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Este turno se niegan los efectos de Magias/Trampas que negarían un ataque o impedirían la destrucción de cartas
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetCode(EVENT_CHAINING)
		e1:SetCondition(s.negcon)
		e1:SetOperation(function(e,tp,eg,ep,ev,re)
			Duel.Hint(HINT_CARD,0,id)
			Duel.NegateEffect(ev)
		end)
		e1:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e1,tp)
		--Las Magias/Trampas no protegen de la destrucción este turno
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD)
		e2:SetCode(EFFECT_DISABLE)
		e2:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
		e2:SetTarget(s.protfilter)
		e2:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e2,tp)
	end)
	c:RegisterEffect(e1)
end
local OFFENSIVE=CATEGORY_DESTROY|CATEGORY_REMOVE|CATEGORY_TOHAND|CATEGORY_TODECK|CATEGORY_TOGRAVE|CATEGORY_DAMAGE
	|CATEGORY_CONTROL|CATEGORY_SPECIAL_SUMMON|CATEGORY_DRAW|CATEGORY_SEARCH|CATEGORY_TOKEN|CATEGORY_DECKDES
	|CATEGORY_HANDES|CATEGORY_RELEASE|CATEGORY_RECOVER|CATEGORY_COUNTER|CATEGORY_POSITION|CATEGORY_DISABLE
function s.negcon(e,tp,eg,ep,ev,re,r,rp)
	if not re:IsSpellTrapEffect() or not Duel.IsChainDisablable(ev) or re:GetHandler():IsCode(id) then return false end
	if (re:GetCategory()&OFFENSIVE)~=0 then return false end
	--Responde a un ataque, o a un efecto que destruye cartas
	if Duel.IsBattlePhase() and Duel.GetAttacker() then return true end
	for i=1,ev-1 do
		local ce=Duel.GetChainInfo(i,CHAININFO_TRIGGERING_EFFECT)
		if ce and ce:IsHasCategory(CATEGORY_DESTROY) then return true end
	end
	return false
end
function s.protfilter(e,c)
	return c:IsFaceup() and c:IsSpellTrap() and c:IsContinuousSpellTrap()
		and Duel.IsExistingMatchingCard(function(mc) return mc:IsHasEffect(EFFECT_INDESTRUCTABLE_BATTLE) or mc:IsHasEffect(EFFECT_INDESTRUCTABLE_EFFECT) end,0,LOCATION_MZONE,LOCATION_MZONE,1,nil)
		and (c:GetCardTargetCount()>0 or c:GetEquipTarget()~=nil)
end
