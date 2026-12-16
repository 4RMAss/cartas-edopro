--Strike Back (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo en la Battle Phase del rival; al final de esa Battle Phase puedes hacer una Battle Phase propia
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetHintTiming(0,TIMING_BATTLE_START|TIMING_BATTLE_END|TIMING_ATTACK)
	e1:SetCondition(function(e,tp) return Duel.IsBattlePhase() and Duel.IsTurnPlayer(1-tp) end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
	--Se puede usar como una Trampa: colocada, se activa en el turno del rival
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_BECOME_QUICK)
	c:RegisterEffect(e2)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_PHASE+PHASE_BATTLE)
	e1:SetCountLimit(1)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.atkfilter,tp,LOCATION_MZONE,0,1,nil) end
	end)
	e1:SetOperation(s.bpop)
	e1:SetReset(RESET_PHASE|PHASE_BATTLE)
	Duel.RegisterEffect(e1,tp)
end
function s.atkfilter(c)
	return c:IsFaceup() and c:IsAttackPos() and not c:IsHasEffect(EFFECT_CANNOT_ATTACK)
end
--Battle Phase propia: cada uno de tus monstruos en Posición de Ataque puede atacar una vez
function s.bpop(e,tp,eg,ep,ev,re,r,rp)
	local done=Group.CreateGroup()
	while true do
		local g=Duel.GetMatchingGroup(s.atkfilter,tp,LOCATION_MZONE,0,done)
		if #g==0 or not Duel.SelectYesNo(tp,aux.Stringid(id,1)) then break end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACK)
		local a=g:Select(tp,1,1,nil):GetFirst()
		done:AddCard(a)
		local tg=Duel.GetFieldGroup(tp,0,LOCATION_MZONE)
		if #tg==0 then
			Duel.Damage(1-tp,a:GetAttack(),REASON_BATTLE)
		else
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACKTARGET)
			local d=tg:Select(tp,1,1,nil):GetFirst()
			Duel.CalculateDamage(a,d)
		end
		if Duel.GetLP(1-tp)<=0 then break end
	end
end
