--Blockman (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Ofrece esta carta: invoca en Defensa tantos "Block Tokens" como turnos lleva boca arriba en tu campo; no pueden atacar
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_TOKEN)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return c:IsReleasable() end
		e:SetLabel(s.turns(c))
		Duel.Release(c,REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetMZoneCount(tp,e:GetHandler())>0
			and Duel.IsPlayerCanSpecialSummonMonster(tp,48115278,0,TYPES_TOKEN,1000,1500,4,RACE_ROCK,ATTRIBUTE_EARTH,POS_FACEUP_DEFENSE) end
		Duel.SetOperationInfo(0,CATEGORY_TOKEN,nil,e:GetLabel(),0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,e:GetLabel(),tp,0)
	end)
	e1:SetOperation(function(e,tp)
		local ct=math.min(e:GetLabel(),Duel.GetLocationCount(tp,LOCATION_MZONE))
		if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ct=math.min(ct,1) end
		if ct<=0 or not Duel.IsPlayerCanSpecialSummonMonster(tp,48115278,0,TYPES_TOKEN,1000,1500,4,RACE_ROCK,ATTRIBUTE_EARTH,POS_FACEUP_DEFENSE) then return end
		for i=1,ct do
			local token=Duel.CreateToken(tp,48115278)
			if Duel.SpecialSummonStep(token,0,tp,tp,false,false,POS_FACEUP_DEFENSE) then
				local e1=Effect.CreateEffect(e:GetHandler())
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
				e1:SetReset(RESET_EVENT|RESETS_STANDARD)
				token:RegisterEffect(e1,true)
			end
		end
		Duel.SpecialSummonComplete()
	end)
	c:RegisterEffect(e1)
	--Si se voltea boca arriba, empieza a contar desde ese turno
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_FLIP)
	e2:SetOperation(function(e) e:GetHandler():RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1,Duel.GetTurnCount()) end)
	c:RegisterEffect(e2)
end
s.listed_names={48115278}
function s.turns(c)
	local start=c:GetFlagEffectLabel(id) or c:GetTurnID()
	return Duel.GetTurnCount()-start+1
end
