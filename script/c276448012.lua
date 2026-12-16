--Fluffal Crane (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si un monstruo "Fluffal" que controlas es destruido en batalla: devuélvelo a la mano; luego roba 1 carta
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TOHAND+CATEGORY_DRAW)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BATTLE_DESTROYED)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET+EFFECT_FLAG_DAMAGE_STEP)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return eg:IsContains(chkc) and s.filter(chkc,e,tp) end
		if chk==0 then return eg:IsExists(s.filter,1,nil,e,tp) and Duel.IsPlayerCanDraw(tp,1) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RTOHAND)
		local g=eg:FilterSelect(tp,s.filter,1,1,nil,e,tp)
		Duel.SetTargetCard(g)
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e)) or Duel.SendtoHand(tc,nil,REASON_EFFECT)==0 then return end
		Duel.ConfirmCards(1-tp,tc)
		if tc:IsLocation(LOCATION_HAND) then
			Duel.BreakEffect()
			Duel.Draw(tp,1,REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_FLUFFAL}
function s.filter(c,e,tp)
	return c:IsPreviousControler(tp) and c:IsPreviousLocation(LOCATION_MZONE) and c:IsSetCard(SET_FLUFFAL)
		and c:IsLocation(LOCATION_GRAVE|LOCATION_REMOVED) and c:IsAbleToHand() and c:IsCanBeEffectTarget(e)
end
