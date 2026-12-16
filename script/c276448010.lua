--Shark Fortress (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--3 monstruos de Nivel 5 (2 si controlas un Monstruo Xyz boca arriba)
	Xyz.AddProcedure(c,nil,5,2,nil,nil,3,nil,false,s.xyzcheck)
	c:EnableReviveLimit()
	--El rival no puede elegir como objetivo de un ataque a otros monstruos que no sean este
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(0,LOCATION_MZONE)
	e1:SetValue(function(e,tc) return tc~=e:GetHandler() end)
	c:RegisterEffect(e1)
	--En tu Battle Phase: desacopla 1 material; 1 otro "Shark" tuyo que ya atacó puede atacar otra vez
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_MZONE)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetCondition(function(e,tp) return Duel.IsTurnPlayer(tp) and Duel.IsBattlePhase() and not Duel.IsDamageStep() end)
	e2:SetCost(Cost.DetachFromSelf(1))
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local c=e:GetHandler()
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.atkfilter(chkc) and chkc~=c end
		if chk==0 then return Duel.IsExistingTarget(s.atkfilter,tp,LOCATION_MZONE,0,1,c) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		Duel.SelectTarget(tp,s.atkfilter,tp,LOCATION_MZONE,0,1,1,c)
	end)
	e2:SetOperation(function(e)
		local tc=Duel.GetFirstTarget()
		if tc and tc:IsRelateToEffect(e) and tc:IsFaceup() then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_EXTRA_ATTACK)
			e1:SetValue(tc:GetAttackAnnouncedCount())
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE)
			tc:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_SHARK}
function s.xyzcheck(g,tp,xyz)
	return #g>=3 or Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsType(TYPE_XYZ) end,tp,LOCATION_MZONE,0,1,g)
end
function s.atkfilter(c)
	return c:IsFaceup() and c:IsSetCard(SET_SHARK) and c:GetAttackAnnouncedCount()>0
end
