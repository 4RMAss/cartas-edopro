--Graceful Revival (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Se activa eligiendo 1 monstruo de Nivel 2 o menor de tu Cementerio: invócalo en Ataque y equípale esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_GRAVE) and chkc:IsControler(tp) and s.filter(chkc,e,tp) end
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.IsExistingTarget(s.filter,tp,LOCATION_GRAVE,0,1,nil,e,tp) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local g=Duel.SelectTarget(tp,s.filter,tp,LOCATION_GRAVE,0,1,1,nil,e,tp)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,g,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (c:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e)) then return end
		if Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP_ATTACK)==0 then return end
		if not Duel.Equip(tp,c,tc) then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_EQUIP_LIMIT)
		e1:SetValue(function(e,ec) return ec==e:GetLabelObject() end)
		e1:SetLabelObject(tc)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		c:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
	--En tu Main Phase: manda el monstruo equipado al Cementerio para devolver esta carta a tu mano
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_TOHAND)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e) return e:GetHandler():GetEquipTarget()~=nil end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return c:IsAbleToHand() and c:GetEquipTarget():IsAbleToGrave() end
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,c,1,0,0)
	end)
	e2:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local ec=c:GetEquipTarget()
		if not c:IsRelateToEffect(e) or not ec then return end
		c:RegisterFlagEffect(id,RESET_CHAIN,0,1)
		if Duel.SendtoGrave(ec,REASON_EFFECT)>0 then Duel.SendtoHand(c,nil,REASON_EFFECT) end
	end)
	c:RegisterEffect(e2)
	--Si esta carta deja el campo, destruye ese monstruo
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_LEAVE_FIELD_P)
	e3:SetOperation(function(e)
		local c=e:GetHandler()
		local ec=c:GetEquipTarget()
		if ec and not c:HasFlagEffect(id) and ec:IsLocation(LOCATION_MZONE) then
			Duel.Destroy(ec,REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e3)
end
function s.filter(c,e,tp)
	return c:IsLevelBelow(2) and c:IsCanBeSpecialSummoned(e,0,tp,false,false,POS_FACEUP_ATTACK)
end
