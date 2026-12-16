--Dimension Sphinx (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Elige 1 monstruo en Ataque que controles
	aux.AddPersistentProcedure(c,0,aux.FilterBoolFunction(Card.IsPosition,POS_FACEUP_ATTACK))
	--Cuando es atacado por un monstruo del rival con el doble o más de su ATK: daño al rival igual a la diferencia
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCondition(function(e,tp)
		local tc=e:GetHandler():GetFirstCardTarget()
		local a=Duel.GetAttacker()
		return tc and Duel.GetAttackTarget()==tc and a:IsControler(1-tp) and a:IsFaceup() and tc:IsFaceup()
			and a:GetAttack()>=tc:GetAttack()*2 and a:GetAttack()>tc:GetAttack()
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,0) end)
	e1:SetOperation(function(e,tp)
		local tc=e:GetHandler():GetFirstCardTarget()
		local a=Duel.GetAttacker()
		if tc and a and a:IsFaceup() and tc:IsFaceup() and a:GetAttack()>tc:GetAttack() then
			Duel.Damage(1-tp,a:GetAttack()-tc:GetAttack(),REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_LEAVE_FIELD)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e,tp,eg) local tc=e:GetHandler():GetFirstCardTarget() return tc and eg:IsContains(tc) end)
	e2:SetOperation(function(e) Duel.Destroy(e:GetHandler(),REASON_EFFECT) end)
	c:RegisterEffect(e2)
end
