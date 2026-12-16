--Monster Tamer (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--1 otro monstruo boca arriba que controles cuyo dueño original no sea el de esta carta: gana 600 ATK mientras lo
	--controles. Solo puedes controlar 1 monstruo a la vez con este efecto
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp)
		local tc=e:GetHandler():GetFirstCardTarget()
		return not (tc and tc:IsControler(tp))
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local c=e:GetHandler()
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.filter(chkc,c) end
		if chk==0 then return Duel.IsExistingTarget(s.filter,tp,LOCATION_MZONE,0,1,c,c) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		Duel.SelectTarget(tp,s.filter,tp,LOCATION_MZONE,0,1,1,c,c)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (c:IsRelateToEffect(e) and c:IsFaceup() and tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
		local old=c:GetFirstCardTarget()
		if old then c:CancelCardTarget(old) end
		c:SetCardTarget(tc)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_UPDATE_ATTACK)
		e1:SetCondition(function(e)
			local h=e:GetHandler()
			return e:GetOwner():IsHasCardTarget(h) and h:IsControler(e:GetOwnerPlayer())
		end)
		e1:SetValue(600)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		tc:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
end
function s.filter(c,mc)
	return c:IsFaceup() and c:GetOwner()~=mc:GetOwner()
end
