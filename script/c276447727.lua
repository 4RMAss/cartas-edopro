--Hedge Guard (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si un monstruo que controlas fuera a ser destruido en batalla: manda esta carta de tu mano al Cementerio; no es
	--destruido en esa batalla y después del cálculo de daño su ATK se reduce a la mitad este turno
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(s.condition)
	e1:SetCost(Cost.SelfToGrave)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
function s.mine(tp)
	local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
	if a and a:IsControler(tp) then return a end
	if d and d:IsControler(tp) then return d end
	return nil
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	local tc=s.mine(tp)
	return tc and tc:GetBattleTarget() and tc:IsRelateToBattle()
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local tc=s.mine(tp)
	if not (tc and tc:IsRelateToBattle()) then return end
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e1:SetValue(1)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
	tc:RegisterEffect(e1)
	local e2=Effect.CreateEffect(e:GetHandler())
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_BATTLED)
	e2:SetLabelObject(tc)
	e2:SetOperation(function(e)
		local mc=e:GetLabelObject()
		if mc:IsOnField() and mc:IsFaceup() then
			local e3=Effect.CreateEffect(e:GetOwner())
			e3:SetType(EFFECT_TYPE_SINGLE)
			e3:SetCode(EFFECT_SET_ATTACK_FINAL)
			e3:SetValue(mc:GetAttack()//2)
			e3:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			mc:RegisterEffect(e3)
		end
		e:Reset()
	end)
	e2:SetReset(RESET_PHASE|PHASE_DAMAGE)
	Duel.RegisterEffect(e2,tp)
end
