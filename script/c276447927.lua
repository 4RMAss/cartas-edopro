--Twin Vortex (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo del rival declara un ataque: 1 monstruo que controles y 1 del rival; destrúyelos
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return false end
		if chk==0 then return Duel.IsExistingTarget(nil,tp,LOCATION_MZONE,0,1,nil) and Duel.IsExistingTarget(nil,tp,0,LOCATION_MZONE,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		local g=Duel.SelectTarget(tp,nil,tp,LOCATION_MZONE,0,1,1,nil)
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		g:Merge(Duel.SelectTarget(tp,nil,tp,0,LOCATION_MZONE,1,1,nil))
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,2,0,0)
	end)
	e1:SetOperation(function(e)
		local g=Duel.GetTargetCards(e)
		if #g>0 then Duel.Destroy(g,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
