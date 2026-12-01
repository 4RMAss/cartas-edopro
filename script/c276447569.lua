--Shinato's Ark (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
--Basado en los scripts oficiales de Project Ignis (EDOPro), con licencia AGPL-3.0.
local s,id=GetID()
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e1)
	--Every monster sent to the GY is trapped in the ark (it leaves the Duel and stays inside this card)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EFFECT_SEND_REPLACE)
	e2:SetRange(LOCATION_SZONE)
	e2:SetTarget(s.reptg)
	e2:SetValue(s.repval)
	c:RegisterEffect(e2)
	--(also the monsters sent there by the rules, like the ones destroyed by battle)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_TO_GRAVE_REDIRECT)
	e3:SetRange(LOCATION_SZONE)
	e3:SetTargetRange(0xff,0xff)
	e3:SetTarget(s.ruletg)
	e3:SetValue(LOCATION_DECKBOT)
	c:RegisterEffect(e3)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e4:SetCode(EVENT_TO_DECK)
	e4:SetRange(LOCATION_SZONE)
	e4:SetOperation(s.ruleop)
	c:RegisterEffect(e4)
	--During your opponent's Battle Phase: Summon monsters from the ark in Defense Position
	local e5=Effect.CreateEffect(c)
	e5:SetDescription(aux.Stringid(id,0))
	e5:SetType(EFFECT_TYPE_QUICK_O)
	e5:SetCode(EVENT_FREE_CHAIN)
	e5:SetRange(LOCATION_SZONE)
	e5:SetCountLimit(1)
	e5:SetCondition(s.spcon)
	e5:SetTarget(s.sptg)
	e5:SetOperation(s.spop)
	c:RegisterEffect(e5)
	--Destroy all monsters in the ark: gain 500 LP for each
	local e6=Effect.CreateEffect(c)
	e6:SetDescription(aux.Stringid(id,1))
	e6:SetCategory(CATEGORY_RECOVER)
	e6:SetType(EFFECT_TYPE_QUICK_O)
	e6:SetCode(EVENT_FREE_CHAIN)
	e6:SetRange(LOCATION_SZONE)
	e6:SetCondition(function(e) return #s.ark(e:GetHandler())>0 end)
	e6:SetTarget(s.rectg)
	e6:SetOperation(s.recop)
	c:RegisterEffect(e6)
	--When this card leaves the field, the monsters in the ark go to the Graveyard
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e7:SetCode(EVENT_LEAVE_FIELD)
	e7:SetOperation(s.freeop)
	c:RegisterEffect(e7)
	--Destroyed: Special Summon "Shinato, King of a Higher Plane" from your hand or Deck
	--(if this card banished at least as many monsters as its Level)
	local e8=Effect.CreateEffect(c)
	e8:SetDescription(aux.Stringid(id,2))
	e8:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e8:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e8:SetProperty(EFFECT_FLAG_DELAY)
	e8:SetCode(EVENT_DESTROYED)
	e8:SetCondition(function(e) return e:GetHandler():IsPreviousLocation(LOCATION_ONFIELD) end)
	e8:SetTarget(s.shtg)
	e8:SetOperation(s.shop)
	c:RegisterEffect(e8)
end
s.listed_names={276447297}
--Monsters inside each ark, and how many monsters each ark banished with its effect
s.groups={}
s.banished={}
s.busy=false
function s.ark(c)
	local g=s.groups[c]
	if not g then
		g=Group.CreateGroup()
		g:KeepAlive()
		s.groups[c]=g
	end
	return g
end
--The trapped card leaves the Duel; its "sent to the GY" effects do not activate
function s.trap(c,g,tp)
	for tc in g:Iter() do
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
		e1:SetCode(EFFECT_CANNOT_TRIGGER)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD&~RESET_LEAVE)
		tc:RegisterEffect(e1)
	end
	Duel.DisableShuffleCheck()
	Duel.SendtoDeck(g,tp,-2,REASON_EFFECT)
	s.ark(c):Merge(Duel.GetOperatedGroup():Filter(aux.NOT(Card.IsLocation),nil,LOCATION_ALL))
end
function s.repfilter(c)
	return c:GetDestination()&LOCATION_GRAVE==LOCATION_GRAVE and c:IsMonster() and not c:IsType(TYPE_TOKEN)
end
function s.reptg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return not s.busy and eg:IsExists(s.repfilter,1,nil) end
	s.trap(e:GetHandler(),eg:Filter(s.repfilter,nil),tp)
	return true
end
function s.repval(e,c)
	return not s.busy and s.repfilter(c)
end
function s.ruletg(e,c)
	if not s.busy and c:IsMonster() and not c:IsType(TYPE_TOKEN) and c:IsReason(REASON_RULE) then
		c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD&~(RESET_TODECK|RESET_LEAVE),0,1)
		return true
	end
	return false
end
function s.ruleop(e,tp,eg,ep,ev,re,r,rp)
	local g=eg:Filter(function(c) return c:GetFlagEffect(id)>0 and c:IsMonster() and c:IsReason(REASON_RULE) end,nil)
	if #g>0 then s.trap(e:GetHandler(),g,tp) end
end
function s.spcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsTurnPlayer(1-tp) and Duel.IsBattlePhase() and #s.ark(e:GetHandler())>0
		and Duel.IsExistingMatchingCard(Card.IsAttackPos,tp,0,LOCATION_MZONE,1,nil)
end
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 end
end
function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=s.ark(c)
	local n=math.min(#g,Duel.GetLocationCount(tp,LOCATION_MZONE),Duel.GetMatchingGroupCount(Card.IsAttackPos,tp,0,LOCATION_MZONE,nil))
	if n<=0 then return end
	local cards,codes={},{}
	for tc in g:Iter() do cards[#cards+1]=tc codes[#codes+1]=tc:GetOriginalCode() end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local res={Duel.SelectCardsFromCodes(tp,1,n,false,true,table.unpack(codes))}
	for _,r in ipairs(res) do
		local tc=cards[r[2]]
		if tc and Duel.GetLocationCount(tp,LOCATION_MZONE)>0 then
			g:RemoveCard(tc)
			Duel.MoveToField(tc,tp,tp,LOCATION_MZONE,POS_FACEUP_DEFENSE,true)
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_SET_CONTROL)
			e1:SetValue(tp)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			tc:RegisterEffect(e1)
		end
	end
end
function s.rectg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_RECOVER,nil,0,tp,#s.ark(e:GetHandler())*500)
end
function s.recop(e,tp,eg,ep,ev,re,r,rp)
	local g=s.ark(e:GetHandler())
	if #g==0 then return end
	local sg=g:Clone()
	g:Clear()
	--the monsters destroyed by this effect are banished
	local c=e:GetHandler()
	s.busy=true
	Duel.Remove(sg,POS_FACEUP,REASON_EFFECT|REASON_DESTROY)
	s.busy=false
	local ct=Duel.GetOperatedGroup():FilterCount(Card.IsLocation,nil,LOCATION_REMOVED)
	s.banished[c]=(s.banished[c] or 0)+ct
	Duel.Recover(tp,#sg*500,REASON_EFFECT)
end
--only "Shinato, King of a Higher Plane (Anime)" (not the Ritual Monster)
function s.shfilter(c,e,tp,ct)
	return c:IsOriginalCode(276447297) and c:IsLevelBelow(ct) and c:IsCanBeSpecialSummoned(e,0,tp,true,false)
end
function s.shtg(e,tp,eg,ep,ev,re,r,rp,chk)
	local ct=s.banished[e:GetHandler()] or 0
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
		and Duel.IsExistingMatchingCard(s.shfilter,tp,LOCATION_HAND|LOCATION_DECK,0,1,nil,e,tp,ct) end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK)
end
function s.shop(e,tp,eg,ep,ev,re,r,rp)
	if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
	local ct=s.banished[e:GetHandler()] or 0
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local tc=Duel.SelectMatchingCard(tp,s.shfilter,tp,LOCATION_HAND|LOCATION_DECK,0,1,1,nil,e,tp,ct):GetFirst()
	if tc and Duel.SpecialSummon(tc,0,tp,tp,true,false,POS_FACEUP)>0 then
		tc:CompleteProcedure()
	end
end
function s.freeop(e,tp,eg,ep,ev,re,r,rp)
	local g=s.ark(e:GetHandler())
	if #g==0 then return end
	local sg=g:Clone()
	g:Clear()
	s.busy=true
	Duel.SendtoGrave(sg,REASON_RULE)
	s.busy=false
end
