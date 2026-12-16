--Alchemy Cycle (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo boca arriba en Ataque que controlas batalla: su ATK pasa a ser 0 y no puede ser destruido en esa
	--batalla; después del cálculo de daño, destiérralo y roba 1 carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_ATKCHANGE+CATEGORY_REMOVE+CATEGORY_DRAW)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp) return s.mine(tp)~=nil end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local tc=s.mine(tp)
		if chkc then return chkc==tc end
		if chk==0 then return tc and tc:IsCanBeEffectTarget(e) end
		Duel.SetTargetCard(tc)
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.mine(tp)
	local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
	if not d then return nil end
	for _,tc in ipairs({a,d}) do
		if tc:IsControler(tp) and tc:IsFaceup() and tc:IsAttackPos() then return tc end
	end
	return nil
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SET_ATTACK_FINAL)
	e1:SetValue(0)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e2:SetValue(1)
	e2:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	tc:RegisterEffect(e2)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_BATTLED)
	e3:SetCondition(function() return (Duel.GetAttacker()==tc or Duel.GetAttackTarget()==tc) and tc:IsLocation(LOCATION_MZONE) end)
	e3:SetOperation(function(e,tp)
		Duel.Hint(HINT_CARD,0,id)
		if Duel.Remove(tc,POS_FACEUP,REASON_EFFECT)>0 then Duel.Draw(tp,1,REASON_EFFECT) end
		e:Reset()
	end)
	e3:SetReset(RESET_PHASE|PHASE_END)
	Duel.RegisterEffect(e3,tp)
end
