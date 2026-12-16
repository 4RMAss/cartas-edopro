--Blackwing - Jetstream the Blue Sky (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Durante el cálculo de daño: manda esta carta de tu mano al Cementerio; un "Blackwing" que controles no es destruido
	--en esa batalla y el daño de batalla que recibas de esa batalla pasa a ser 0
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,tp) return s.mine(tp)~=nil end)
	e1:SetCost(Cost.SelfToGrave)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
s.listed_series={SET_BLACKWING}
function s.mine(tp)
	local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
	if a and a:IsControler(tp) and a:IsSetCard(SET_BLACKWING) and a:IsRelateToBattle() then return a end
	if d and d:IsControler(tp) and d:IsSetCard(SET_BLACKWING) and d:IsRelateToBattle() then return d end
	return nil
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local tc=s.mine(tp)
	if tc then
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
		e1:SetValue(1)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
		tc:RegisterEffect(e1)
	end
	local e2=Effect.CreateEffect(e:GetHandler())
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_AVOID_BATTLE_DAMAGE)
	e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e2:SetTargetRange(1,0)
	e2:SetValue(1)
	e2:SetReset(RESET_PHASE|PHASE_DAMAGE)
	Duel.RegisterEffect(e2,tp)
end
