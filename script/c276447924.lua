--Armor Ninjitsu Art of Rust Mist (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo si controlas un monstruo "Ninja" boca arriba. El ATK de los monstruos invocados de Modo Especial que controle el
	--rival se reduce a la mitad
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(function(e,tp) return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_NINJA) end,tp,LOCATION_MZONE,0,1,nil) end)
	e1:SetOperation(function(e,tp) s.halve(e,Duel.GetMatchingGroup(s.filter,tp,0,LOCATION_MZONE,nil)) end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_SPSUMMON_SUCCESS)
	e2:SetRange(LOCATION_SZONE)
	e2:SetOperation(function(e,tp,eg) s.halve(e,eg:Filter(function(tc) return tc:IsControler(1-tp) and s.filter(tc) end,nil)) end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_NINJA}
function s.filter(c)
	return c:IsFaceup() and c:IsSummonType(SUMMON_TYPE_SPECIAL) and not c:HasFlagEffect(id)
end
function s.halve(e,g)
	local c=e:GetHandler()
	for tc in g:Iter() do
		tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(tc:GetAttack()//2)
		e1:SetLabelObject(c)
		e1:SetCondition(function(e) local oc=e:GetLabelObject() return oc:IsFaceup() and oc:IsLocation(LOCATION_SZONE) end)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		tc:RegisterEffect(e1)
	end
end
