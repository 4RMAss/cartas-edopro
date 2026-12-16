--Synchro Monument (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Cuando se invoca un monstruo Cantante o se Invoca por Sincronía un Monstruo de Sincronía, el rival del jugador que lo
	--invocó no puede activar cartas
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_SUMMON_SUCCESS)
	e1:SetRange(LOCATION_FZONE)
	e1:SetCondition(function(e,tp,eg) return eg:IsExists(Card.IsType,1,nil,TYPE_TUNER) end)
	e1:SetOperation(s.limop)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EVENT_FLIP_SUMMON_SUCCESS)
	c:RegisterEffect(e2)
	local e3=e1:Clone()
	e3:SetCode(EVENT_SPSUMMON_SUCCESS)
	e3:SetCondition(function(e,tp,eg) return eg:IsExists(function(tc) return tc:IsType(TYPE_TUNER) or tc:IsSummonType(SUMMON_TYPE_SYNCHRO) end,1,nil) end)
	c:RegisterEffect(e3)
end
function s.limop(e,tp,eg,ep,ev,re,r,rp)
	local sp=eg:GetFirst():GetSummonPlayer()
	Duel.SetChainLimitTillChainEnd(function(re,rp) return rp==sp end)
end
