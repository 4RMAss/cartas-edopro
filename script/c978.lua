--Script: 4RMAss · Anime Server by 4RMAss
--奇跡の銀河 / Miracle Galaxy (Anime)
--Your Main Phase 2 ends and you conduct the Battle Phase again in this same turn (the turn does not advance);
--after that Battle Phase come Main Phase 2 and the End Phase as usual.
local s,id=GetID()
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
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
function s.atkfilter(c)
	return c:IsFaceup() and c:CanAttack()
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not Duel.ConductBattlePhaseAgain then return s.fallback(c,tp,false) end
	--Conduct your Battle Phase once again this turn
	Duel.ConductBattlePhaseAgain(tp)
	Duel.SkipPhase(tp,PHASE_MAIN2,RESET_PHASE|PHASE_MAIN2,1)
	--Only 1 monster you control can attack during that Battle Phase (as "The Dark Door")
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e1:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e1:SetTargetRange(LOCATION_MZONE,0)
	e1:SetCondition(function(e) return e:GetLabel()~=0 end)
	e1:SetTarget(function(e,c) return c:GetFieldID()~=e:GetLabel() end)
	e1:SetReset(RESET_PHASE|PHASE_BATTLE)
	Duel.RegisterEffect(e1,tp)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetCode(EVENT_ATTACK_ANNOUNCE)
	e2:SetLabelObject(e1)
	e2:SetCondition(function(e,tp,eg) return eg:GetFirst():IsControler(tp) and e:GetLabelObject():GetLabel()==0 end)
	e2:SetOperation(function(e,tp,eg) e:GetLabelObject():SetLabel(eg:GetFirst():GetFieldID()) end)
	e2:SetReset(RESET_PHASE|PHASE_BATTLE)
	Duel.RegisterEffect(e2,tp)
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
