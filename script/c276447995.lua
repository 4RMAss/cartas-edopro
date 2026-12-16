--Armor Ninjitsu Art of Freezing (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo del rival declara un ataque, si controlas un "Ninja" boca arriba: termina la Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp)
		return Duel.GetAttacker():IsControler(1-tp)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_NINJA) end,tp,LOCATION_MZONE,0,1,nil)
	end)
	e1:SetOperation(function(e,tp)
		Duel.NegateAttack()
		Duel.SkipPhase(1-tp,PHASE_BATTLE,RESET_PHASE|PHASE_BATTLE_STEP,1)
	end)
	c:RegisterEffect(e1)
	--Mientras esté boca arriba: los monstruos del rival no pueden cambiar su posición de batalla
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_CANNOT_CHANGE_POSITION)
	e2:SetRange(LOCATION_SZONE)
	e2:SetTargetRange(0,LOCATION_MZONE)
	c:RegisterEffect(e2)
end
s.listed_series={SET_NINJA}
