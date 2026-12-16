--Fossil Warrior Skull Bone (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--1 monstruo Roca de tu Cementerio + 1 Guerrero de Nivel 4 o menos del Cementerio de tu rival
	Fusion.AddProcMix(c,true,true,s.ffilter1,s.ffilter2)
	Auxiliary.addLizardCheck(c)
	--Debe ser invocado con "Fossil Fusion" y no puede invocarse de otra forma
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(aux.FossilLimit)
	c:RegisterEffect(e0)
	--Puede hacer hasta 2 ataques a monstruos en cada Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_EXTRA_ATTACK_MONSTER)
	e1:SetValue(1)
	c:RegisterEffect(e1)
end
s.listed_names={59419719}
function s.ffilter1(c,fc,sumtype,tp)
	return c:IsRace(RACE_ROCK) and c:IsLocation(LOCATION_GRAVE) and c:IsControler(tp)
end
function s.ffilter2(c,fc,sumtype,tp)
	return c:IsRace(RACE_WARRIOR) and c:IsLevelBelow(4) and c:IsLocation(LOCATION_GRAVE) and c:IsControler(1-tp)
end
