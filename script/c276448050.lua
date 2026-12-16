--Blade Armor Ninja (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Xyz.AddProcedure(c,nil,4,2)
	c:EnableReviveLimit()
	--Una vez por turno, al final del Damage Step, si atacó a un monstruo del rival: desacopla 1 material; puede atacar otra vez
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_DAMAGE_STEP_END)
	e1:SetCountLimit(1)
	e1:SetCondition(function(e,tp)
		local c=e:GetHandler()
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker()==c and d and d:IsControler(1-tp) and c:IsRelateToBattle() and c:CanChainAttack()
	end)
	e1:SetCost(Cost.DetachFromSelf(1))
	e1:SetOperation(function(e)
		if e:GetHandler():IsRelateToEffect(e) then Duel.ChainAttack() end
	end)
	c:RegisterEffect(e1)
end
