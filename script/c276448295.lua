--Granel Carrier (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si no controlas un monstruo "∞" boca arriba, se destruye
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e0:SetRange(LOCATION_MZONE)
	e0:SetCode(EFFECT_SELF_DESTROY)
	e0:SetCondition(function(e) return not Duel.IsExistingMatchingCard(s.inf,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil) end)
	c:RegisterEffect(e0)
	--Una vez por turno, en el turno de cualquiera: si un monstruo que controlas fuera a ser destruido, puedes hacer que no se destruya
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EFFECT_DESTROY_REPLACE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		local g=eg:Filter(s.repfilter,nil,tp)
		if chk==0 then return #g>0 and not c:HasFlagEffect(id) end
		if not Duel.SelectEffectYesNo(tp,c,aux.Stringid(id,0)) then return false end
		c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
		local tc=g:GetFirst()
		if #g>1 then Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SELECT) tc=g:Select(tp,1,1,nil):GetFirst() end
		e:SetLabelObject(tc)
		return true
	end)
	e1:SetValue(function(e,tc) return tc==e:GetLabelObject() end)
	c:RegisterEffect(e1)
end

s.listed_series={SET_MEKLORD_EMPEROR}
function s.inf(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
function s.repfilter(c,tp)
	return c:IsControler(tp) and c:IsLocation(LOCATION_MZONE) and not c:IsReason(REASON_REPLACE)
end
