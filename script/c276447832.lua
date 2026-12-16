--Mirror Wall (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Cuando el rival declara un ataque: el ATK del atacante se reduce a la mitad y se niega su ataque
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetOperation(function(e)
		local a=Duel.GetAttacker()
		Duel.Hint(HINT_CARD,0,id)
		if a:IsFaceup() and a:IsRelateToBattle() then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_SET_ATTACK_FINAL)
			e1:SetValue(a:GetAttack()//2)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			a:RegisterEffect(e1)
		end
		Duel.NegateAttack()
	end)
	c:RegisterEffect(e1)
end
