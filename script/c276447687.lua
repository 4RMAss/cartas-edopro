--Cat Girl (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Una vez por turno, en el turno del rival: si un efecto fuera a cambiar la posición de batalla de un monstruo del rival,
	--se niega la activación de ese efecto
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_CHAINING)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	if not Duel.IsTurnPlayer(1-tp) or e:GetHandler():HasFlagEffect(id) or not Duel.IsChainNegatable(ev) then return false end
	local ex,tg,ct=Duel.GetOperationInfo(ev,CATEGORY_POSITION)
	if not ex then return false end
	if tg and #tg>0 then return tg:IsExists(Card.IsControler,1,nil,1-tp) end
	return true
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	e:GetHandler():RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
	Duel.Hint(HINT_CARD,0,id)
	Duel.NegateActivation(ev)
end
