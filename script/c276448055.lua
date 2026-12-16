--Rainbow Neos (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--"Elemental HERO Neos" + 1 monstruo "Ultimate Crystal"
	Fusion.AddProcMix(c,true,true,CARD_NEOS,aux.FilterBoolFunctionEx(Card.IsSetCard,SET_ULTIMATE_CRYSTAL))
	--No puede ser invocado de Modo Especial excepto por Invocación por Fusión
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(aux.fuslimit)
	c:RegisterEffect(e0)
	--Una vez por turno: manda 1 de estas cartas al Cementerio para barajar en el Deck las cartas indicadas
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TODECK)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
s.listed_names={CARD_NEOS}
s.listed_series={SET_ULTIMATE_CRYSTAL}
s.material_setcode={SET_ULTIMATE_CRYSTAL}
function s.opts(tp)
	local o1=Duel.IsExistingMatchingCard(Card.IsAbleToGraveAsCost,tp,LOCATION_MZONE,0,1,nil)
		and Duel.IsExistingMatchingCard(Card.IsAbleToDeck,tp,0,LOCATION_MZONE,1,nil)
	local o2=Duel.IsExistingMatchingCard(function(tc) return tc:IsSpellTrap() and tc:IsAbleToGraveAsCost() end,tp,LOCATION_ONFIELD,0,1,nil)
		and Duel.IsExistingMatchingCard(Card.IsSpellTrap,tp,0,LOCATION_ONFIELD,1,nil)
	local o3=Duel.IsPlayerCanDiscardDeckAsCost(tp,1) and Duel.IsExistingMatchingCard(Card.IsAbleToDeck,tp,0,LOCATION_GRAVE,1,nil)
	return o1,o2,o3
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	local o1,o2,o3=s.opts(tp)
	if chk==0 then return o1 or o2 or o3 end
	local op=Duel.SelectEffect(tp,{o1,aux.Stringid(id,0)},{o2,aux.Stringid(id,1)},{o3,aux.Stringid(id,2)})
	e:SetLabel(op)
	if op==1 then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		Duel.SendtoGrave(Duel.SelectMatchingCard(tp,Card.IsAbleToGraveAsCost,tp,LOCATION_MZONE,0,1,1,nil),REASON_COST)
		Duel.SetOperationInfo(0,CATEGORY_TODECK,Duel.GetFieldGroup(tp,0,LOCATION_MZONE),1,0,0)
	elseif op==2 then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		Duel.SendtoGrave(Duel.SelectMatchingCard(tp,function(tc) return tc:IsSpellTrap() and tc:IsAbleToGraveAsCost() end,tp,LOCATION_ONFIELD,0,1,1,nil),REASON_COST)
		Duel.SetOperationInfo(0,CATEGORY_TODECK,nil,1,1-tp,LOCATION_ONFIELD)
	else
		Duel.DiscardDeck(tp,1,REASON_COST)
		Duel.SetOperationInfo(0,CATEGORY_TODECK,nil,1,1-tp,LOCATION_GRAVE)
	end
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local op=e:GetLabel()
	local g
	if op==1 then g=Duel.GetMatchingGroup(Card.IsAbleToDeck,tp,0,LOCATION_MZONE,nil)
	elseif op==2 then g=Duel.GetMatchingGroup(function(tc) return tc:IsSpellTrap() and tc:IsAbleToDeck() end,tp,0,LOCATION_ONFIELD,nil)
	else g=Duel.GetMatchingGroup(aux.NecroValleyFilter(Card.IsAbleToDeck),tp,0,LOCATION_GRAVE,nil) end
	if #g>0 then Duel.SendtoDeck(g,nil,SEQ_DECKSHUFFLE,REASON_EFFECT) end
end
