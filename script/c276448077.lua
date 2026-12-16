--ZW - Unicorn Spear (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Equípala desde tu mano a 1 "Number C39: Utopia Ray" que controles: gana 1900 ATK y el siguiente efecto
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_HAND)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.eqfilter(chkc) end
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_SZONE)>0 and Duel.IsExistingTarget(s.eqfilter,tp,LOCATION_MZONE,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
		Duel.SelectTarget(tp,s.eqfilter,tp,LOCATION_MZONE,0,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_EQUIP,e:GetHandler(),1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (c:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e) and tc:IsFaceup() and tc:IsControler(tp)) then return end
		if Duel.GetLocationCount(tp,LOCATION_SZONE)<=0 or not Duel.Equip(tp,c,tc) then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_EQUIP_LIMIT)
		e1:SetValue(function(e,ec) return ec==e:GetLabelObject() end)
		e1:SetLabelObject(tc)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		c:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_EQUIP)
	e2:SetCode(EFFECT_UPDATE_ATTACK)
	e2:SetValue(1900)
	c:RegisterEffect(e2)
	--● Si un monstruo que controla el rival fuera a dejar el campo por el efecto de una carta: puedes negar ese efecto
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,1))
	e3:SetCategory(CATEGORY_DISABLE)
	e3:SetType(EFFECT_TYPE_QUICK_O)
	e3:SetCode(EVENT_CHAINING)
	e3:SetRange(LOCATION_SZONE)
	e3:SetCondition(s.negcon)
	e3:SetOperation(function(e,tp,eg,ep,ev) Duel.NegateEffect(ev) end)
	c:RegisterEffect(e3)
end
s.listed_names={56840427}
function s.eqfilter(c)
	return c:IsFaceup() and c:IsCode(56840427)
end
local CATS={CATEGORY_DESTROY,CATEGORY_REMOVE,CATEGORY_TOHAND,CATEGORY_TODECK,CATEGORY_TOGRAVE,CATEGORY_RELEASE,CATEGORY_TOEXTRA}
function s.negcon(e,tp,eg,ep,ev,re,r,rp)
	if not e:GetHandler():GetEquipTarget() or not Duel.IsChainDisablable(ev) then return false end
	for _,cat in ipairs(CATS) do
		local ex,tg,ct,p,loc=Duel.GetOperationInfo(ev,cat)
		if ex then
			if tg and tg:IsExists(function(tc) return tc:IsLocation(LOCATION_MZONE) and tc:IsControler(1-tp) end,1,nil) then return true end
			if not tg and loc and (loc&LOCATION_MZONE)~=0 and (p==1-tp or p==PLAYER_ALL) then return true end
		end
	end
	return false
end
