--Magical Arm Shield (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando el rival declara un ataque mientras controlas un monstruo: elige 1 monstruo boca arriba del rival, excepto el
	--atacante; es atacado en su lugar
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) and Duel.GetFieldGroupCount(tp,LOCATION_MZONE,0)>0 end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local a=Duel.GetAttacker()
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and chkc:IsFaceup() and chkc~=a end
		if chk==0 then return Duel.IsExistingTarget(Card.IsFaceup,tp,0,LOCATION_MZONE,1,a) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		Duel.SelectTarget(tp,Card.IsFaceup,tp,0,LOCATION_MZONE,1,1,a)
	end)
	e1:SetOperation(function(e)
		local a=Duel.GetAttacker()
		local tc=Duel.GetFirstTarget()
		if not (a and a:IsRelateToBattle() and tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
		Duel.NegateAttack()
		Duel.CalculateDamage(a,tc)
	end)
	c:RegisterEffect(e1)
end
