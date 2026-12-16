--Assault Blackwing - Sayo the Hidden Rain (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Synchro.AddProcedure(c,nil,1,1,Synchro.NonTuner(nil),1,1)
	c:EnableReviveLimit()
	--Si es Invocado por Sincronía usando un monstruo "Blackwing" como material, se trata como Cantante mientras esté boca arriba
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_MATERIAL_CHECK)
	e1:SetValue(function(e,c)
		if c:GetMaterial():IsExists(Card.IsSetCard,1,nil,SET_BLACKWING) then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_ADD_TYPE)
			e1:SetValue(TYPE_TUNER)
			e1:SetReset(RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD))
			c:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
	--Hasta dos veces por turno, no puede ser destruido en batalla
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCode(EFFECT_INDESTRUCTABLE_COUNT)
	e2:SetCountLimit(2)
	e2:SetValue(function(e,re,r) return (r&REASON_BATTLE)~=0 end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_BLACKWING}
