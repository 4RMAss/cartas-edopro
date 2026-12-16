--Orgoth the Relentless (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Puede ser invocado por "Dimension Dice" (efecto que requiere tirar un dado)
s.roll_dice=true
function s.initial_effect(c)
	--Si "Dice Dungeon" está boca arriba en el campo, "Dimension Dice" puede invocar esta carta de tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e1:SetCode(EFFECT_SPSUMMON_CONDITION)
	e1:SetValue(function(e,se)
		if not (se and se:GetHandler():IsCode(47292920)) then return true end
		return e:GetHandler():IsLocation(LOCATION_HAND)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(11808215) end,0,LOCATION_ONFIELD,LOCATION_ONFIELD,1,nil)
	end)
	c:RegisterEffect(e1)
end
s.listed_names={47292920,11808215}
