--Happy Marriage (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Texto del anime: solo se activa si controlas boca arriba un monstruo cuyo control tomaste del rival;
--el monstruo equipado gana ATK igual al ATK de ese monstruo.
function s.initial_effect(c)
	--Activar (Mágica de Equipo)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET+EFFECT_FLAG_CONTINUOUS_TARGET)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_EQUIP_LIMIT)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetValue(1)
	c:RegisterEffect(e2)
	--El monstruo equipado gana ATK igual al ATK de ese monstruo
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_EQUIP)
	e3:SetCode(EFFECT_UPDATE_ATTACK)
	e3:SetValue(s.atkval)
	c:RegisterEffect(e3)
end
--monstruo boca arriba que controlas y que es del rival (le tomaste el control)
function s.stolen(c,tp)
	return c:IsFaceup() and c:IsControler(tp) and c:GetOwner()==1-tp
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsExistingMatchingCard(s.stolen,tp,LOCATION_MZONE,0,1,nil,tp)
end
--a quién equipar: cualquier monstruo boca arriba, siempre que haya otro monstruo tomado del rival
function s.eqfilter(c,tp)
	return c:IsFaceup() and Duel.IsExistingMatchingCard(s.stolen,tp,LOCATION_MZONE,0,1,c,tp)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and s.eqfilter(chkc,tp) end
	if chk==0 then return Duel.IsExistingTarget(s.eqfilter,tp,LOCATION_MZONE,LOCATION_MZONE,1,nil,tp) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
	Duel.SelectTarget(tp,s.eqfilter,tp,LOCATION_MZONE,LOCATION_MZONE,1,1,nil,tp)
	Duel.SetOperationInfo(0,CATEGORY_EQUIP,e:GetHandler(),1,0,0)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if not (c:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
	Duel.Equip(tp,c,tc)
	--elige «ese monstruo» (el que le tomaste al rival); deja de contar si sale del campo o vuelve con el rival
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local sc=Duel.SelectMatchingCard(tp,s.stolen,tp,LOCATION_MZONE,0,1,1,tc,tp):GetFirst()
	if sc then
		Duel.HintSelection(sc)
		sc:RegisterFlagEffect(id,RESET_EVENT+RESETS_STANDARD+RESET_CONTROL,0,1,c:GetFieldID())
	end
end
local calc=false
function s.atkval(e,ec)
	if calc then return 0 end
	local h=e:GetHandler()
	local fid=h:GetFieldID()
	local tp=h:GetControler()
	for sc in Duel.GetMatchingGroup(s.stolen,tp,LOCATION_MZONE,0,ec,tp):Iter() do
		for _,lab in ipairs({sc:GetFlagEffectLabel(id)}) do
			if lab==fid then
				calc=true
				local v=sc:GetAttack()
				calc=false
				return v
			end
		end
	end
	return 0
end
