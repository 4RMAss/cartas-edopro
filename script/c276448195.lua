--Advanced Dark (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--"Crystal Beast" -> "Advanced Crystal Beast"
local ADV={[69937550]=18847598,[32933942]=19963185,[21698716]=45236142,[68215963]=46358784,[7093411]=71620241,[95600067]=72843899,[32710364]=83575471}
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Cambia 1 "Crystal Beast" de tu mano o campo por su "Advanced Crystal Beast" (tratado como el mismo nombre)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_FZONE)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.swfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,1,nil,e,tp) end
	end)
	e1:SetOperation(s.swop)
	c:RegisterEffect(e1)
	--Cuando un "Advanced Crystal Beast" tuyo batalla y fueras a recibir daño: puedes mandar 1 "Crystal Beast" de tu Deck al
	--Cementerio; ese daño de batalla pasa a ser 0
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_PRE_BATTLE_DAMAGE)
	e2:SetRange(LOCATION_FZONE)
	e2:SetCondition(function(e,tp,eg,ep)
		if ep~=tp then return false end
		local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
		local mc=(a and a:IsControler(tp)) and a or d
		return mc and mc:IsControler(tp) and mc:IsSetCard(SET_ADVANCED_CRYSTAL_BEAST)
	end)
	e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.cbfilter,tp,LOCATION_DECK,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		Duel.SendtoGrave(Duel.SelectMatchingCard(tp,s.cbfilter,tp,LOCATION_DECK,0,1,1,nil),REASON_COST)
	end)
	e2:SetOperation(function(e,tp) Duel.ChangeBattleDamage(tp,0) end)
	c:RegisterEffect(e2)
	--Mientras un "Ultimate Crystal" ataca: se niegan los efectos del monstruo del rival
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_DISABLE)
	e3:SetRange(LOCATION_FZONE)
	e3:SetTargetRange(0,LOCATION_MZONE)
	e3:SetTarget(function(e,tc)
		local a=Duel.GetAttacker()
		return a and a:IsControler(e:GetHandlerPlayer()) and a:IsSetCard(SET_ULTIMATE_CRYSTAL) and tc==Duel.GetAttackTarget()
	end)
	c:RegisterEffect(e3)
	local e4=e3:Clone()
	e4:SetCode(EFFECT_DISABLE_EFFECT)
	c:RegisterEffect(e4)
end
s.listed_series={SET_CRYSTAL_BEAST,SET_ADVANCED_CRYSTAL_BEAST,SET_ULTIMATE_CRYSTAL}
function s.cbfilter(c)
	return c:IsSetCard(SET_CRYSTAL_BEAST) and c:IsAbleToGraveAsCost()
end
function s.advof(c)
	return ADV[c:GetOriginalCode()]
end
function s.swfilter(c,e,tp)
	local adv=s.advof(c)
	if not adv or (c:IsLocation(LOCATION_MZONE) and c:IsFacedown()) then return false end
	return Duel.IsExistingMatchingCard(Card.IsCode,tp,LOCATION_DECK,0,1,nil,adv)
end
function s.swop(e,tp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SELECT)
	local tc=Duel.SelectMatchingCard(tp,s.swfilter,tp,LOCATION_HAND|LOCATION_MZONE,0,1,1,nil,e,tp):GetFirst()
	if not tc then return end
	local code=tc:GetOriginalCode()
	local ac=Duel.GetFirstMatchingCard(Card.IsCode,tp,LOCATION_DECK,0,nil,ADV[code])
	if not ac then return end
	local onfield=tc:IsLocation(LOCATION_MZONE)
	local pos=tc:GetPosition()
	if onfield then Duel.ConfirmCards(1-tp,tc) end
	if Duel.SendtoDeck(tc,nil,SEQ_DECKSHUFFLE,REASON_EFFECT)==0 then return end
	if onfield then
		if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 or not Duel.SpecialSummonStep(ac,0,tp,tp,true,false,pos) then return end
	else
		if Duel.SendtoHand(ac,nil,REASON_EFFECT)==0 then return end
		Duel.ConfirmCards(1-tp,ac)
	end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_ADD_CODE)
	e1:SetValue(code)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD&~(RESET_TOFIELD|RESET_TOHAND))
	ac:RegisterEffect(e1)
	if onfield then Duel.SpecialSummonComplete() end
	Duel.ShuffleDeck(tp)
end
