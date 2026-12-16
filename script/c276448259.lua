--TA.I. Strike (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--En el cálculo de daño, si tu "@Ignister" batalla contra un monstruo del rival: su ATK pasa a ser el de ese monstruo solo
	--en ese cálculo; al final del Damage Step, el controlador de un monstruo destruido en esa batalla recibe daño igual a
	--su ATK original. Solo puedes activar 1 "TA.I. Strike" por turno
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetCondition(function(e,tp)
		local mc,bc=s.pair(tp)
		return mc~=nil
	end)
	e1:SetOperation(function(e,tp)
		local mc,bc=s.pair(tp)
		if not (mc and bc and mc:IsRelateToBattle() and bc:IsRelateToBattle() and mc:IsFaceup() and bc:IsFaceup()) then return end
		local c=e:GetHandler()
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(bc:GetAttack())
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE_CAL)
		mc:RegisterEffect(e1)
		local g=Group.FromCards(mc,bc)
		g:KeepAlive()
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e2:SetCode(EVENT_DAMAGE_STEP_END)
		e2:SetLabelObject(g)
		e2:SetOperation(function(e)
			local dg=e:GetLabelObject():Filter(function(tc) return tc:IsReason(REASON_BATTLE) and tc:IsReason(REASON_DESTROY) and not tc:IsLocation(LOCATION_MZONE) end,nil)
			for tc in dg:Iter() do
				Duel.Damage(tc:GetPreviousControler(),math.max(tc:GetBaseAttack(),0),REASON_EFFECT,true)
			end
			Duel.RDComplete()
			e:GetLabelObject():DeleteGroup()
		end)
		e2:SetReset(RESET_PHASE|PHASE_DAMAGE)
		Duel.RegisterEffect(e2,tp)
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_IGNISTER}
function s.pair(tp)
	local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
	if not (a and d) then return nil end
	if a:IsControler(1-tp) then a,d=d,a end
	if a:IsControler(tp) and a:IsFaceup() and a:IsSetCard(SET_IGNISTER) and d:IsControler(1-tp) then return a,d end
	return nil
end
