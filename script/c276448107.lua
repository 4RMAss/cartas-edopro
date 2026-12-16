--Heroic Challenger - Extra Sword (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Mientras sea Material Xyz de un Monstruo Xyz Guerrero, ese monstruo gana 1000 ATK
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_XMATERIAL)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetCondition(function(e) return e:GetHandler():IsRace(RACE_WARRIOR) end)
	e1:SetValue(1000)
	c:RegisterEffect(e1)
end
