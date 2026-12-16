--Dogking (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	aux.AddEquipProcedure(c,nil,s.eqfilter)
	--Gana 500 ATK por cada monstruo Bestia que controles
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_EQUIP)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(function(e,ec)
		return 500*Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_BEAST) end,e:GetHandlerPlayer(),LOCATION_MZONE,0,nil)
	end)
	c:RegisterEffect(e1)
end
--Solo a un monstruo "Inu" o "Dog" en Posición de Ataque
function s.eqfilter(c)
	return c:IsSetCard(0x516) and c:IsAttackPos()
end
