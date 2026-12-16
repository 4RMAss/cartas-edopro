--Heraldry Record (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Duel.EnableGlobalFlag(GLOBALFLAG_DETACH_EVENT)
	--Cuando el rival desacopla Material Xyz para activar el efecto de una carta: niega ese efecto
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DISABLE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_CHAINING)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
		return rp==1-tp and s[0]~=nil and Duel.GetChainInfo(ev,CHAININFO_CHAIN_ID)==s[0] and Duel.IsChainDisablable(ev)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DISABLE,eg,1,0,0) end)
	e1:SetOperation(function(e,tp,eg,ep,ev) Duel.NegateEffect(ev) end)
	c:RegisterEffect(e1)
	aux.GlobalCheck(s,function()
		s[0]=nil
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_DETACH_MATERIAL)
		ge1:SetOperation(function(e,tp,eg,ep,ev,re,r)
			local cid=Duel.GetCurrentChain()
			if cid>0 and (r&REASON_COST)~=0 then s[0]=Duel.GetChainInfo(cid,CHAININFO_CHAIN_ID) end
		end)
		Duel.RegisterEffect(ge1,0)
	end)
end
