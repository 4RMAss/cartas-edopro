--Rainbow Life (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Descarta 1 carta: se anula todo el daño que recibiste este turno antes de activarla y, además, ganas LP iguales a ese daño
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_RECOVER)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetHintTiming(0,TIMING_END_PHASE)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(Card.IsDiscardable,tp,LOCATION_HAND,0,1,e:GetHandler()) end
		Duel.DiscardHand(tp,Card.IsDiscardable,1,1,REASON_COST|REASON_DISCARD)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return (s.dmg[tp] or 0)>0 end
		Duel.SetOperationInfo(0,CATEGORY_RECOVER,nil,0,tp,(s.dmg[tp] or 0)*2)
	end)
	e1:SetOperation(function(e,tp)
		local d=s.dmg[tp] or 0
		if d>0 then Duel.Recover(tp,d*2,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
	aux.GlobalCheck(s,function()
		s.dmg={[0]=0,[1]=0}
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_DAMAGE)
		ge1:SetOperation(function(e,tp,eg,ep,ev) s.dmg[ep]=(s.dmg[ep] or 0)+ev end)
		Duel.RegisterEffect(ge1,0)
		local ge2=Effect.CreateEffect(c)
		ge2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge2:SetCode(EVENT_TURN_END)
		ge2:SetOperation(function() s.dmg[0]=0 s.dmg[1]=0 end)
		Duel.RegisterEffect(ge2,0)
	end)
end
