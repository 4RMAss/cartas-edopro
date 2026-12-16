--Yellow Luster Shield (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Al activarse: tus monstruos boca arriba pasan a Defensa; mientras siga boca arriba, ganan el 30% de su DEF
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_POSITION)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsAttackPos() end,tp,LOCATION_MZONE,0,nil)
		if #g>0 then Duel.ChangePosition(g,POS_FACEUP_DEFENSE) end
	end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_UPDATE_DEFENSE)
	e2:SetRange(LOCATION_SZONE)
	e2:SetTargetRange(LOCATION_MZONE,0)
	e2:SetTarget(function(e,tc) return tc:IsFaceup() end)
	e2:SetValue(function(e,tc) return math.floor(math.max(tc:GetBaseDefense(),0)*3/10) end)
	c:RegisterEffect(e2)
end
