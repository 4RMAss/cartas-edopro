--Gamushara (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo boca arriba en Defensa que controlas es elegido como objetivo de un ataque: ponlo en Ataque; si el
	--atacante es destruido en batalla con él, daño al rival igual al ATK del monstruo destruido
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_POSITION+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker():IsControler(1-tp) and d and d:IsControler(tp) and d:IsFaceup() and d:IsDefensePos()
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local d=Duel.GetAttackTarget()
		if chkc then return chkc==d end
		if chk==0 then return d:IsCanBeEffectTarget(e) end
		Duel.SetTargetCard(d)
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
	Duel.ChangePosition(tc,POS_FACEUP_ATTACK)
	local a=Duel.GetAttacker()
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_BATTLE_DESTROYED)
	e1:SetOperation(function(e,tp,eg)
		if a and eg:IsContains(a) and a:GetReasonCard()==tc then
			Duel.Hint(HINT_CARD,0,id)
			Duel.Damage(1-tp,math.max(a:GetPreviousAttackOnField(),0),REASON_EFFECT)
		end
	end)
	e1:SetReset(RESET_PHASE|PHASE_DAMAGE)
	Duel.RegisterEffect(e1,tp)
end
