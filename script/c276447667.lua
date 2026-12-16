--Number 84: Pain Gainer (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Xyz.AddProcedure(c,nil,11,2)
	c:EnableReviveLimit()

	--No puede ser destruido en batalla, salvo con monstruos "Number"
	local eb=Effect.CreateEffect(c)
	eb:SetType(EFFECT_TYPE_SINGLE)
	eb:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	eb:SetValue(function(e,bc) return not (bc and bc:IsSetCard(SET_NUMBER)) end)
	c:RegisterEffect(eb)

	--Cada vez que tu rival activa una Magia: 300 de daño al rival
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_CHAIN_SOLVED)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return rp==1-tp and re:IsHasType(EFFECT_TYPE_ACTIVATE) and re:IsSpellEffect() end)
	e1:SetOperation(function(e,tp) Duel.Hint(HINT_CARD,0,id) Duel.Damage(1-tp,300,REASON_EFFECT) end)
	c:RegisterEffect(e1)
	--Una vez por turno: quita 1 material; destruye los monstruos boca arriba del rival con DEF igual o menor que la suya
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_DESTROY)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1)
	e2:SetCost(Cost.DetachFromSelf(1))
	e2:SetTarget(s.target)
	e2:SetOperation(s.operation)
	c:RegisterEffect(e2)
end
s.xyz_number=84
function s.filter(c,def)
	return c:IsFaceup() and c:IsDefenseBelow(def)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	local def=e:GetHandler():GetDefense()
	if chk==0 then return Duel.IsExistingMatchingCard(s.filter,tp,0,LOCATION_MZONE,1,nil,def) end
	local g=Duel.GetMatchingGroup(s.filter,tp,0,LOCATION_MZONE,nil,def)
	Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,#g,0,0)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not (c:IsRelateToEffect(e) and c:IsFaceup()) then return end
	local g=Duel.GetMatchingGroup(s.filter,tp,0,LOCATION_MZONE,nil,c:GetDefense())
	if #g>0 then Duel.Destroy(g,REASON_EFFECT) end
end
