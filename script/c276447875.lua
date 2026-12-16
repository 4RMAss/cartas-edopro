--Tribute Ticket (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Se activa ofreciendo 1 monstruo que controles
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.CheckReleaseGroupCost(tp,nil,1,false,nil,nil) end
		local g=Duel.SelectReleaseGroupCost(tp,nil,1,1,false,nil,nil)
		Duel.Release(g,REASON_COST)
	end)
	c:RegisterEffect(e1)
	--Para una Invocación por Sacrificio, puedes usar esta carta como 2 Sacrificios
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_SUMMON_PROC)
	e2:SetRange(LOCATION_SZONE)
	e2:SetTargetRange(LOCATION_HAND,0)
	e2:SetCondition(s.ttcon)
	e2:SetTarget(aux.FieldSummonProcTg(s.tttg))
	e2:SetOperation(s.ttop)
	e2:SetValue(SUMMON_TYPE_TRIBUTE)
	c:RegisterEffect(e2)
	local e3=e2:Clone()
	e3:SetCode(EFFECT_SET_PROC)
	c:RegisterEffect(e3)
end
function s.ttcon(e,c,minc)
	if c==nil then return true end
	return minc<=2 and Duel.GetLocationCount(c:GetControler(),LOCATION_MZONE)>0
end
function s.tttg(e,c)
	local mi=c:GetTributeRequirement()
	return mi>0 and mi<=2
end
function s.ttop(e,tp,eg,ep,ev,re,r,rp,c)
	local tc=e:GetHandler()
	c:SetMaterial(Group.FromCards(tc))
	Duel.SendtoGrave(tc,REASON_RELEASE|REASON_COST|REASON_SUMMON|REASON_MATERIAL)
end
