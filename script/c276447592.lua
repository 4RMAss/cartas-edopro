--Secret Sect Druid Wid (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Activate 1 Continuous Spell from your hand
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetProperty(EFFECT_FLAG_DELAY+EFFECT_FLAG_DAMAGE_STEP)
	e1:SetCode(EVENT_TO_GRAVE)
	e1:SetCondition(s.accon)
	e1:SetTarget(s.actg)
	e1:SetOperation(s.acop)
	c:RegisterEffect(e1)
end
function s.accon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():IsReason(REASON_DESTROY)
end
--Mágica Continua de la mano que se puede activar (también si Wid fue destruido en el Damage Step)
function s.filter(c,tp,eg,ep,ev,re,r,rp)
	if not c:IsContinuousSpell() or c:IsHasEffect(EFFECT_CANNOT_TRIGGER) then return false end
	local te=c:GetActivateEffect()
	if not te then return false end
	if not Duel.IsDamageStep() then return te:IsActivatable(tp,true,true) end
	local con,tg=te:GetCondition(),te:GetTarget()
	return (not con or con(te,tp,eg,ep,ev,re,r,rp)) and (not tg or tg(te,tp,eg,ep,ev,re,r,rp,0))
end
function s.actg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_SZONE)>0
		and Duel.IsExistingMatchingCard(s.filter,tp,LOCATION_HAND,0,1,nil,tp,eg,ep,ev,re,r,rp) end
end
function s.acop(e,tp,eg,ep,ev,re,r,rp)
	if Duel.GetLocationCount(tp,LOCATION_SZONE)<=0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOFIELD)
	local tc=Duel.SelectMatchingCard(tp,s.filter,tp,LOCATION_HAND,0,1,1,nil,tp,eg,ep,ev,re,r,rp):GetFirst()
	if not tc or not Duel.MoveToField(tc,tp,tp,LOCATION_SZONE,POS_FACEUP,true) then return end
	--se activa como si la hubieras activado tú
	local te=tc:GetActivateEffect()
	local co,tg,op=te:GetCost(),te:GetTarget(),te:GetOperation()
	tc:CreateEffectRelation(te)
	if co then co(te,tp,eg,ep,ev,re,r,rp,1) end
	if tg then tg(te,tp,eg,ep,ev,re,r,rp,1) end
	local g=Duel.GetChainInfo(0,CHAININFO_TARGET_CARDS)
	if g then
		for etc in g:Iter() do etc:CreateEffectRelation(te) end
	end
	if op then op(te,tp,eg,ep,ev,re,r,rp) end
	tc:ReleaseEffectRelation(te)
	if g then
		for etc in g:Iter() do etc:ReleaseEffectRelation(te) end
	end
	Duel.RaiseEvent(tc,4179255,te,0,tp,tp,Duel.GetCurrentChain())
end
