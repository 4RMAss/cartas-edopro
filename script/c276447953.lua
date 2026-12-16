--Howl of the Wild (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando una Bestia que controlas destruye en batalla un monstruo del rival: 300 de daño por cada Bestia que controles
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BATTLE_DESTROYED)
	e1:SetCondition(function(e,tp,eg)
		local tc=eg:GetFirst()
		local rc=tc:GetReasonCard()
		return tc:IsPreviousControler(1-tp) and rc and rc:IsControler(tp) and rc:IsRace(RACE_BEAST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local ct=Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_BEAST) end,tp,LOCATION_MZONE,0,nil)
		if chk==0 then return ct>0 end
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,ct*300)
	end)
	e1:SetOperation(function(e,tp)
		local ct=Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsRace(RACE_BEAST) end,tp,LOCATION_MZONE,0,nil)
		if ct>0 then Duel.Damage(1-tp,ct*300,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
