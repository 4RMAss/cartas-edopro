--Goddess Bow (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Se forma con "Queen's Knight" + "The Claw of Hermos": se equipa a "Queen's Knight" mandando "The Claw of Hermos"
	--de tu mano o campo al Cementerio
	aux.AddEquipProcedure(c,nil,aux.FilterBoolFunction(Card.IsCode,25652259),nil,s.cost)
	--Duplica el ATK original del monstruo equipado
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_EQUIP)
	e1:SetCode(EFFECT_SET_BASE_ATTACK)
	e1:SetValue(function(e,ec) return ec:GetBaseAttack()*2 end)
	c:RegisterEffect(e1)
	--Si batalla y el rival activa el efecto de un Monstruo de Efecto que controla: no es destruido en esa batalla y
	--puede atacar otra vez en esta Battle Phase
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_CHAINING)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
		local ec=e:GetHandler():GetEquipTarget()
		return ec and rp==1-tp and re:IsMonsterEffect() and re:GetHandler():IsControler(1-tp)
			and (ec==Duel.GetAttacker() or ec==Duel.GetAttackTarget())
	end)
	e2:SetOperation(s.batop)
	c:RegisterEffect(e2)
end
s.listed_names={25652259,46232525}
function s.cfilter(c)
	return c:IsCode(46232525) and (c:IsLocation(LOCATION_HAND) or c:IsFaceup()) and c:IsAbleToGraveAsCost()
end
function s.cost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.cfilter,tp,LOCATION_HAND|LOCATION_ONFIELD,0,1,e:GetHandler()) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	Duel.SendtoGrave(Duel.SelectMatchingCard(tp,s.cfilter,tp,LOCATION_HAND|LOCATION_ONFIELD,0,1,1,e:GetHandler()),REASON_COST)
end
function s.batop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local ec=c:GetEquipTarget()
	Duel.Hint(HINT_CARD,0,id)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e1:SetValue(1)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
	ec:RegisterEffect(e1)
	if not ec:HasFlagEffect(id) then
		ec:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE,0,1)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_SINGLE)
		e2:SetCode(EFFECT_EXTRA_ATTACK)
		e2:SetValue(1)
		e2:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE)
		ec:RegisterEffect(e2)
	end
end
