--Bending Destiny (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo si los únicos monstruos boca arriba que controlas son "Fortune Lady": niega una Invocación Normal o la activación
	--de una Magia/Trampa y devuelve esa carta a la mano; no puede volver a usarse este turno
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DISABLE_SUMMON+CATEGORY_TOHAND)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_SUMMON)
	e1:SetCondition(function(e,tp) return s.fl(tp) and Duel.GetCurrentChain()==0 end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DISABLE_SUMMON,eg,#eg,0,0) end)
	e1:SetOperation(function(e,tp,eg)
		Duel.NegateSummon(eg)
		s.tohand(e,eg)
	end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_NEGATE+CATEGORY_TOHAND)
	e2:SetType(EFFECT_TYPE_ACTIVATE)
	e2:SetCode(EVENT_CHAINING)
	e2:SetCondition(function(e,tp,eg,ep,ev,re) return s.fl(tp) and re:IsHasType(EFFECT_TYPE_ACTIVATE) and Duel.IsChainNegatable(ev) end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0) end)
	e2:SetOperation(function(e,tp,eg,ep,ev,re)
		local rc=re:GetHandler()
		if Duel.NegateActivation(ev) and rc:IsRelateToEffect(re) then
			rc:CancelToGrave()
			s.tohand(e,Group.FromCards(rc))
		end
	end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_FORTUNE_LADY}
function s.fl(tp)
	local g=Duel.GetMatchingGroup(Card.IsFaceup,tp,LOCATION_MZONE,0,nil)
	return #g>0 and not g:IsExists(function(tc) return not tc:IsSetCard(SET_FORTUNE_LADY) end,1,nil)
end
function s.tohand(e,g)
	if Duel.SendtoHand(g,nil,REASON_EFFECT)==0 then return end
	for tc in g:Filter(Card.IsLocation,nil,LOCATION_HAND):Iter() do
		for _,code in ipairs({EFFECT_CANNOT_SUMMON,EFFECT_CANNOT_MSET,EFFECT_CANNOT_SPECIAL_SUMMON,EFFECT_CANNOT_SSET}) do
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(code)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			tc:RegisterEffect(e1)
		end
		local e2=Effect.CreateEffect(e:GetHandler())
		e2:SetType(EFFECT_TYPE_FIELD)
		e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e2:SetCode(EFFECT_CANNOT_ACTIVATE)
		e2:SetTargetRange(1,1)
		e2:SetLabelObject(tc)
		e2:SetValue(function(e,re) return re:GetHandler()==e:GetLabelObject() end)
		e2:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e2,e:GetHandlerPlayer())
	end
end
