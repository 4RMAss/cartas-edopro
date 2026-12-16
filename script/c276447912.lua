--Mini-Guts (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Ofrece 2 monstruos de Nivel 1 que controles: 1 monstruo boca arriba del rival; su ATK pasa a ser 0. Si ese monstruo
	--es destruido, el rival recibe daño igual a su ATK original
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.CheckReleaseGroupCost(tp,Card.IsLevel,2,false,nil,nil,1) end
		local g=Duel.SelectReleaseGroupCost(tp,Card.IsLevel,2,2,false,nil,nil,1)
		Duel.Release(g,REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and chkc:IsFaceup() end
		if chk==0 then return Duel.IsExistingTarget(Card.IsFaceup,tp,0,LOCATION_MZONE,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		Duel.SelectTarget(tp,Card.IsFaceup,tp,0,LOCATION_MZONE,1,1,nil)
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SET_ATTACK_FINAL)
	e1:SetValue(0)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,EFFECT_FLAG_CLIENT_HINT,1,0,aux.Stringid(id,1))
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_LEAVE_FIELD_P)
	e2:SetLabelObject(tc)
	e2:SetOperation(function(e,tp,eg)
		local tc=e:GetLabelObject()
		if not eg:IsContains(tc) then return end
		if tc:HasFlagEffect(id) and tc:IsReason(REASON_DESTROY) then
			local atk=math.max(tc:GetBaseAttack(),0)
			e:Reset()
			if atk>0 then Duel.Hint(HINT_CARD,0,id) Duel.Damage(1-tp,atk,REASON_EFFECT) end
		else
			e:Reset()
		end
	end)
	Duel.RegisterEffect(e2,tp)
end
