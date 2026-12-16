--D.D. Esper Star Sparrow (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo tuyo es elegido como objetivo de un ataque: destierra esta carta de tu Cementerio; el ataque pasa a ser directo
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_GRAVE)
	e1:SetCondition(function(e,tp) local d=Duel.GetAttackTarget() return d and d:IsControler(tp) end)
	e1:SetCost(Cost.SelfBanish)
	e1:SetOperation(function() if Duel.GetAttacker() then Duel.ChangeAttackTarget(nil) end end)
	c:RegisterEffect(e1)
end
