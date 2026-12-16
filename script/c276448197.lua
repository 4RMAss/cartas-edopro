--Magic Cylinder (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo cuando un monstruo del rival declara un ataque mientras controlas un Lanzador de Conjuros: el ataque pasa a 1
	--monstruo boca arriba del campo del rival con ATK igual o menor que el ATK actual del atacante
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp)
		local a=Duel.GetAttacker()
		return a:IsControler(1-tp)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_SPELLCASTER) end,tp,LOCATION_MZONE,0,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.filter,tp,0,LOCATION_MZONE,1,Duel.GetAttacker(),Duel.GetAttacker()) end
	end)
	e1:SetOperation(function(e,tp)
		local a=Duel.GetAttacker()
		if not (a and a:IsRelateToBattle() and a:IsFaceup()) then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		local tc=Duel.SelectMatchingCard(tp,s.filter,tp,0,LOCATION_MZONE,1,1,a,a):GetFirst()
		if not tc then return end
		Duel.HintSelection(tc)
		Duel.NegateAttack()
		Duel.CalculateDamage(a,tc)
	end)
	c:RegisterEffect(e1)
	--Se usa como una Trampa: colocada, se activa en el turno del rival
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_BECOME_QUICK)
	c:RegisterEffect(e2)
end
function s.filter(c,a)
	return c:IsFaceup() and c:IsAttackBelow(a:GetAttack())
end
