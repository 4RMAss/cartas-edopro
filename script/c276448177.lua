--Elemental HERO Rampart Blaster (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--"Elemental HERO Clayman" + "Elemental HERO Burstinatrix"
	Fusion.AddProcMix(c,true,true,84327329,58932615)
	--Debe ser Invocado por Fusión
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(aux.fuslimit)
	c:RegisterEffect(e0)
	--En Defensa boca arriba puede atacar, y debe atacar directamente; su ATK se reduce a la mitad solo durante el cálculo de daño
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_DEFENSE_ATTACK)
	e1:SetValue(1)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_DIRECT_ATTACK)
	e2:SetCondition(s.defcon)
	c:RegisterEffect(e2)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e3:SetCondition(s.defcon)
	e3:SetValue(1)
	c:RegisterEffect(e3)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_SINGLE)
	e4:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCode(EFFECT_SET_ATTACK_FINAL)
	e4:SetCondition(function(e)
		local c=e:GetHandler()
		return Duel.GetCurrentPhase()==PHASE_DAMAGE_CAL and c:IsDefensePos() and c==Duel.GetAttacker() and Duel.GetAttackTarget()==nil
	end)
	e4:SetValue(function(e,c) return math.floor(c:GetAttack()/2) end)
	c:RegisterEffect(e4)
end
s.listed_names={84327329,58932615}
s.material_setcode={SET_HERO,SET_ELEMENTAL_HERO}
function s.defcon(e)
	return e:GetHandler():IsDefensePos()
end
