--Hydradrive Mutation (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local SET_HYDRADRIVE=0x577
function s.initial_effect(c)
	--No puede ser Invocada de Modo Normal ni Colocada; primero debe ser Invocada de Modo Especial por su propio efecto
	c:EnableUnsummonable()
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(function(e,se) local c=e:GetHandler() return c:IsStatus(STATUS_PROC_COMPLETE) or (se and se:GetHandler()==c) end)
	c:RegisterEffect(e0)
	--(Efecto Rápido) En tu mano: elige 1 Trampa Continua boca arriba que controles; devuélvela a la mano, invoca esta carta
	--y luego puedes colocar 1 Trampa Continua de tu mano (puede activarse este turno)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOHAND+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetRange(LOCATION_HAND)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local c=e:GetHandler()
		if chkc then return chkc:IsLocation(LOCATION_SZONE) and chkc:IsControler(tp) and s.ctfilter(chkc) end
		if chk==0 then return Duel.IsExistingTarget(s.ctfilter,tp,LOCATION_SZONE,0,1,nil)
			and Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and c:IsCanBeSpecialSummoned(e,0,tp,false,false) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_RTOHAND)
		local g=Duel.SelectTarget(tp,s.ctfilter,tp,LOCATION_SZONE,0,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e)) or Duel.SendtoHand(tc,nil,REASON_EFFECT)==0 or not tc:IsLocation(LOCATION_HAND) then return end
		if not c:IsRelateToEffect(e) or Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)==0 then return end
		c:CompleteProcedure()
		local g=Duel.GetMatchingGroup(s.setfilter,tp,LOCATION_HAND,0,nil)
		if #g>0 and Duel.SelectYesNo(tp,aux.Stringid(id,1)) then
			Duel.BreakEffect()
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SET)
			local sc=g:Select(tp,1,1,nil):GetFirst()
			if Duel.SSet(tp,sc)>0 then
				local e1=Effect.CreateEffect(c)
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetCode(EFFECT_TRAP_ACT_IN_SET_TURN)
				e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
				e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
				sc:RegisterEffect(e1)
			end
		end
	end)
	c:RegisterEffect(e1)
	--Una vez por turno: elige 1 monstruo boca arriba del campo; el Atributo de esta carta pasa a ser el suyo
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,2))
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_MZONE)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetCountLimit(1)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local c=e:GetHandler()
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsFaceup() and chkc~=c end
		if chk==0 then return Duel.IsExistingTarget(Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,1,c) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		Duel.SelectTarget(tp,Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,1,1,c)
	end)
	e2:SetOperation(function(e)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if c:IsRelateToEffect(e) and c:IsFaceup() and tc and tc:IsRelateToEffect(e) and tc:IsFaceup() then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_CHANGE_ATTRIBUTE)
			e1:SetValue(tc:GetAttribute())
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			c:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e2)
end
function s.ctfilter(c)
	return c:IsFaceup() and c:IsContinuousTrap() and c:IsAbleToHand()
end
function s.setfilter(c)
	return c:IsContinuousTrap() and c:IsSSetable()
end
