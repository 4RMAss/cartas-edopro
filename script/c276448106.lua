--Heroic Challenger - Night Watchman (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si ataca a un monstruo en Defensa del rival, sin cálculo de daño: puedes destruir ese monstruo
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BATTLE_START)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker()==e:GetHandler() and d and d:IsControler(1-tp) and d:IsDefensePos()
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,Duel.GetAttackTarget(),1,0,0) end)
	e1:SetOperation(function(e)
		local d=Duel.GetAttackTarget()
		if d and d:IsRelateToBattle() then Duel.Destroy(d,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
