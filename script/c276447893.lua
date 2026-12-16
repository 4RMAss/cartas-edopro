--For Our Dreams (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Durante una batalla de tu monstruo: si fuera a ser destruido en esa batalla, ofreces 1 otro monstruo que controles
	--en su lugar
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetHintTiming(TIMING_DAMAGE_STEP)
	e1:SetCondition(function(e,tp)
		local mc,oc=Duel.GetBattleMonster(tp)
		return mc and oc and Duel.IsBattlePhase() and not (Duel.IsPhase(PHASE_DAMAGE) and Duel.IsDamageCalculated())
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local mc=Duel.GetBattleMonster(tp)
		if chk==0 then return Duel.CheckReleaseGroup(tp,nil,1,mc) end
	end)
	e1:SetOperation(function(e,tp)
		local mc=Duel.GetBattleMonster(tp)
		if not mc then return end
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
		e1:SetCode(EFFECT_DESTROY_REPLACE)
		e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
			local c=e:GetHandler()
			if chk==0 then return c:IsReason(REASON_BATTLE) and not c:IsReason(REASON_REPLACE) and Duel.CheckReleaseGroup(tp,nil,1,c) end
			if not Duel.SelectEffectYesNo(tp,e:GetOwner(),96) then return false end
			local g=Duel.SelectReleaseGroup(tp,nil,1,1,c)
			Duel.Release(g,REASON_EFFECT|REASON_REPLACE)
			return true
		end)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
		mc:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
end
