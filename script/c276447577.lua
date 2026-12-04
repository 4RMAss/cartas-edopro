--Overpower (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--An effect "that negates a monster's attack": an effect of your opponent that targets your attacking monster during
--its attack (it does not destroy it, banish it, return it or take control of it).
function s.initial_effect(c)
	--Activate
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_NEGATE+CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_CHAINING)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
local REMOVES=CATEGORY_DESTROY|CATEGORY_REMOVE|CATEGORY_TOHAND|CATEGORY_TODECK|CATEGORY_TOGRAVE|CATEGORY_CONTROL|CATEGORY_RELEASE
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	if rp==tp or not Duel.IsChainNegatable(ev) then return false end
	if not (re:IsHasType(EFFECT_TYPE_ACTIVATE) or re:IsMonsterEffect()) then return false end
	if not re:IsHasProperty(EFFECT_FLAG_CARD_TARGET) or re:IsHasCategory(REMOVES) then return false end
	local a=Duel.GetAttacker()
	if not a or not a:IsControler(tp) or not a:IsRelateToBattle() then return false end
	local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
	return g and g:IsContains(a)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
	if re:GetHandler():IsDestructable() and re:GetHandler():IsRelateToEffect(re) then
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,eg,1,0,0)
	end
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	if Duel.NegateActivation(ev) and re:GetHandler():IsRelateToEffect(re) then
		Duel.Destroy(eg,REASON_EFFECT)
	end
end
