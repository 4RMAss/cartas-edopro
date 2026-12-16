--Dark-Eyes Illusionist (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si es elegido como objetivo de un ataque: niega el ataque y, si lo haces, ese monstruo no puede atacar mientras esté boca arriba
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetOperation(function(e)
		local a=Duel.GetAttacker()
		if Duel.NegateAttack() and a and a:IsFaceup() and a:IsRelateToBattle() then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_CANNOT_ATTACK)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			a:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
end
