--Superheavy Samurai Beast Kyubi (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Synchro.AddProcedure(c,nil,1,1,Synchro.NonTuner(Card.IsSetCard,SET_SUPERHEAVY_SAMURAI),1,99)
	c:EnableReviveLimit()
	--Gana 900 DEF por cada monstruo Invocado de Modo Especial que controle el rival
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(function(e,c) return 900*Duel.GetMatchingGroupCount(Card.IsSpecialSummoned,c:GetControler(),0,LOCATION_MZONE,nil) end)
	c:RegisterEffect(e1)
	--Puede atacar en Defensa boca arriba usando su DEF
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_DEFENSE_ATTACK)
	e2:SetValue(1)
	c:RegisterEffect(e2)
	--Si ataca así, debe atacar al monstruo del rival con más ATK
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e3:SetCondition(function(e) return e:GetHandler():IsDefensePos() end)
	e3:SetValue(function(e,tc)
		local g=Duel.GetMatchingGroup(Card.IsFaceup,e:GetHandlerPlayer(),0,LOCATION_MZONE,nil)
		if #g==0 then return false end
		return not g:GetMaxGroup(Card.GetAttack):IsContains(tc)
	end)
	c:RegisterEffect(e3)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_SINGLE)
	e4:SetCode(EFFECT_CANNOT_DIRECT_ATTACK)
	e4:SetCondition(function(e) return e:GetHandler():IsDefensePos() and Duel.IsExistingMatchingCard(Card.IsFaceup,e:GetHandlerPlayer(),0,LOCATION_MZONE,1,nil) end)
	c:RegisterEffect(e4)
end
s.listed_series={SET_SUPERHEAVY_SAMURAI}
