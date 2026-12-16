--Skiel Attack 5 (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--No puede ser Invocado de Modo Normal ni Colocado; solo puede ser invocado de Modo Especial ofreciendo 1 "Skiel Attack 3" que controles
	c:EnableReviveLimit()
	local ea=Effect.CreateEffect(c)
	ea:SetType(EFFECT_TYPE_SINGLE)
	ea:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	ea:SetCode(EFFECT_SPSUMMON_CONDITION)
	ea:SetValue(aux.FALSE)
	c:RegisterEffect(ea)
	local eb=Effect.CreateEffect(c)
	eb:SetDescription(aux.Stringid(id,0))
	eb:SetType(EFFECT_TYPE_FIELD)
	eb:SetCode(EFFECT_SPSUMMON_PROC)
	eb:SetProperty(EFFECT_FLAG_UNCOPYABLE)
	eb:SetRange(LOCATION_HAND)
	eb:SetCondition(function(e,c)
		if c==nil then return true end
		local tp=c:GetControler()
		return Duel.IsExistingMatchingCard(s.pfilter,tp,LOCATION_MZONE,0,1,nil,tp)
	end)
	eb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,c)
		local g=Duel.SelectMatchingCard(tp,s.pfilter,tp,LOCATION_MZONE,0,1,1,nil,tp)
		if #g>0 then g:KeepAlive() e:SetLabelObject(g) return true end
		return false
	end)
	eb:SetOperation(function(e,tp,eg,ep,ev,re,r,rp,c)
		local g=e:GetLabelObject()
		if not g then return end
		Duel.Release(g,REASON_COST)
		g:DeleteGroup()
	end)
	c:RegisterEffect(eb)
	--Si no controlas un monstruo "∞" boca arriba, se destruye
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e0:SetRange(LOCATION_MZONE)
	e0:SetCode(EFFECT_SELF_DESTROY)
	e0:SetCondition(function(e) return not Duel.IsExistingMatchingCard(s.inf,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil) end)
	c:RegisterEffect(e0)
	--Todos tus monstruos pueden atacar directamente al rival
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_DIRECT_ATTACK)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(LOCATION_MZONE,0)
	c:RegisterEffect(e1)
end

s.listed_series={SET_MEKLORD_EMPEROR}
function s.inf(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
s.listed_names={100000045}
function s.pfilter(c,tp)
	return c:IsCode(100000045) and c:IsReleasable() and Duel.GetMZoneCount(tp,c)>0
end
