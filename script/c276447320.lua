--Probability Change (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--It is activated only after seeing the result: when a die is rolled (or a coin is tossed), the players who have
--this card Set (since before this turn) are asked whether to activate it; then that result is negated and redone.
--(The effects of a face-down card do not work, so the check is a Duel effect shared by every copy.)
function s.initial_effect(c)
	aux.GlobalCheck(s,function()
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_TOSS_DICE_NEGATE)
		ge1:SetCondition(s.gcon)
		ge1:SetOperation(s.diceop)
		Duel.RegisterEffect(ge1,0)
		local ge2=ge1:Clone()
		ge2:SetCode(EVENT_TOSS_COIN_NEGATE)
		ge2:SetOperation(s.coinop)
		Duel.RegisterEffect(ge2,0)
	end)
end
--while a "Probability Change" is redoing a result, the new result does not ask again
s.busy=false
function s.pcfilter(c)
	return c:IsOriginalCode(id) and c:IsFacedown() and not c:IsStatus(STATUS_SET_TURN)
end
function s.gcon(e,tp,eg,ep,ev,re,r,rp)
	return not s.busy and Duel.IsExistingMatchingCard(s.pcfilter,0,LOCATION_SZONE,LOCATION_SZONE,1,nil)
end
--Ask the turn player first, then the other one; returns the card that was activated
function s.use()
	local first=Duel.GetTurnPlayer()
	for _,p in ipairs({first,1-first}) do
		local pc=Duel.GetMatchingGroup(s.pcfilter,p,LOCATION_SZONE,0,nil):GetFirst()
		if pc and Duel.SelectEffectYesNo(p,pc,aux.Stringid(id,0)) then
			Duel.ChangePosition(pc,POS_FACEUP)
			Duel.Hint(HINT_CARD,0,id)
			return pc,p
		end
	end
end
--The negated result was already shown; the new one is shown too and is never the same as the negated one
function s.diceop(e,tp,eg,ep,ev,re,r,rp)
	local pc,p=s.use()
	if not pc then return end
	local old={Duel.GetDiceResult()}
	local ch=Effect.CreateEffect(pc)
	ch:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	ch:SetCode(EFFECT_TOSS_DICE_CHOOSE)
	ch:SetOperation(function(ce)
		local res={}
		for i=1,#old do
			local n=Duel.GetRandomNumber(1,5)
			if n>=old[i] then n=n+1 end
			res[i]=n
		end
		Duel.SetDiceResult(table.unpack(res))
		ce:Reset()
	end)
	Duel.RegisterEffect(ch,p)
	s.busy=true
	Duel.TossDice(ep,ev&0xff,ev>>16)
	s.busy=false
	Duel.SendtoGrave(pc,REASON_RULE)
end
function s.coinop(e,tp,eg,ep,ev,re,r,rp)
	local pc,p=s.use()
	if not pc then return end
	local old={Duel.GetCoinResult()}
	local ch=Effect.CreateEffect(pc)
	ch:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	ch:SetCode(EFFECT_TOSS_COIN_CHOOSE)
	ch:SetOperation(function(ce)
		local res={}
		for i=1,#old do res[i]=1-old[i] end
		Duel.SetCoinResult(table.unpack(res))
		ce:Reset()
	end)
	Duel.RegisterEffect(ch,p)
	s.busy=true
	Duel.TossCoin(ep,ev)
	s.busy=false
	Duel.SendtoGrave(pc,REASON_RULE)
end
