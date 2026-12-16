--Amazoness Spellcaster (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--1 monstruo "Amazoness" que controles y 1 monstruo boca arriba del rival: intercambia sus ATK
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return false end
		if chk==0 then return Duel.IsExistingTarget(s.filter,tp,LOCATION_MZONE,0,1,nil) and Duel.IsExistingTarget(Card.IsFaceup,tp,0,LOCATION_MZONE,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		local g1=Duel.SelectTarget(tp,s.filter,tp,LOCATION_MZONE,0,1,1,nil)
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		Duel.SelectTarget(tp,Card.IsFaceup,tp,0,LOCATION_MZONE,1,1,nil)
		e:SetLabelObject(g1:GetFirst())
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetTargetCards(e):Filter(Card.IsFaceup,nil)
		if #g~=2 then return end
		local a=e:GetLabelObject()
		local b=(g:GetFirst()==a) and g:GetNext() or g:GetFirst()
		local atka,atkb=a:GetAttack(),b:GetAttack()
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(atkb)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		a:RegisterEffect(e1)
		local e2=e1:Clone()
		e2:SetValue(atka)
		b:RegisterEffect(e2)
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_AMAZONESS}
function s.filter(c)
	return c:IsFaceup() and c:IsSetCard(SET_AMAZONESS)
end
