--Mirror Mail (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo boca arriba que controlas es elegido como objetivo de un ataque: su ATK pasa a ser igual al del
	--atacante hasta el final de la Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetCondition(function(e,tp)
		local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
		return a:IsControler(1-tp) and d and d:IsControler(tp) and d:IsFaceup()
	end)
	e1:SetOperation(function(e,tp)
		local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
		if a and a:IsRelateToBattle() and a:IsFaceup() and d and d:IsRelateToBattle() and d:IsFaceup() then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_SET_ATTACK_FINAL)
			e1:SetValue(a:GetAttack())
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE)
			d:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
end
