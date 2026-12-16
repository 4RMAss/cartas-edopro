--Vision HERO Adoration (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	Fusion.AddProcMixN(c,true,true,aux.FilterBoolFunctionEx(Card.IsSetCard,SET_VISION_HERO),2)
	--Una vez por turno: 1 monstruo del rival pierde ATK y DEF igual al ATK de otro "Vision HERO" que controles
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_ATKCHANGE+CATEGORY_DEFCHANGE)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCountLimit(1)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
s.listed_series={SET_VISION_HERO}
function s.hfilter(c,ec)
	return c:IsFaceup() and c:IsSetCard(SET_VISION_HERO) and c~=ec
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local c=e:GetHandler()
	if chkc then return false end
	if chk==0 then return Duel.IsExistingTarget(Card.IsFaceup,tp,0,LOCATION_MZONE,1,nil)
		and Duel.IsExistingTarget(s.hfilter,tp,LOCATION_MZONE,0,1,nil,c) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local g1=Duel.SelectTarget(tp,Card.IsFaceup,tp,0,LOCATION_MZONE,1,1,nil)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local g2=Duel.SelectTarget(tp,s.hfilter,tp,LOCATION_MZONE,0,1,1,nil,c)
	e:SetLabelObject(g1:GetFirst())
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local oc=e:GetLabelObject()
	local g=Duel.GetTargetCards(e)
	local hc=g:Filter(function(tc) return tc~=oc end,nil):GetFirst()
	if not (oc and g:IsContains(oc) and oc:IsFaceup() and hc and hc:IsFaceup()) then return end
	local v=hc:GetAttack()
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(-v)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	oc:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_UPDATE_DEFENSE)
	oc:RegisterEffect(e2)
end
