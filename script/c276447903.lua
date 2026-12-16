--Iron Chain Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Synchro.AddProcedure(c,nil,1,1,Synchro.NonTuner(nil),1,99)
	c:EnableReviveLimit()
	--Gana 200 ATK por cada monstruo "Iron Chain" en tu Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(function(e,c) return Duel.GetMatchingGroupCount(function(tc) return tc:IsSetCard(SET_IRON_CHAIN) and tc:IsMonster() end,c:GetControler(),LOCATION_GRAVE,0,nil)*200 end)
	c:RegisterEffect(e1)
	--Cuando destruye en batalla un monstruo del rival: manda al Cementerio tantas cartas de la parte de arriba del Deck del
	--rival como el Nivel del monstruo destruido
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_DECKDES)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_BATTLE_DESTROYING)
	e2:SetCondition(aux.bdcon)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local bc=e:GetHandler():GetBattleTarget()
		local lv=bc and bc:GetLevel() or 0
		if chk==0 then return lv>0 and Duel.IsPlayerCanDiscardDeck(1-tp,1) end
		e:SetLabel(lv)
		Duel.SetOperationInfo(0,CATEGORY_DECKDES,nil,0,1-tp,lv)
	end)
	e2:SetOperation(function(e,tp) Duel.DiscardDeck(1-tp,e:GetLabel(),REASON_EFFECT) end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_IRON_CHAIN}
