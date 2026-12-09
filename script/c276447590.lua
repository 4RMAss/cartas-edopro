--Blue on Blue (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--One of the 2 selected monsters attacks the other one
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetHintTiming(0,TIMING_BATTLE_START|TIMING_ATTACK|TIMING_BATTLE_STEP_END)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsBattlePhase(1-tp) and not Duel.IsDamageStep()
end
function s.filter(c)
	return c:IsPosition(POS_FACEUP_ATTACK)
end
--el monstruo del rival que está atacando ahora (si hay un ataque en curso)
function s.attacker(tp)
	local a=Duel.GetAttacker()
	if a and a:IsControler(1-tp) and a:IsRelateToBattle() then return a end
	return nil
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local a=s.attacker(tp)
	if chkc then return false end
	if chk==0 then
		if a then return s.filter(a) and Duel.IsExistingTarget(s.filter,tp,0,LOCATION_MZONE,1,a) end
		return Duel.IsExistingTarget(s.filter,tp,0,LOCATION_MZONE,2,nil)
	end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
	if a then
		--el ataque que declaró es el que va contra el otro monstruo
		Duel.SetTargetCard(a)
		Duel.SelectTarget(tp,s.filter,tp,0,LOCATION_MZONE,1,1,a)
	else
		Duel.SelectTarget(tp,s.filter,tp,0,LOCATION_MZONE,2,2,nil)
	end
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetTargetCards(e):Filter(function(tc) return tc:IsControler(1-tp) and s.filter(tc) end,nil)
	if #g<2 then return end
	local a=s.attacker(tp)
	local atk
	if a and g:IsContains(a) then
		atk=a
	else
		local cg=g:Filter(Card.CanAttack,nil)
		if #cg==0 then return end
		Duel.Hint(HINT_SELECTMSG,1-tp,aux.Stringid(id,0))
		atk=cg:Select(1-tp,1,1,nil):GetFirst()
	end
	local def=(g-atk):GetFirst()
	if atk:IsImmuneToEffect(e) then return end
	Duel.CalculateDamage(atk,def)
	if atk~=a and atk:IsOnField() then
		--ya declaró su ataque de este turno
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_CANNOT_ATTACK)
		e1:SetReset(RESETS_STANDARD_PHASE_END)
		atk:RegisterEffect(e1)
	end
end
