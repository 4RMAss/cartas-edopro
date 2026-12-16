--Mind Control (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Toma el control de 1 monstruo del rival; dos turnos después, ese monstruo se destruye
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_CONTROL)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and chkc:IsControlerCanBeChanged() end
		if chk==0 then return Duel.IsExistingTarget(Card.IsControlerCanBeChanged,tp,0,LOCATION_MZONE,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_CONTROL)
		local g=Duel.SelectTarget(tp,Card.IsControlerCanBeChanged,tp,0,LOCATION_MZONE,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_CONTROL,g,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e)) or not Duel.GetControl(tc,tp) then return end
		local turn=Duel.GetTurnCount()+2
		tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetCode(EVENT_PHASE+PHASE_STANDBY)
		e1:SetCountLimit(1)
		e1:SetLabel(turn)
		e1:SetLabelObject(tc)
		e1:SetCondition(function(e) return Duel.GetTurnCount()>=e:GetLabel() end)
		e1:SetOperation(function(e)
			local tc=e:GetLabelObject()
			e:Reset()
			if tc:HasFlagEffect(id) and tc:IsLocation(LOCATION_MZONE) then
				Duel.Hint(HINT_CARD,0,id)
				Duel.Destroy(tc,REASON_EFFECT)
			end
		end)
		Duel.RegisterEffect(e1,tp)
	end)
	c:RegisterEffect(e1)
end
