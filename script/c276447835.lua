--Mask of Weakness (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--El monstruo atacante pierde 700 ATK hasta el final del turno; además puedes elegir el objetivo de ese ataque entre
	--tus monstruos con ATK igual o mayor que el del atacante
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local a=Duel.GetAttacker()
		if chkc then return chkc==a end
		if chk==0 then return a:IsCanBeEffectTarget(e) and a:IsFaceup() end
		Duel.SetTargetCard(a)
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetFirstTarget()
	if not (a and a:IsRelateToEffect(e) and a:IsFaceup()) then return end
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(-700)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	a:RegisterEffect(e1)
	if not a:IsControler(1-tp) or not a:IsRelateToBattle() then return end
	local d=Duel.GetAttackTarget()
	local g=Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsAttackAbove(a:GetAttack()) and tc~=d end,tp,LOCATION_MZONE,0,nil)
	if #g>0 and Duel.SelectYesNo(tp,aux.Stringid(id,0)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
		Duel.ChangeAttackTarget(g:Select(tp,1,1,nil):GetFirst())
	end
end
