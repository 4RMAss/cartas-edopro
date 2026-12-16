--The Flute of Summoning Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo mientras "Lord of D." esté boca arriba en el campo: hasta la End Phase, ambos jugadores pueden invocar de Modo
	--Especial hasta 2 monstruos Dragón de sus manos
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(function(e,tp) return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(17985575) end,tp,LOCATION_MZONE,LOCATION_MZONE,1,nil) end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local e1=Effect.CreateEffect(c)
		e1:SetDescription(aux.Stringid(id,1))
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetCode(EFFECT_SPSUMMON_PROC)
		e1:SetProperty(EFFECT_FLAG_UNCOPYABLE+EFFECT_FLAG_IGNORE_IMMUNE)
		e1:SetRange(LOCATION_HAND)
		e1:SetCondition(function(e,c)
			if c==nil then return true end
			local p=c:GetControler()
			return Duel.GetFlagEffect(p,id)<2 and Duel.GetLocationCount(p,LOCATION_MZONE)>0
		end)
		e1:SetOperation(function(e,tp,eg,ep,ev,re,r,rp,c) Duel.RegisterFlagEffect(c:GetControler(),id,RESET_PHASE|PHASE_END,0,1) end)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_GRANT)
		e2:SetTargetRange(LOCATION_HAND,LOCATION_HAND)
		e2:SetTarget(function(e,tc) return tc:IsRace(RACE_DRAGON) end)
		e2:SetLabelObject(e1)
		e2:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e2,tp)
	end)
	c:RegisterEffect(e1)
end
s.listed_names={17985575}
