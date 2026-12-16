--Double Up Chance (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando el ataque de un monstruo es negado: su ATK se duplica y ataca otra vez
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_DISABLED)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local a=Duel.GetAttacker()
		if chkc then return chkc==a end
		if chk==0 then return a and a:IsOnField() and a:IsCanBeEffectTarget(e) end
		Duel.SetTargetCard(a)
	end)
	e1:SetOperation(function(e)
		local a=Duel.GetFirstTarget()
		if not (a and a:IsRelateToEffect(e) and a:IsFaceup()) then return end
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(a:GetAttack()*2)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		a:RegisterEffect(e1)
		if a:CanChainAttack(0) then Duel.ChainAttack() end
	end)
	c:RegisterEffect(e1)
end
