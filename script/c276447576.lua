--Monster Baton (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--"That monster's effect": its effects that you activate yourself (Ignition and Quick Effects). They are activated
--as this card's effect, with their own conditions, costs and targets (an Ignition Effect only when it could be
--activated: your Main Phase, with no chain).
s.sent={}
s.used={}
function s.initial_effect(c)
	--Activate: send 1 Effect Monster from your hand to the Graveyard
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(s.actcost)
	e1:SetOperation(s.actop)
	c:RegisterEffect(e1)
	--activate that monster's effect as this card's effect
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(s.effcon)
	e2:SetCost(s.effcost)
	e2:SetTarget(s.efftg)
	e2:SetOperation(s.effop)
	c:RegisterEffect(e2)
end
function s.cfilter(c)
	return c:IsType(TYPE_EFFECT) and c:IsMonster() and c:IsAbleToGraveAsCost()
end
function s.actcost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.cfilter,tp,LOCATION_HAND,0,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local tc=Duel.SelectMatchingCard(tp,s.cfilter,tp,LOCATION_HAND,0,1,1,nil):GetFirst()
	Duel.SendtoGrave(tc,REASON_COST)
	e:SetLabelObject(tc)
end
function s.actop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=e:GetLabelObject()
	if not (c:IsRelateToEffect(e) and tc) then return end
	s.sent[c]={card=tc,level=tc:GetOriginalLevel()}
	s.used[c]=false
	c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
end
--the effects of that monster that can be activated now as this card's effect
function s.effects(e,tp,eg,ep,ev,re,r,rp,activating)
	local info=s.sent[e:GetHandler()]
	local res={}
	if not info then return res end
	local cat,prop=e:GetCategory(),e:GetProperty()
	for _,te in ipairs({info.card:GetOwnEffects()}) do
		local ok=te:IsHasType(EFFECT_TYPE_IGNITION)
			or (te:IsHasType(EFFECT_TYPE_QUICK_O|EFFECT_TYPE_QUICK_F) and te:GetCode()==EVENT_FREE_CHAIN)
		if ok and te:IsHasType(EFFECT_TYPE_IGNITION) and not activating then
			ok=Duel.IsTurnPlayer(tp) and Duel.IsMainPhase() and Duel.GetCurrentChain()==0
		end
		if ok then
			e:SetCategory(te:GetCategory())
			e:SetProperty(te:GetProperty())
			local con,cost,tg=te:GetCondition(),te:GetCost(),te:GetTarget()
			ok=(not con or con(e,tp,eg,ep,ev,re,r,rp))
				and (not cost or cost(e,tp,eg,ep,ev,re,r,rp,0))
				and (not tg or tg(e,tp,eg,ep,ev,re,r,rp,0))
		end
		if ok then table.insert(res,te) end
	end
	e:SetCategory(cat)
	e:SetProperty(prop)
	return res
end
function s.effcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():GetFlagEffect(id)>0 and s.sent[e:GetHandler()]~=nil
end
--after the first time: send 1 Effect Monster with the same Level from your hand to the Graveyard
function s.lvfilter(c,lv)
	return s.cfilter(c) and c:IsLevel(lv)
end
function s.effcost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	local info=s.sent[c]
	if not s.used[c] then
		if chk==0 then return true end
		s.used[c]=true
		return
	end
	if chk==0 then return info and Duel.IsExistingMatchingCard(s.lvfilter,tp,LOCATION_HAND,0,1,nil,info.level) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local g=Duel.SelectMatchingCard(tp,s.lvfilter,tp,LOCATION_HAND,0,1,1,nil,info.level)
	Duel.SendtoGrave(g,REASON_COST)
end
function s.efftg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then
		local te=e:GetLabelObject()
		local tg=te and te:GetTarget()
		return tg and tg(e,tp,eg,ep,ev,re,r,rp,0,chkc)
	end
	local effs=s.effects(e,tp,eg,ep,ev,re,r,rp,chk~=0)
	if chk==0 then return #effs>0 end
	if #effs==0 then return end
	local te=effs[1]
	if #effs>1 then
		local descs={}
		for _,eff in ipairs(effs) do table.insert(descs,eff:GetDescription()) end
		te=effs[Duel.SelectOption(tp,table.unpack(descs))+1]
	end
	Duel.Hint(HINT_OPSELECTED,1-tp,te:GetDescription())
	e:SetLabelObject(te)
	e:GetChainData().monster_baton=te
	e:SetCategory(te:GetCategory())
	e:SetProperty(te:GetProperty())
	local cost=te:GetCost()
	if cost then cost(e,tp,eg,ep,ev,re,r,rp,1) end
	local tg=te:GetTarget()
	if tg then tg(e,tp,eg,ep,ev,re,r,rp,1) end
end
function s.effop(e,tp,eg,ep,ev,re,r,rp)
	local te=e:GetChainData().monster_baton
	e:SetCategory(0)
	e:SetProperty(0)
	local op=te and te:GetOperation()
	if op then op(e,tp,eg,ep,ev,re,r,rp) end
end
