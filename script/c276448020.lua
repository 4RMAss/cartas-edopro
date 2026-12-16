--Battleguard Howling (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un "Battleguard" que controlas es elegido como objetivo de un ataque: devuelve el atacante a la mano y
	--inflige al rival daño igual a su ATK
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TOHAND+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker():IsControler(1-tp) and d and d:IsControler(tp) and d:IsFaceup() and d:IsSetCard(SET_BATTLEGUARD)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local a=Duel.GetAttacker()
		if chkc then return chkc==a end
		if chk==0 then return a:IsCanBeEffectTarget(e) and a:IsAbleToHand() end
		Duel.SetTargetCard(a)
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,a,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,a:GetAttack())
	end)
	e1:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e)) then return end
		local atk=tc:IsFaceup() and tc:GetAttack() or 0
		if Duel.SendtoHand(tc,nil,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_HAND|LOCATION_EXTRA) and atk>0 then
			Duel.Damage(1-tp,atk,REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_BATTLEGUARD}
