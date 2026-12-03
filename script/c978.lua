--Script: 4RMAss · Anime Server by 4RMAss
--奇跡の銀河 / Miracle Galaxy (Anime)
--The second Battle Phase happens in this same turn (the turn does not advance): 1 monster you control
--declares 1 attack, a real battle (attack declaration, Damage Step and destruction by battle).
local s,id=GetID()
function s.initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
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
function s.filter(c)
	return c:IsFaceup() and c:CanAttack()
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.filter,tp,LOCATION_MZONE,0,1,nil) end
end
--only 1 monster you control can attack during that Battle Phase
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACK)
	local tc=Duel.SelectMatchingCard(tp,s.filter,tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
	if not tc then return end
	--it may have attacked already in the first Battle Phase
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_EXTRA_ATTACK)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_IGNORE_IMMUNE)
	e1:SetValue(99)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	tc:RegisterEffect(e1,true)
	local g,direct=tc:GetAttackableTarget()
	if #g>0 and not (direct and Duel.SelectYesNo(tp,31)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACKTARGET)
		Duel.ForceAttack(tc,g:Select(tp,1,1,nil):GetFirst())
	elseif direct then
		--direct attack (the game can only force an attack on a monster): its Damage Step
		Duel.CalculateDamage(tc,nil,true)
	end
end
