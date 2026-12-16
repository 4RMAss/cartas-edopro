--Dimension Equilibrium (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si un monstruo que controlas es destruido en batalla y mandado al Cementerio: destierra el monstruo que lo destruyó,
	--invoca el tuyo desde el Cementerio y termina la Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_REMOVE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BATTLE_DESTROYED)
	e1:SetCondition(function(e,tp,eg)
		local tc=eg:GetFirst()
		return tc:IsLocation(LOCATION_GRAVE) and tc:IsPreviousControler(tp)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local tc=eg:GetFirst()
		local bc=tc:GetReasonCard()
		if chk==0 then return bc and bc:IsRelateToBattle() and bc:IsAbleToRemove() and tc:IsCanBeSpecialSummoned(e,0,tp,false,false) end
		Duel.SetTargetCard(Group.FromCards(tc,bc))
		Duel.SetOperationInfo(0,CATEGORY_REMOVE,bc,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,tc,1,0,0)
	end)
	e1:SetOperation(function(e,tp,eg)
		local tc=eg:GetFirst()
		local bc=tc:GetReasonCard()
		if bc and bc:IsRelateToEffect(e) and Duel.Remove(bc,POS_FACEUP,REASON_EFFECT)>0 and tc:IsRelateToEffect(e)
			and Duel.GetLocationCount(tp,LOCATION_MZONE)>0 then
			Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)
		end
		Duel.BreakEffect()
		Duel.SkipPhase(Duel.GetTurnPlayer(),PHASE_BATTLE,RESET_PHASE|PHASE_BATTLE_STEP,1)
	end)
	c:RegisterEffect(e1)
end
