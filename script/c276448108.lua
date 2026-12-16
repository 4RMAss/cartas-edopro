--Drone XL (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local SET_DRONE=0x581
local TOKEN_DRONE=511009746
function s.initial_effect(c)
	--Si esta carta, Invocada de Modo Normal este turno, es mandada al Cementerio como Material de Enlace: puedes invocar
	--1 "Drone Token" (Máquina/VIENTO/Nivel 1/ATK 0/DEF 0)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e0:SetCode(EVENT_SUMMON_SUCCESS)
	e0:SetOperation(function(e)
		e:GetHandler():RegisterFlagEffect(id,RESET_EVENT|(RESETS_STANDARD&~(RESET_TOGRAVE|RESET_LEAVE))|RESET_PHASE|PHASE_END,0,1)
	end)
	c:RegisterEffect(e0)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_TOKEN)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_MATERIAL)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
		local c=e:GetHandler()
		return r==REASON_LINK and c:IsLocation(LOCATION_GRAVE) and c:HasFlagEffect(id)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsPlayerCanSpecialSummonMonster(tp,TOKEN_DRONE,SET_DRONE,TYPES_TOKEN,0,0,1,RACE_MACHINE,ATTRIBUTE_WIND) end
		Duel.SetOperationInfo(0,CATEGORY_TOKEN,nil,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,0)
	end)
	e1:SetOperation(function(e,tp)
		if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0
			or not Duel.IsPlayerCanSpecialSummonMonster(tp,TOKEN_DRONE,SET_DRONE,TYPES_TOKEN,0,0,1,RACE_MACHINE,ATTRIBUTE_WIND) then return end
		Duel.SpecialSummon(Duel.CreateToken(tp,TOKEN_DRONE),0,tp,tp,false,false,POS_FACEUP)
	end)
	c:RegisterEffect(e1)
end
s.listed_names={511009746}
