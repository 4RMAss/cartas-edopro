--Granel Guard 3 (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si no controlas un monstruo "∞" boca arriba, se destruye
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e0:SetRange(LOCATION_MZONE)
	e0:SetCode(EFFECT_SELF_DESTROY)
	e0:SetCondition(function(e) return not Duel.IsExistingMatchingCard(s.inf,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil) end)
	c:RegisterEffect(e0)
	--Cuando un "∞" que controlas (equipado con un Monstruo de Sincronía) es elegido como objetivo de un ataque: elige 1
	--Monstruo de Sincronía equipado a él; hasta el final del Damage Step, el ATK de esta carta pasa a ser el suyo y el
	--ataque pasa a esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return d and d~=e:GetHandler() and d:IsControler(tp) and s.inf(d) and d:GetEquipGroup():IsExists(Card.IsType,1,nil,TYPE_SYNCHRO)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local d=Duel.GetAttackTarget()
		if not (c:IsRelateToEffect(e) and c:IsFaceup() and d) then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		local sc=d:GetEquipGroup():FilterSelect(tp,Card.IsType,1,1,nil,TYPE_SYNCHRO):GetFirst()
		if not sc then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(math.max(sc:GetTextAttack(),0))
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
		c:RegisterEffect(e1)
		local a=Duel.GetAttacker()
		if a and a:IsRelateToBattle() and not a:IsImmuneToEffect(e) then Duel.ChangeAttackTarget(c) end
	end)
	c:RegisterEffect(e1)
	--Una vez por turno, cuando el rival activa el efecto de un Monstruo de Efecto: puedes negar ese efecto
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_DISABLE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_CHAINING)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1)
	e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return rp==1-tp and re:IsMonsterEffect() and Duel.IsChainDisablable(ev) end)
	e2:SetOperation(function(e,tp,eg,ep,ev) Duel.NegateEffect(ev) end)
	c:RegisterEffect(e2)
end

s.listed_series={SET_MEKLORD_EMPEROR}
function s.inf(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
