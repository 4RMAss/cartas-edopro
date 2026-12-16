--Jam Defender (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Cuando un monstruo que controlas es elegido como objetivo de un ataque, si controlas un "Revival Jam": el ataque pasa a él
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return d and d:IsControler(tp) and not d:IsCode(31709826) and Duel.IsExistingMatchingCard(s.jfilter,tp,LOCATION_MZONE,0,1,d)
	end)
	e1:SetOperation(function(e,tp)
		local a=Duel.GetAttacker()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		local jc=Duel.SelectMatchingCard(tp,s.jfilter,tp,LOCATION_MZONE,0,1,1,Duel.GetAttackTarget()):GetFirst()
		if jc and a and a:IsRelateToBattle() then Duel.ChangeAttackTarget(jc) end
	end)
	c:RegisterEffect(e1)
	--Cuando un monstruo tuyo ataca a uno del rival con ATK igual o mayor, si controlas un "Revival Jam": puedes hacer que
	--primero batalle con "Revival Jam" y luego siga la batalla con su objetivo original
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_ATTACK_ANNOUNCE)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e,tp)
		local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
		return a:IsControler(tp) and d and d:IsFaceup() and d:GetAttack()>=a:GetAttack()
			and Duel.IsExistingMatchingCard(s.jfilter,tp,LOCATION_MZONE,0,1,a)
	end)
	e2:SetOperation(function(e,tp)
		local a=Duel.GetAttacker()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		local jc=Duel.SelectMatchingCard(tp,s.jfilter,tp,LOCATION_MZONE,0,1,1,a):GetFirst()
		if jc and a:IsRelateToBattle() then Duel.CalculateDamage(a,jc) end
	end)
	c:RegisterEffect(e2)
end
s.listed_names={31709826}
function s.jfilter(c)
	return c:IsFaceup() and c:IsCode(31709826)
end
