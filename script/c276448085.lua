--Malicevorous Fork (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Puedes invocar esta carta de tu mano mandando 1 monstruo "Malicevorous" de tu mano al Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_SPSUMMON_PROC)
	e1:SetProperty(EFFECT_FLAG_UNCOPYABLE)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,c)
		if c==nil then return true end
		local tp=c:GetControler()
		return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.IsExistingMatchingCard(s.cfilter,tp,LOCATION_HAND,0,1,c)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,c)
		local g=Duel.GetMatchingGroup(s.cfilter,tp,LOCATION_HAND,0,c)
		local sg=aux.SelectUnselectGroup(g,e,tp,1,1,nil,1,tp,HINTMSG_TOGRAVE,nil,nil,true)
		if #sg>0 then sg:KeepAlive() e:SetLabelObject(sg) return true end
		return false
	end)
	e1:SetOperation(function(e,tp,eg,ep,ev,re,r,rp,c)
		local g=e:GetLabelObject()
		if not g then return end
		Duel.SendtoGrave(g,REASON_COST)
		g:DeleteGroup()
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_MALICEVOROUS}
function s.cfilter(c)
	return c:IsSetCard(SET_MALICEVOROUS) and c:IsMonster() and c:IsAbleToGraveAsCost()
end
