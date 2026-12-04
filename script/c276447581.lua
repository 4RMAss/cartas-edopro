--Gachi Battle (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local TRAP_SLUZER=276447580
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetOperation(s.actop)
	c:RegisterEffect(e1)
	--During their Main Phase, the turn player Special Summons 1 Level 4 or lower monster from their Deck (they choose when)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetProperty(EFFECT_FLAG_BOTH_SIDE)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(s.igcon)
	e2:SetTarget(s.igtg)
	e2:SetOperation(s.igop)
	c:RegisterEffect(e2)
	--Mark the start of each Main Phase
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_PHASE_START+PHASE_MAIN1)
	e3:SetRange(LOCATION_SZONE)
	e3:SetOperation(function(e) s.mark(e:GetHandler()) end)
	c:RegisterEffect(e3)
	local e4=e3:Clone()
	e4:SetCode(EVENT_PHASE_START+PHASE_MAIN2)
	c:RegisterEffect(e4)
	--It is mandatory: if the player ends the Main Phase without doing it, it is done then (still in that Main Phase)
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetCode(EVENT_ADJUST)
	e5:SetRange(LOCATION_SZONE)
	e5:SetCondition(s.forcecon)
	e5:SetOperation(s.forceop)
	c:RegisterEffect(e5)
end
--flag id: done this turn; flag id+1: the current Main Phase is in progress (it is reset when that Main Phase ends)
function s.mark(c)
	c:RegisterFlagEffect(id+1,RESET_EVENT+RESETS_STANDARD+RESET_PHASE+Duel.GetCurrentPhase(),0,1)
end
function s.actop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:IsRelateToEffect(e) and Duel.IsMainPhase() then s.mark(c) end
end
function s.pending(c,p)
	return c:GetFlagEffect(id)==0 and not Duel.IsPlayerAffectedByEffect(p,TRAP_SLUZER)
end
function s.spfilter(c,e,p)
	return c:IsLevelBelow(4) and c:IsCanBeSpecialSummoned(e,0,p,false,false,POS_FACEUP_ATTACK)
end
function s.igcon(e,tp)
	return Duel.IsTurnPlayer(tp) and s.pending(e:GetHandler(),tp)
end
function s.igtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
		and Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_DECK,0,1,nil,e,tp) end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_DECK)
end
function s.igop(e,tp,eg,ep,ev,re,r,rp)
	s.summon(e,tp)
end
function s.forcecon(e)
	local c=e:GetHandler()
	return Duel.IsMainPhase() and c:GetFlagEffect(id+1)==0 and s.pending(c,Duel.GetTurnPlayer())
end
function s.forceop(e,tp,eg,ep,ev,re,r,rp)
	local p=Duel.GetTurnPlayer()
	if Duel.GetLocationCount(p,LOCATION_MZONE)>0 and Duel.IsExistingMatchingCard(s.spfilter,p,LOCATION_DECK,0,1,nil,e,p) then
		Duel.Hint(HINT_CARD,0,id)
	end
	s.summon(e,p)
end
function s.summon(e,p)
	local c=e:GetHandler()
	c:RegisterFlagEffect(id,RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END,0,1)
	if Duel.GetLocationCount(p,LOCATION_MZONE)<=0 then return end
	Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
	local tc=Duel.SelectMatchingCard(p,s.spfilter,p,LOCATION_DECK,0,1,1,nil,e,p):GetFirst()
	if not tc or Duel.SpecialSummon(tc,0,p,p,false,false,POS_FACEUP_ATTACK)==0 then return end
	--Destroyed during the End Phase (even if this card is no longer on the field)
	tc:RegisterFlagEffect(id,RESET_EVENT+RESETS_STANDARD,EFFECT_FLAG_CLIENT_HINT,1,0,aux.Stringid(id,0))
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_PHASE+PHASE_END)
	e1:SetCountLimit(1)
	e1:SetLabelObject(tc)
	e1:SetCondition(function(ef) return ef:GetLabelObject():GetFlagEffect(id)>0 end)
	e1:SetOperation(function(ef)
		Duel.Hint(HINT_CARD,0,id)
		Duel.Destroy(ef:GetLabelObject(),REASON_EFFECT)
	end)
	e1:SetReset(RESET_PHASE+PHASE_END)
	Duel.RegisterEffect(e1,p)
end
