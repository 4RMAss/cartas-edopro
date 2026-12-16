--Cat World (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local function nekocat(c) return c:IsSetCard(0x538) or c:IsSetCard(0x50e) end

function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Los monstruos "Neko" y "Cat" en el campo ganan ATK igual a su ATK original
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetRange(LOCATION_FZONE)
	e1:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e1:SetTarget(function(e,tc) return nekocat(tc) end)
	e1:SetValue(function(e,tc) return math.max(tc:GetBaseAttack(),0) end)
	c:RegisterEffect(e1)
end
