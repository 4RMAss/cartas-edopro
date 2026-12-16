--Super Fusion God (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--12 monstruos con Niveles distintos (del 1 al 12)
	Fusion.AddProcFunRep(c,s.ffilter,12,true)
	--Solo puede ser invocado de Modo Especial con "Super Polymerization"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(function(e,se) return se and se:GetHandler():IsCode(48130397) end)
	c:RegisterEffect(e0)
	--Su Invocación por Fusión no puede ser negada
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e1:SetCode(EFFECT_CANNOT_DISABLE_SPSUMMON)
	c:RegisterEffect(e1)
	--Al ser Invocado por Fusión: el rival no puede activar cartas ni efectos, y el jugador que lo invocó gana el Duelo
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_SPSUMMON_SUCCESS)
	e2:SetOperation(function(e,tp)
		Duel.SetChainLimitTillChainEnd(function(re,rp,ep) return rp==ep end)
		Duel.Win(e:GetHandler():GetSummonPlayer(),0x60)
	end)
	c:RegisterEffect(e2)
end
s.listed_names={48130397}
function s.ffilter(c,fc,sumtype,tp,sub,mg,sg)
	return c:HasLevel() and c:GetLevel()>=1 and c:GetLevel()<=12 and (not sg or not sg:IsExists(Card.IsLevel,1,c,c:GetLevel()))
end
