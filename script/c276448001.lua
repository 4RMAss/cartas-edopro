--Doble Passe (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando el rival ataca a un monstruo boca arriba en Ataque que controlas: el ataque pasa a ser directo; luego ese
	--monstruo tuyo ataca directamente al rival (daño igual a su ATK)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker():IsControler(1-tp) and d and d:IsControler(tp) and d:IsFaceup() and d:IsAttackPos()
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local d=Duel.GetAttackTarget()
		e:SetLabelObject(d)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,d:GetAttack())
	end)
	e1:SetOperation(function(e,tp)
		local d=e:GetLabelObject()
		local a=Duel.GetAttacker()
		if a and a:IsRelateToBattle() and not a:IsImmuneToEffect(e) then Duel.ChangeAttackTarget(nil) end
		if d and d:IsFaceup() and d:IsControler(tp) and d:IsLocation(LOCATION_MZONE) and d:GetAttack()>0 then
			Duel.BreakEffect()
			Duel.Damage(1-tp,d:GetAttack(),REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
end
