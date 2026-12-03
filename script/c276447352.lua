--Surprise Attack from Beyond (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Your Main Phase 2 ends and you conduct the Battle Phase again in this same turn (the turn does not advance);
--after that Battle Phase come Main Phase 2 and the End Phase as usual. It also works with a revived
--"The Winged Dragon of Ra" or any Divine-Beast (they can attack in that Battle Phase).
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsTurnPlayer(tp) and Duel.IsPhase(PHASE_MAIN2)
end
--monsters that were Normal or Special Summoned this turn
function s.sumfilter(c)
	return c:IsStatus(STATUS_SUMMON_TURN) or c:IsStatus(STATUS_SPSUMMON_TURN)
end
function s.atkfilter(c)
	return c:IsFaceup() and s.sumfilter(c) and c:CanAttack() and c:GetFlagEffect(id)==0
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not Duel.ConductBattlePhaseAgain then return s.fallback(c,tp,true) end
	--Conduct the Battle Phase again this turn
	Duel.ConductBattlePhaseAgain(tp)
	Duel.SkipPhase(tp,PHASE_MAIN2,RESET_PHASE|PHASE_MAIN2,1)
	--During that Battle Phase, only monsters that were Normal or Special Summoned this turn can attack
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e1:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e1:SetTargetRange(LOCATION_MZONE,0)
	e1:SetTarget(function(e,c) return not s.sumfilter(c) end)
	e1:SetReset(RESET_PHASE|PHASE_BATTLE)
	Duel.RegisterEffect(e1,tp)
end
--Without the engine of the server (e.g. duels outside "Anime Server by 4RMAss"), EDOPro cannot go back to the
--Battle Phase: then each attack of that Battle Phase is declared right away, one after another (you can stop
--whenever you want), and every attack declaration is real (your opponent can respond to it, e.g. "Negate Attack").
function s.fallback(c,tp,multi)
	local st={done=false}
	if multi then
		--after each battle: declare another attack?
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetCode(EVENT_PHASE+PHASE_BATTLE)
		e1:SetOperation(function(e,tp)
			if st.done or not s.attack(c,tp) then st.done=true e:Reset() end
		end)
		e1:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e1,tp)
		--an effect that ends the Battle Phase (e.g. "Negate Attack") ends this one
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e2:SetCode(EVENT_CHAIN_END)
		e2:SetOperation(function(e,tp)
			if st.done then e:Reset() return end
			if Duel.IsBattlePhase() and Duel.IsPlayerAffectedByEffect(tp,EFFECT_SKIP_BP) then st.done=true e:Reset() end
		end)
		e2:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e2,tp)
	end
	if not s.attack(c,tp) then st.done=true end
end
function s.attack(c,tp)
	if not Duel.IsExistingMatchingCard(s.atkfilter,tp,LOCATION_MZONE,0,1,nil) then return false end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACK)
	local sg=Duel.SelectMatchingCard(tp,s.atkfilter,tp,LOCATION_MZONE,0,1,1,true,nil)
	if not sg or #sg==0 then return false end
	local tc=sg:GetFirst()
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
		tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
		Duel.ForceAttack(tc,bg:GetFirst())
		return true
	end
	tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
	--direct attack: the game can only force an attack on a monster, so it becomes a direct attack just before
	--it is declared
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
