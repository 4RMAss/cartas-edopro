--Script: 4RMAss · Anime Server by 4RMAss
--奇跡の銀河 / Miracle Galaxy (Anime)
--EDOPro cannot go back from Main Phase 2 to the Battle Phase, so that Battle Phase is conducted like this
--(in this same turn, the turn does not advance):
--after it resolves, the card stays face-up until the End Phase and you can use its effect (on the field, or in the GY
--or banished if it leaves the field) to declare an attack with 1 monster you control. Only 1 monster can attack.
--Attacking is optional. The attack is declared for real, so your opponent can respond to the attack declaration
--(e.g. "Negate Attack"). If an effect ends the Battle Phase, no attack can be declared.
local s,id=GetID()
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
	--stays face-up on the field until the End Phase
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_REMAIN_FIELD)
	c:RegisterEffect(e2)
	--declare an attack with 1 monster during that Battle Phase
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,0))
	e3:SetType(EFFECT_TYPE_IGNITION)
	e3:SetRange(LOCATION_SZONE|LOCATION_GRAVE|LOCATION_REMOVED)
	e3:SetCondition(s.atkcon)
	e3:SetOperation(s.atkop)
	c:RegisterEffect(e3)
	--remember whether each player took battle damage this turn
	aux.GlobalCheck(s,function()
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_BATTLE_DAMAGE)
		ge1:SetOperation(function(e,tp,eg,ep) Duel.RegisterFlagEffect(ep,id,RESET_PHASE|PHASE_END,0,1) end)
		Duel.RegisterEffect(ge1,0)
	end)
end
--During your Main Phase 2, if you took no battle damage during this turn's Battle Phase
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsTurnPlayer(tp) and Duel.IsPhase(PHASE_MAIN2) and Duel.GetFlagEffect(tp,id)==0
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	--the Battle Phase is conducted again this turn
	c:RegisterFlagEffect(id,RESET_PHASE|PHASE_END,0,1)
	if c:IsRelateToEffect(e) and c:IsLocation(LOCATION_SZONE) then
		--sent to the GY when the End Phase starts
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		e1:SetCode(EVENT_PHASE_START+PHASE_END)
		e1:SetRange(LOCATION_SZONE)
		e1:SetCountLimit(1)
		e1:SetOperation(function(e) Duel.SendtoGrave(e:GetHandler(),REASON_RULE) end)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
		c:RegisterEffect(e1)
	end
	--an effect that ends the Battle Phase (e.g. "Negate Attack") ends this one
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_CHAIN_END)
	e2:SetLabelObject(c)
	e2:SetOperation(s.endop)
	e2:SetReset(RESET_PHASE|PHASE_END)
	Duel.RegisterEffect(e2,tp)
end
function s.endop(e,tp,eg,ep,ev,re,r,rp)
	if Duel.IsBattlePhase() and Duel.IsPlayerAffectedByEffect(tp,EFFECT_SKIP_BP) then
		e:GetLabelObject():ResetFlagEffect(id)
		e:Reset()
	end
end
function s.filter(c)
	return c:IsFaceup() and c:CanAttack()
end
function s.atkcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():GetFlagEffect(id)>0 and Duel.IsPhase(PHASE_MAIN2)
		and Duel.IsExistingMatchingCard(s.filter,tp,LOCATION_MZONE,0,1,nil)
end
--only 1 monster you control can attack during that Battle Phase
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:GetFlagEffect(id)==0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACK)
	local sg=Duel.SelectMatchingCard(tp,s.filter,tp,LOCATION_MZONE,0,1,1,true,nil)
	if not sg or #sg==0 then return end
	if s.declare(c,tp,sg:GetFirst()) then c:ResetFlagEffect(id) end
end
--a real attack declaration: the opponent can respond to it
function s.declare(c,tp,tc)
	--it may have attacked already in the first Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_EXTRA_ATTACK)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_IGNORE_IMMUNE)
	e1:SetValue(99)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	tc:RegisterEffect(e1,true)
	local g,direct=tc:GetAttackableTarget()
	if #g==0 and not direct then return false end
	if #g>0 and not (direct and Duel.SelectYesNo(tp,31)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACKTARGET)
		local bg=g:Select(tp,1,1,true,nil)
		if not bg or #bg==0 then return false end
		Duel.ForceAttack(tc,bg:GetFirst())
		return true
	end
	--direct attack: the game can only force an attack on a monster, so the attack is changed to a direct attack
	--just before it is declared
	local dummy=g:GetFirst()
	local se=nil
	if not dummy then
		se=Effect.CreateEffect(c)
		se:SetType(EFFECT_TYPE_FIELD)
		se:SetCode(EFFECT_SELF_ATTACK)
		se:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		se:SetTargetRange(1,0)
		se:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(se,tp)
		dummy=tc
	end
	local ce=Effect.CreateEffect(c)
	ce:SetType(EFFECT_TYPE_SINGLE)
	ce:SetCode(EFFECT_ATTACK_COST)
	ce:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_IGNORE_IMMUNE)
	ce:SetCost(aux.TRUE)
	ce:SetOperation(function(e)
		if se then se:Reset() end
		Duel.ChangeAttackTarget(nil)
		Duel.AttackCostPaid()
		e:Reset()
	end)
	ce:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	tc:RegisterEffect(ce,true)
	Duel.ForceAttack(tc,dummy)
	return true
end
