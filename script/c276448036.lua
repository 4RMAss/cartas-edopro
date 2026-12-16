--Dimension Mirage (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Elige 1 monstruo en Ataque que controle el rival
	aux.AddPersistentProcedure(c,1,aux.FilterBoolFunction(Card.IsPosition,POS_FACEUP_ATTACK))
	--Si un monstruo tuyo en Ataque no es destruido en batalla con él: destierra 1 monstruo de tu Cementerio; ese monstruo
	--debe atacar otra vez seguida
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_DAMAGE_STEP_END)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCondition(function(e,tp)
		local tc=e:GetHandler():GetFirstCardTarget()
		local d=Duel.GetAttackTarget()
		return tc and Duel.GetAttacker()==tc and tc:IsRelateToBattle() and tc:CanChainAttack()
			and d and d:IsControler(tp) and d:IsRelateToBattle() and d:IsAttackPos()
	end)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.cfilter,tp,LOCATION_GRAVE,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
		Duel.Remove(Duel.SelectMatchingCard(tp,s.cfilter,tp,LOCATION_GRAVE,0,1,1,nil),POS_FACEUP,REASON_COST)
	end)
	e1:SetOperation(function(e)
		local tc=e:GetHandler():GetFirstCardTarget()
		if tc and tc:IsRelateToBattle() then
			Duel.ChainAttack()
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_MUST_ATTACK)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE)
			tc:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
	--Cuando ese monstruo deja el campo: destruye esta carta
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_LEAVE_FIELD)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e,tp,eg) local tc=e:GetHandler():GetFirstCardTarget() return tc and eg:IsContains(tc) end)
	e2:SetOperation(function(e) Duel.Destroy(e:GetHandler(),REASON_EFFECT) end)
	c:RegisterEffect(e2)
end
function s.cfilter(c)
	return c:IsMonster() and c:IsAbleToRemoveAsCost()
end
