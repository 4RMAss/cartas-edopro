--Comic Hand (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo mientras controles "Toon World" boca arriba: equipa a un monstruo del rival y toma su control
	aux.AddEquipProcedure(c,1,nil,nil,nil,nil,nil,s.condition)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_EQUIP)
	e1:SetCode(EFFECT_SET_CONTROL)
	e1:SetValue(function(e) return e:GetHandlerPlayer() end)
	c:RegisterEffect(e1)
	--Se trata como un Monstruo Toon
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_EQUIP)
	e2:SetCode(EFFECT_ADD_TYPE)
	e2:SetValue(TYPE_TOON)
	c:RegisterEffect(e2)
	--Si el rival no controla monstruos "Toon", el monstruo equipado puede atacar directamente
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_EQUIP)
	e3:SetCode(EFFECT_DIRECT_ATTACK)
	e3:SetCondition(function(e)
		return not Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsType(TYPE_TOON) end,e:GetHandlerPlayer(),0,LOCATION_MZONE,1,nil)
	end)
	c:RegisterEffect(e3)
	--Si "Toon World" es destruido: destruye esta carta
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e4:SetCode(EVENT_DESTROYED)
	e4:SetRange(LOCATION_SZONE)
	e4:SetCondition(function(e,tp,eg) return eg:IsExists(function(tc) return tc:IsCode(15259703) and tc:IsPreviousLocation(LOCATION_ONFIELD) end,1,nil) end)
	e4:SetOperation(function(e) Duel.Destroy(e:GetHandler(),REASON_EFFECT) end)
	c:RegisterEffect(e4)
end
s.listed_names={15259703}
function s.condition(e,tp)
	return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(15259703) end,tp,LOCATION_ONFIELD,0,1,nil)
end
