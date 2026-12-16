--Sinister Seeds (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo en Ataque que controlas fuera a ser destruido en batalla: reduce el daño de batalla en múltiplos
	--de 1000; por cada 1000 reducidos invoca 1 "Sinister Seed Token" en Defensa; luego termina la Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_TOKEN)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_PRE_BATTLE_DAMAGE)
	e1:SetCondition(function(e,tp,eg,ep,ev)
		local mc=Duel.GetBattleMonster(tp)
		return ep==tp and ev>=1000 and mc and mc:IsAttackPos()
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsPlayerCanSpecialSummonMonster(tp,60406592,0,TYPES_TOKEN,100,100,1,RACE_PLANT,ATTRIBUTE_DARK,POS_FACEUP_DEFENSE) end
		Duel.SetOperationInfo(0,CATEGORY_TOKEN,nil,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,0)
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={60406592}
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local ct=math.min(ev//1000,Duel.GetLocationCount(tp,LOCATION_MZONE))
	if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ct=math.min(ct,1) end
	if ct<=0 or not Duel.IsPlayerCanSpecialSummonMonster(tp,60406592,0,TYPES_TOKEN,100,100,1,RACE_PLANT,ATTRIBUTE_DARK,POS_FACEUP_DEFENSE) then return end
	Duel.ChangeBattleDamage(tp,ev-ct*1000)
	for i=1,ct do
		Duel.SpecialSummonStep(Duel.CreateToken(tp,60406592),0,tp,tp,false,false,POS_FACEUP_DEFENSE)
	end
	Duel.SpecialSummonComplete()
	Duel.SkipPhase(Duel.GetTurnPlayer(),PHASE_BATTLE,RESET_PHASE|PHASE_BATTLE_STEP,1)
end
