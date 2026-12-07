--Lightning Talisman (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Negate the attack; all other players draw 1; each player takes 400 damage per card in their hand
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DRAW+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,PLAYER_ALL,1)
	Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,PLAYER_ALL,0)
end
--in a Tag Duel each team has 2 players: Duel.TagSwap changes to the other player of that team
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	Duel.NegateAttack()
	local cnt={[0]=Duel.GetPlayersCount(0),[1]=Duel.GetPlayersCount(1)}
	--all other players draw 1 card
	for p=0,1 do
		for i=1,cnt[p] do
			if not (p==tp and i==1) then Duel.Draw(p,1,REASON_EFFECT) end
			if cnt[p]>1 then Duel.TagSwap(p) end
		end
	end
	Duel.BreakEffect()
	--each player takes 400 damage for each card in their hand
	for p=0,1 do
		for i=1,cnt[p] do
			local ct=Duel.GetFieldGroupCount(p,LOCATION_HAND,0)
			if ct>0 then Duel.Damage(p,ct*400,REASON_EFFECT) end
			if cnt[p]>1 then Duel.TagSwap(p) end
		end
	end
end
