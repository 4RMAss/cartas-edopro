--Mystic Box (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Elige 1 "Dark Magician" boca arriba tuyo y 1 monstruo boca arriba del rival: destruye el del rival y el "Dark Magician"
	--pasa a tu campo en Posición de Ataque
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY+CATEGORY_CONTROL)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={CARD_DARK_MAGICIAN}
function s.dmfilter(c,tp)
	return c:IsFaceup() and c:IsCode(CARD_DARK_MAGICIAN) and c:IsOwner(tp)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return false end
	if chk==0 then return Duel.IsExistingTarget(s.dmfilter,tp,LOCATION_MZONE,LOCATION_MZONE,1,nil,tp)
		and Duel.IsExistingTarget(function(tc) return tc:IsFaceup() and not s.dmfilter(tc,tp) end,tp,0,LOCATION_MZONE,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
	local g1=Duel.SelectTarget(tp,function(tc) return tc:IsFaceup() and not s.dmfilter(tc,tp) end,tp,0,LOCATION_MZONE,1,1,nil)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	Duel.SelectTarget(tp,s.dmfilter,tp,LOCATION_MZONE,LOCATION_MZONE,1,1,nil,tp)
	e:SetLabelObject(g1:GetFirst())
	Duel.SetOperationInfo(0,CATEGORY_DESTROY,g1,1,0,0)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local oc=e:GetLabelObject()
	local g=Duel.GetTargetCards(e)
	local dm=g:Filter(function(tc) return tc~=oc end,nil):GetFirst()
	if oc and g:IsContains(oc) then Duel.Destroy(oc,REASON_EFFECT) end
	if dm and dm:IsFaceup() then
		if dm:IsControler(1-tp) then Duel.GetControl(dm,tp) end
		if dm:IsControler(tp) and dm:IsDefensePos() then Duel.ChangePosition(dm,POS_FACEUP_ATTACK) end
	end
end
