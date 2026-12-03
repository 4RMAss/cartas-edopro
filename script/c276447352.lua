--Surprise Attack from Beyond (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--The second Battle Phase happens in this same turn (the turn does not advance): you choose 1 monster that was
--Normal or Special Summoned this turn and it declares an attack (a real battle: Damage Step and destruction by battle).
--At the end of each battle you can attack with another of those monsters. Each one can attack once.
--It also works with a revived "The Winged Dragon of Ra" or any Divine-Beast (they attack before the End Phase).
function s.initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsTurnPlayer(tp) and Duel.IsPhase(PHASE_MAIN2)
end
--monsters Normal or Special Summoned this turn that have not attacked yet in this Battle Phase
function s.atkfilter(c)
	return c:IsFaceup() and (c:IsStatus(STATUS_SUMMON_TURN) or c:IsStatus(STATUS_SPSUMMON_TURN))
		and c:CanAttack() and c:GetFlagEffect(id)==0
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	--after each battle of this Battle Phase: attack with another monster?
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_PHASE+PHASE_BATTLE)
	e1:SetOperation(s.nextop)
	e1:SetReset(RESET_PHASE|PHASE_END)
	Duel.RegisterEffect(e1,tp)
	if not s.attack(c,tp) then e1:Reset() end
end
function s.nextop(e,tp,eg,ep,ev,re,r,rp)
	if not Duel.IsExistingMatchingCard(s.atkfilter,tp,LOCATION_MZONE,0,1,nil)
		or not Duel.SelectYesNo(tp,aux.Stringid(id,0)) or not s.attack(e:GetHandler(),tp) then
		e:Reset()
	end
end
function s.attack(c,tp)
	if not Duel.IsExistingMatchingCard(s.atkfilter,tp,LOCATION_MZONE,0,1,nil) then return false end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACK)
	local tc=Duel.SelectMatchingCard(tp,s.atkfilter,tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
	if not tc then return false end
	tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
	--it may have attacked already in the first Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_EXTRA_ATTACK)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_IGNORE_IMMUNE)
	e1:SetValue(99)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	tc:RegisterEffect(e1,true)
	local g,direct=tc:GetAttackableTarget()
	local bc=nil
	if #g>0 and not (direct and Duel.SelectYesNo(tp,31)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACKTARGET)
		bc=g:Select(tp,1,1,nil):GetFirst()
	elseif #g==0 and not direct then
		return false
	end
	Duel.ForceAttack(tc,bc)
	return true
end
