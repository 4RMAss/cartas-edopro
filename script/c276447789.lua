--Legendary Knight Hermos (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo que controlas es elegido como objetivo de un ataque: puedes cambiar el objetivo a esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,1))
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return d and d:IsControler(tp) and d~=e:GetHandler()
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		local a=Duel.GetAttacker()
		if c:IsRelateToEffect(e) and c:IsFaceup() and a and a:IsRelateToBattle() and not a:IsImmuneToEffect(e) then
			Duel.ChangeAttackTarget(c)
		end
	end)
	c:RegisterEffect(e1)
	--(Efecto Rápido) Destierra 1 Monstruo de Efecto de tu Cementerio; gana sus efectos hasta la End Phase
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,2))
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCost(s.cpcost)
	e2:SetOperation(s.cpop)
	c:RegisterEffect(e2)
	--Una vez por turno (Efecto Rápido): destierra 3 monstruos de tu Deck; su ATK se triplica cada vez que es atacada este turno
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,0))
	e3:SetType(EFFECT_TYPE_QUICK_O)
	e3:SetCode(EVENT_FREE_CHAIN)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCountLimit(1)
	e3:SetCost(s.tricost)
	e3:SetOperation(s.triop)
	c:RegisterEffect(e3)
end
function s.cpfilter(c)
	return c:IsType(TYPE_EFFECT) and c:IsAbleToRemoveAsCost()
end
function s.cpcost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.cpfilter,tp,LOCATION_GRAVE,0,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	local tc=Duel.SelectMatchingCard(tp,s.cpfilter,tp,LOCATION_GRAVE,0,1,1,nil):GetFirst()
	Duel.Remove(tc,POS_FACEUP,REASON_COST)
	e:SetLabel(tc:GetOriginalCode())
end
function s.cpop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:IsRelateToEffect(e) and c:IsFaceup() then
		c:CopyEffect(e:GetLabel(),RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,1)
	end
end
function s.trifilter(c)
	return c:IsMonster() and c:IsAbleToRemoveAsCost()
end
function s.tricost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.trifilter,tp,LOCATION_DECK,0,3,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	Duel.Remove(Duel.SelectMatchingCard(tp,s.trifilter,tp,LOCATION_DECK,0,3,3,nil),POS_FACEUP,REASON_COST)
end
function s.triop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not (c:IsRelateToEffect(e) and c:IsFaceup()) then return end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetOperation(function(e)
		local h=e:GetHandler()
		if not h:IsFaceup() then return end
		Duel.Hint(HINT_CARD,0,id)
		local e1=Effect.CreateEffect(h)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(h:GetAttack()*3)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
		h:RegisterEffect(e1)
	end)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	c:RegisterEffect(e1)
end
