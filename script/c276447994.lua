--Trick Box (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--En la Battle Phase, si un monstruo tuyo fuera a ser destruido en batalla: no se destruye, se niegan sus efectos y
	--se intercambia su control con 1 monstruo del rival
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_CONTROL+CATEGORY_DISABLE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(s.bcon)
	e1:SetTarget(s.btg)
	e1:SetOperation(s.op(true))
	c:RegisterEffect(e1)
	--Lo mismo si fuera a ser destruido por el efecto de una carta
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_CONTROL+CATEGORY_DISABLE)
	e2:SetType(EFFECT_TYPE_ACTIVATE)
	e2:SetCode(EVENT_CHAINING)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetCondition(s.econ)
	e2:SetTarget(s.etg)
	e2:SetOperation(s.op(false))
	c:RegisterEffect(e2)
end
--¿Este monstruo tuyo sería destruido en esta batalla?
function s.dies(c,bc)
	if not (c and bc) or c:IsHasEffect(EFFECT_INDESTRUCTABLE_BATTLE) then return false end
	if c==Duel.GetAttacker() then
		return bc:IsAttackPos() and bc:GetAttack()>=c:GetAttack()
	end
	if c:IsAttackPos() then return bc:GetAttack()>=c:GetAttack() end
	return bc:GetAttack()>c:GetDefense()
end
function s.bfilter(c,tp)
	return c:IsControler(tp) and c:IsRelateToBattle() and s.dies(c,c:GetBattleTarget())
end
function s.bcon(e,tp)
	if not Duel.IsBattlePhase() then return false end
	local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
	return d and (s.bfilter(a,tp) or s.bfilter(d,tp))
end
function s.swapchk(c,tp)
	return c:IsAbleToChangeControler() and Duel.IsExistingMatchingCard(Card.IsAbleToChangeControler,tp,0,LOCATION_MZONE,1,c)
end
function s.btg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
	local g=Group.CreateGroup()
	if s.bfilter(a,tp) then g:AddCard(a) end
	if d and s.bfilter(d,tp) then g:AddCard(d) end
	if chkc then return g:IsContains(chkc) end
	if chk==0 then return g:IsExists(Card.IsCanBeEffectTarget,1,nil,e) end
	local tc=g:GetFirst()
	if #g>1 then Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET) tc=g:Select(tp,1,1,nil):GetFirst() end
	Duel.SetTargetCard(tc)
end
function s.econ(e,tp,eg,ep,ev,re,r,rp)
	if not Duel.IsBattlePhase() then return false end
	local ex,tg=Duel.GetOperationInfo(ev,CATEGORY_DESTROY)
	return ex and tg and tg:IsExists(function(tc) return tc:IsControler(tp) and tc:IsLocation(LOCATION_MZONE) end,1,nil)
end
function s.etg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local _,tg=Duel.GetOperationInfo(ev,CATEGORY_DESTROY)
	local g=tg:Filter(function(tc) return tc:IsControler(tp) and tc:IsLocation(LOCATION_MZONE) end,nil)
	if chkc then return g:IsContains(chkc) end
	if chk==0 then return g:IsExists(Card.IsCanBeEffectTarget,1,nil,e) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
	local tc=g:FilterSelect(tp,Card.IsCanBeEffectTarget,1,1,nil,e):GetFirst()
	Duel.SetTargetCard(tc)
	e:SetLabelObject(re)
end
function s.op(battle)
	return function(e,tp,eg,ep,ev,re,r,rp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e) and tc:IsControler(tp)) then return end
		--No se destruye en esa batalla o por ese efecto
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		if battle then
			e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
			e1:SetValue(1)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
		else
			local de=e:GetLabelObject()
			e1:SetCode(EFFECT_INDESTRUCTABLE_EFFECT)
			e1:SetValue(function(_,te) return te==de end)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_CHAIN)
		end
		tc:RegisterEffect(e1)
		--Se niegan sus efectos
		Duel.NegateRelatedChain(tc,RESET_TURN_SET)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_SINGLE)
		e2:SetCode(EFFECT_DISABLE)
		e2:SetReset(RESET_EVENT|RESETS_STANDARD)
		tc:RegisterEffect(e2)
		local e3=e2:Clone()
		e3:SetCode(EFFECT_DISABLE_EFFECT)
		e3:SetValue(RESET_TURN_SET)
		tc:RegisterEffect(e3)
		--Intercambia su control con 1 monstruo del rival
		if not s.swapchk(tc,tp) then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_CONTROL)
		local oc=Duel.SelectMatchingCard(tp,Card.IsAbleToChangeControler,tp,0,LOCATION_MZONE,1,1,nil):GetFirst()
		if not oc then return end
		Duel.HintSelection(oc)
		if Duel.SwapControl(tc,oc) then
			local rs=RESET_EVENT|RESET_TOFIELD|RESET_TODECK|RESET_TOHAND|RESET_REMOVE|RESET_TEMP_REMOVE|RESET_TURN_SET
			tc:RegisterFlagEffect(id,rs,0,1)
			oc:RegisterFlagEffect(id,rs,0,1)
			s.register_revive(c,tp)
		end
	end
end
--Si un monstruo cuyo control se intercambió así es destruido: se invoca en el campo de su dueño
function s.register_revive(c,tp)
	if Duel.GetFlagEffect(tp,id)>0 then return end
	Duel.RegisterFlagEffect(tp,id,0,0,1)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_DESTROYED)
	e1:SetCondition(function(e,tp,eg) return eg:IsExists(Card.HasFlagEffect,1,nil,id) end)
	e1:SetOperation(function(e,tp,eg)
		local g=eg:Filter(Card.HasFlagEffect,nil,id)
		for tc in g:Iter() do
			tc:ResetFlagEffect(id)
			local p=tc:GetOwner()
			if tc:IsLocation(LOCATION_GRAVE|LOCATION_REMOVED) and Duel.GetLocationCount(p,LOCATION_MZONE,tp)>0
				and tc:IsCanBeSpecialSummoned(e,0,tp,false,false,POS_FACEUP,p) then
				Duel.Hint(HINT_CARD,0,id)
				Duel.SpecialSummon(tc,0,tp,p,false,false,POS_FACEUP)
			end
		end
	end)
	Duel.RegisterEffect(e1,tp)
end
