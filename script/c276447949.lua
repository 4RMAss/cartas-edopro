--Gagagashield (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Tras activarse se equipa a 1 Lanzador de Conjuros boca arriba que controles; no puede ser destruido en batalla. Tras
	--usar este efecto 2 veces, se destruye esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local f=function(tc) return tc:IsFaceup() and tc:IsRace(RACE_SPELLCASTER) end
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and f(chkc) end
		if chk==0 then return Duel.IsExistingTarget(f,tp,LOCATION_MZONE,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
		Duel.SelectTarget(tp,f,tp,LOCATION_MZONE,0,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_EQUIP,e:GetHandler(),1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (c:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
		if not Duel.Equip(tp,c,tc) then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_EQUIP_LIMIT)
		e1:SetValue(function(e,ec) return ec==e:GetLabelObject() end)
		e1:SetLabelObject(tc)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		c:RegisterEffect(e1)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
		e2:SetCode(EFFECT_DESTROY_REPLACE)
		e2:SetLabelObject(c)
		e2:SetTarget(s.reptg)
		e2:SetReset(RESET_EVENT|RESETS_STANDARD)
		tc:RegisterEffect(e2)
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_GAGAGA}
function s.reptg(e,tp,eg,ep,ev,re,r,rp,chk)
	local tc=e:GetHandler()
	local sc=e:GetLabelObject()
	if chk==0 then return tc:IsReason(REASON_BATTLE) and not tc:IsReason(REASON_REPLACE) and sc:GetEquipTarget()==tc and sc:GetFlagEffect(id)<2 end
	sc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
	if sc:GetFlagEffect(id)>=2 then
		local e1=Effect.CreateEffect(sc)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetCode(EVENT_DAMAGE_STEP_END)
		e1:SetOperation(function(e) if sc:IsLocation(LOCATION_SZONE) then Duel.Destroy(sc,REASON_EFFECT) end e:Reset() end)
		e1:SetReset(RESET_PHASE|PHASE_DAMAGE)
		Duel.RegisterEffect(e1,tp)
	end
	return true
end
