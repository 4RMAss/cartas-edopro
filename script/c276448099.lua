--Black Cat-astrophe (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si controlas 2 o más monstruos boca abajo en Defensa: termina la Battle Phase del rival
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetHintTiming(0,TIMING_BATTLE_START|TIMING_ATTACK)
	e1:SetCondition(function(e,tp)
		return Duel.IsTurnPlayer(1-tp) and Duel.IsBattlePhase()
			and Duel.GetMatchingGroupCount(Card.IsPosition,tp,LOCATION_MZONE,0,nil,POS_FACEDOWN_DEFENSE)>=2
	end)
	e1:SetOperation(function(e,tp)
		Duel.SkipPhase(1-tp,PHASE_BATTLE,RESET_PHASE|PHASE_BATTLE_STEP,1)
	end)
	c:RegisterEffect(e1)
end
