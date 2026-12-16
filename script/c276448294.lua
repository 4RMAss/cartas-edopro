--Skiel Carrier 5 (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--No puede ser Invocado de Modo Normal ni Colocado; solo puede ser invocado de Modo Especial mandando al Cementerio 1 "Skiel Carrier 3" boca arriba que controles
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
		Duel.SendtoGrave(g,REASON_COST)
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
	--Una vez por turno, cuando un monstruo que controlas es elegido como objetivo de un ataque: puedes negar el ataque
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,1))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1)
	e1:SetCondition(function(e,tp) local d=Duel.GetAttackTarget() return d and d:IsControler(tp) end)
	e1:SetOperation(function() Duel.NegateAttack() end)
	c:RegisterEffect(e1)
	--Si un monstruo que controlas destruye en batalla un monstruo del rival: 300 de daño al rival
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,2))
	e2:SetCategory(CATEGORY_DAMAGE)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
	e2:SetCode(EVENT_BATTLE_DESTROYED)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCondition(function(e,tp,eg)
		return eg:IsExists(function(tc) local rc=tc:GetReasonCard() return tc:IsPreviousControler(1-tp) and rc and rc:IsControler(tp) end,1,nil)
	end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetTargetPlayer(1-tp) Duel.SetTargetParam(300) Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,300) end)
	e2:SetOperation(function(e)
		local p,d=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER,CHAININFO_TARGET_PARAM)
		Duel.Damage(p,d,REASON_EFFECT)
	end)
	c:RegisterEffect(e2)
end

s.listed_series={SET_MEKLORD_EMPEROR}
function s.inf(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
s.listed_names={100000046}
function s.pfilter(c,tp)
	return c:IsFaceup() and c:IsCode(100000046) and c:IsAbleToGraveAsCost() and Duel.GetMZoneCount(tp,c)>0
end
