--Polarizing Prism (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando el rival declara un ataque: el ataque se refleja contra el propio monstruo atacante
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,Duel.GetAttacker(),1,0,0) end)
	e1:SetOperation(function(e)
		local a=Duel.GetAttacker()
		if Duel.NegateAttack() and a and a:IsRelateToBattle() then Duel.Destroy(a,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
