--Script: 4RMAss · Anime Server by 4RMAss
--キューピッド・キス
--equipo con el patron clasico oficial (inline, sin depender de proc_equip)
local function LocalEquipProc(c,p,f,eqlimit,cost,tg,op,con,prop)
	local function eqfilter(tc,e,tp,player)
		return tc:IsFaceup() and (player==nil or tc:IsControler(player))
			and (not f or f(tc,e,tp))
	end
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	if not EFFECT_FLAG_CONTINUOUS_TARGET then EFFECT_FLAG_CONTINUOUS_TARGET=0 end
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET+EFFECT_FLAG_CONTINUOUS_TARGET+(prop or 0))
	if con then e1:SetCondition(con) end
	if cost then e1:SetCost(cost) end
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local player=nil
		if p==0 then player=tp elseif p==1 then player=1-tp end
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and eqfilter(chkc,e,tp,player) end
		if chk==0 then
			return Duel.IsExistingTarget(function(tc) return eqfilter(tc,e,tp,player) end,
				tp,LOCATION_MZONE,LOCATION_MZONE,1,nil)
		end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
		local g=Duel.SelectTarget(tp,function(tc) return eqfilter(tc,e,tp,player) end,
			tp,LOCATION_MZONE,LOCATION_MZONE,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_EQUIP,e:GetHandler(),1,0,0)
		if tg then tg(e,tp,eg,ep,ev,re,r,rp,g and g:GetFirst()) end
	end)
	e1:SetOperation(function(e,tp,eg,ep,ev,re,r,rp)
		local ec=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if ec:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e) and tc:IsFaceup() then
			Duel.Equip(tp,ec,tc)
		end
		if op then op(e,tp,eg,ep,ev,re,r,rp) end
	end)
	c:RegisterEffect(e1)
	--limite de equipo
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_EQUIP_LIMIT)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	if eqlimit~=nil then
		e2:SetValue(eqlimit)
	elseif f then
		e2:SetValue(function(e,tc) return f(tc,e,e:GetHandlerPlayer()) end)
	else
		e2:SetValue(1)
	end
	c:RegisterEffect(e2)
	return e1
end
function c598.initial_effect(c)
	LocalEquipProc(c)
	--Si el monstruo equipado combate contra un monstruo del rival con Contador de Doncella y recibes daño de batalla de ese combate,
	--toma el control de ese monstruo al final del Damage Step
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetRange(LOCATION_SZONE)
	e1:SetCode(EVENT_BATTLE_DAMAGE)
	e1:SetOperation(c598.regop)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(598,0))
	e2:SetCategory(CATEGORY_CONTROL)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
	e2:SetProperty(EFFECT_FLAG_DAMAGE_STEP)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCode(EVENT_DAMAGE_STEP_END)
	e2:SetCondition(c598.ctcon)
	e2:SetTarget(c598.cttg)
	e2:SetOperation(c598.ctop)
	c:RegisterEffect(e2)
end
c598.counter_list={0x1090}
--el monstruo del rival con el que combatió el equipado (nil si no corresponde)
function c598.rival(e,tp)
	local eq=e:GetHandler():GetEquipTarget()
	if not eq or not eq:IsRelateToBattle() then return nil end
	local bc=eq:GetBattleTarget()
	if bc and bc:IsControler(1-tp) then return bc end
	return nil
end
--al recibir tú el daño de batalla: marca al monstruo del rival si tenía Contador de Doncella
function c598.regop(e,tp,eg,ep,ev,re,r,rp)
	if ep~=tp then return end
	local bc=c598.rival(e,tp)
	if bc and bc:GetCounter(0x1090)>0 then
		bc:RegisterFlagEffect(598,RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_DAMAGE,0,1)
	end
end
function c598.ctcon(e,tp,eg,ep,ev,re,r,rp)
	local bc=c598.rival(e,tp)
	return bc and bc:GetFlagEffect(598)>0
end
function c598.cttg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	local bc=c598.rival(e,tp)
	Duel.SetTargetCard(bc)
	Duel.SetOperationInfo(0,CATEGORY_CONTROL,bc,1,0,0)
end
function c598.ctop(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if tc and tc:IsRelateToEffect(e) and tc:IsControler(1-tp) then
		Duel.GetControl(tc,tp)
	end
end
