--Legendary Knight Critias (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Al inicio del Damage Step, cuando batalla contra un monstruo del rival: destierra 1 Trampa de tu mano o Cementerio;
	--usa su efecto como efecto de esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,1))
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BATTLE_START)
	e1:SetCondition(function(e,tp) local bc=e:GetHandler():GetBattleTarget() return bc and bc:IsControler(1-tp) end)
	e1:SetCost(s.cost)
	e1:SetTarget(s.copytg)
	e1:SetOperation(s.copyop)
	c:RegisterEffect(e1)
end
function s.cfilter(c)
	return c:IsTrap() and c:GetActivateEffect() and c:IsAbleToRemoveAsCost()
end
function s.cost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.cfilter,tp,LOCATION_HAND|LOCATION_GRAVE,0,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	local tc=Duel.SelectMatchingCard(tp,s.cfilter,tp,LOCATION_HAND|LOCATION_GRAVE,0,1,1,nil):GetFirst()
	Duel.Remove(tc,POS_FACEUP,REASON_COST)
	e:SetLabelObject(tc)
end

--Usa el efecto de activación de una Trampa como efecto de esta carta
function s.copytg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local tc=e:GetLabelObject()
	local ae=tc and tc:GetActivateEffect()
	if not ae then return end
	local ftg=ae:GetTarget()
	e:SetProperty(ae:IsHasProperty(EFFECT_FLAG_CARD_TARGET) and EFFECT_FLAG_CARD_TARGET or 0)
	if ftg then ftg(e,tp,eg,ep,ev,re,r,rp,1) end
end
function s.copyop(e,tp,eg,ep,ev,re,r,rp)
	local tc=e:GetLabelObject()
	local ae=tc and tc:GetActivateEffect()
	if not ae then return end
	local fop=ae:GetOperation()
	if fop then fop(e,tp,eg,ep,ev,re,r,rp) end
end
