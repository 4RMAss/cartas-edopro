--Dark Spirit of the Silent (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo en el Battle Step del rival: niega el ataque de 1 monstruo y haz que ataque otro monstruo boca arriba del rival (si
	--está en Defensa, pasa a Ataque)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local a=Duel.GetAttacker()
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and chkc:IsFaceup() and chkc~=a end
		if chk==0 then return Duel.IsExistingTarget(Card.IsFaceup,tp,0,LOCATION_MZONE,1,a) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		Duel.SelectTarget(tp,Card.IsFaceup,tp,0,LOCATION_MZONE,1,1,a)
	end)
	e1:SetOperation(function(e)
		local tc=Duel.GetFirstTarget()
		local d=Duel.GetAttackTarget()
		if not Duel.NegateAttack() or not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
		if tc:IsDefensePos() then Duel.ChangePosition(tc,POS_FACEUP_ATTACK) end
		if tc:CanAttack() and not tc:IsImmuneToEffect(e) then
			Duel.BreakEffect()
			Duel.CalculateDamage(tc,d)
		end
	end)
	c:RegisterEffect(e1)
end
