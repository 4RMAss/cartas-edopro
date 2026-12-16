--Fossil Warrior Skull King (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--1 monstruo Roca de tu Cementerio + 1 Guerrero de Nivel 7 o más del Cementerio de tu rival
	Fusion.AddProcMix(c,true,true,s.ffilter1,s.ffilter2)
	Auxiliary.addLizardCheck(c)
	--Debe ser invocado con "Fossil Fusion" y no puede invocarse de otra forma
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(aux.FossilLimit)
	c:RegisterEffect(e0)
	--Al final del Damage Step, si el rival controla otro monstruo después de que esta carta ataque: puede atacar otra vez
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_DAMAGE_STEP_END)
	e1:SetCondition(function(e)
		local c=e:GetHandler()
		return Duel.GetAttacker()==c and c:CanChainAttack(0)
			and Duel.IsExistingMatchingCard(aux.TRUE,c:GetControler(),0,LOCATION_MZONE,1,c:GetBattleTarget())
	end)
	e1:SetOperation(function() Duel.ChainAttack() end)
	c:RegisterEffect(e1)
	--Daño de penetración
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_PIERCE)
	c:RegisterEffect(e2)
end
s.listed_names={59419719}
function s.ffilter1(c,fc,sumtype,tp)
	return c:IsRace(RACE_ROCK) and c:IsLocation(LOCATION_GRAVE) and c:IsControler(tp)
end
function s.ffilter2(c,fc,sumtype,tp)
	return c:IsRace(RACE_WARRIOR) and c:IsLevelAbove(7) and c:IsLocation(LOCATION_GRAVE) and c:IsControler(1-tp)
end
