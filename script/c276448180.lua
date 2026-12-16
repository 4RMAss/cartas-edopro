--Speed Spell - High Speed Crash (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo con 2 o más Contadores de Velocidad: destruye 1 carta que controles y 1 otra carta del campo
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp)
		local fc=Duel.GetFieldCard(tp,LOCATION_FZONE,0)
		return fc and fc:GetCounter(0x91)>=2
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local c=e:GetHandler()
		if chkc then return false end
		if chk==0 then return Duel.IsExistingTarget(s.f1,tp,LOCATION_ONFIELD,0,1,c,c) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		local g1=Duel.SelectTarget(tp,s.f1,tp,LOCATION_ONFIELD,0,1,1,c,c)
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		local g2=Duel.SelectTarget(tp,aux.TRUE,tp,LOCATION_ONFIELD,LOCATION_ONFIELD,1,1,Group.FromCards(c,g1:GetFirst()))
		g1:Merge(g2)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g1,2,0,0)
	end)
	e1:SetOperation(function(e)
		local g=Duel.GetTargetCards(e)
		if #g>0 then Duel.Destroy(g,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
function s.f1(c,ec)
	return Duel.IsExistingTarget(aux.TRUE,0,LOCATION_ONFIELD,LOCATION_ONFIELD,1,Group.FromCards(c,ec))
end
