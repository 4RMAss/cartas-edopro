--Queen Angel of Roses (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Una vez por turno, en tu Standby Phase: destruye el monstruo boca arriba con menos ATK del campo
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_PHASE+PHASE_STANDBY)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1)
	e1:SetCondition(function(e,tp) return Duel.IsTurnPlayer(tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return true end
		local g=Duel.GetMatchingGroup(Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,nil)
		if #g>0 then Duel.SetOperationInfo(0,CATEGORY_DESTROY,g:GetMinGroup(Card.GetAttack),1,0,0) end
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetMatchingGroup(Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,nil)
		if #g==0 then return end
		local mg=g:GetMinGroup(Card.GetAttack)
		if #mg>1 then
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
			mg=mg:Select(tp,1,1,nil)
		end
		Duel.HintSelection(mg)
		Duel.Destroy(mg,REASON_EFFECT)
	end)
	c:RegisterEffect(e1)
end
