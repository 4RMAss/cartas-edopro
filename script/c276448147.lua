--Granel Attack 3 (Anime)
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
	--Una vez por turno, si un "∞" que controlas destruye en batalla un Monstruo de Sincronía del rival: puedes equipárselo
	--a 1 "∞" boca arriba que controles
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BATTLE_DESTROYING)
	e1:SetRange(LOCATION_MZONE)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCountLimit(1)
	e1:SetCondition(function(e,tp,eg)
		local a=eg:GetFirst()
		local bc=a:GetBattleTarget()
		return a:IsControler(tp) and s.inf(a) and bc and bc:IsType(TYPE_SYNCHRO) and bc:IsPreviousControler(1-tp)
			and bc:IsLocation(LOCATION_GRAVE|LOCATION_REMOVED|LOCATION_EXTRA)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local bc=eg:GetFirst():GetBattleTarget()
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_SZONE)>0 and Duel.IsExistingMatchingCard(s.inf,tp,LOCATION_MZONE,0,1,nil) end
		Duel.SetTargetCard(bc)
		Duel.SetOperationInfo(0,CATEGORY_EQUIP,bc,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local bc=Duel.GetFirstTarget()
		if not (bc and bc:IsRelateToEffect(e)) or Duel.GetLocationCount(tp,LOCATION_SZONE)<=0 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
		local ec=Duel.SelectMatchingCard(tp,s.inf,tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
		if not ec or not Duel.Equip(tp,bc,ec,false) then return end
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetProperty(EFFECT_FLAG_OWNER_RELATE)
		e1:SetCode(EFFECT_EQUIP_LIMIT)
		e1:SetLabelObject(ec)
		e1:SetValue(function(e,tc) return tc==e:GetLabelObject() end)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		bc:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
	--Solo en tu Battle Phase: 1 Monstruo de Sincronía equipado a un "∞" tuyo ataca a un monstruo del rival y se pasa al
	--cálculo de daño; contra un monstruo en Defensa inflige daño de penetración
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_MZONE)
	e2:SetHintTiming(TIMING_BATTLE_PHASE)
	e2:SetCondition(function(e,tp) return Duel.IsTurnPlayer(tp) and Duel.IsBattlePhase() and not Duel.IsDamageStep() and Duel.GetCurrentChain()==0 end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.eqsync,tp,LOCATION_SZONE,0,1,nil) and Duel.IsExistingMatchingCard(nil,tp,0,LOCATION_MZONE,1,nil) end
	end)
	e2:SetOperation(s.attackop)
	c:RegisterEffect(e2)
end

s.listed_series={SET_MEKLORD_EMPEROR}
function s.inf(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
function s.eqsync(c)
	local ec=c:GetEquipTarget()
	return c:IsType(TYPE_SYNCHRO) and ec and s.inf(ec) and not c:HasFlagEffect(id)
end
function s.attackop(e,tp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local sc=Duel.SelectMatchingCard(tp,s.eqsync,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
	if not sc then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
	local tc=Duel.SelectMatchingCard(tp,nil,tp,0,LOCATION_MZONE,1,1,nil):GetFirst()
	if not tc then return end
	sc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
	Duel.HintSelection(Group.FromCards(sc,tc))
	if tc:IsFacedown() then Duel.ChangePosition(tc,POS_FACEUP_DEFENSE) end
	local atk=math.max(sc:GetTextAttack(),0)
	if tc:IsAttackPos() then
		local tatk=tc:GetAttack()
		if atk>tatk then
			Duel.Destroy(tc,REASON_BATTLE)
			Duel.Damage(1-tp,atk-tatk,REASON_BATTLE)
		elseif atk<tatk then
			Duel.Damage(tp,tatk-atk,REASON_BATTLE)
		elseif atk>0 then
			Duel.Destroy(tc,REASON_BATTLE)
		end
	else
		local def=tc:GetDefense()
		if atk>def then
			Duel.Destroy(tc,REASON_BATTLE)
			Duel.Damage(1-tp,atk-def,REASON_BATTLE)
		elseif atk<def then
			Duel.Damage(tp,def-atk,REASON_BATTLE)
		end
	end
end
