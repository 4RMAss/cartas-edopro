--Gachi Battle (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local TRAP_SLUZER=276447580
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetHintTiming(0,TIMING_MAIN_END)
	e1:SetOperation(s.actop)
	c:RegisterEffect(e1)
	--During each player's Main Phase, that player must Special Summon 1 Level 4 or lower monster from their Deck
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_PHASE_START+PHASE_MAIN1)
	e2:SetRange(LOCATION_SZONE)
	e2:SetOperation(s.spop)
	c:RegisterEffect(e2)
	local e3=e2:Clone()
	e3:SetCode(EVENT_PHASE_START+PHASE_MAIN2)
	c:RegisterEffect(e3)
end
function s.actop(e,tp,eg,ep,ev,re,r,rp)
	if e:GetHandler():IsRelateToEffect(e) and Duel.IsMainPhase() then
		s.spop(e,tp,eg,ep,ev,re,r,rp)
	end
end
function s.spfilter(c,e,p)
	return c:IsLevelBelow(4) and c:IsCanBeSpecialSummoned(e,0,p,false,false,POS_FACEUP_ATTACK)
end
function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local p=Duel.GetTurnPlayer()
	--once per turn for each copy; a player unaffected by Continuous Traps (Trap Sluzer) is not forced
	if c:GetFlagEffect(id)>0 or Duel.IsPlayerAffectedByEffect(p,TRAP_SLUZER) then return end
	if Duel.GetLocationCount(p,LOCATION_MZONE)<=0 then return end
	local g=Duel.GetMatchingGroup(s.spfilter,p,LOCATION_DECK,0,nil,e,p)
	if #g==0 then return end
	Duel.Hint(HINT_CARD,0,id)
	Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
	local tc=g:Select(p,1,1,nil):GetFirst()
	if Duel.SpecialSummon(tc,0,p,p,false,false,POS_FACEUP_ATTACK)==0 then return end
	c:RegisterFlagEffect(id,RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END,0,1)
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
	Duel.RegisterEffect(e1,tp)
end
