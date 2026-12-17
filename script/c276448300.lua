--Speed World 2 (Custom)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
s.counter_place_list={0x91}
s.listed_series={0x500}
--"Speed Spell" (Anime) del juego base y del servidor que no tienen el código de arquetipo 0x500
s.extra_sp={[513000145]=true,[513000146]=true,[513000147]=true,[513000148]=true,[513000149]=true,[513000150]=true,[513000152]=true,
	[513000153]=true,[513000154]=true,[513000155]=true,[513000156]=true,[513000157]=true,[513000158]=true,[513000159]=true,[276448180]=true}
function s.initial_effect(c)
	s.common(c)
	--Quitar 4, 7 o 10 de tus Contadores de Velocidad y revelar 1 "Speed Spell" de tu mano
	local e6=Effect.CreateEffect(c)
	e6:SetType(EFFECT_TYPE_IGNITION)
	e6:SetRange(LOCATION_FZONE)
	e6:SetCost(s.cost)
	e6:SetTarget(s.target)
	e6:SetOperation(s.operation)
	c:RegisterEffect(e6)
end
function s.spfilter(c)
	return c:IsSpell() and (c:IsSetCard(0x500) or s.extra_sp[c:GetCode()] or s.extra_sp[c:GetOriginalCode()])
end
--cantidades que se pueden quitar ahora
function s.options(e,tp)
	local c=e:GetHandler()
	local t={}
	if c:IsCanRemoveCounter(tp,0x91,4,REASON_COST) then table.insert(t,4) end
	if c:IsCanRemoveCounter(tp,0x91,7,REASON_COST) and Duel.IsPlayerCanDraw(tp,1) then table.insert(t,7) end
	if c:IsCanRemoveCounter(tp,0x91,10,REASON_COST) and Duel.IsExistingMatchingCard(aux.TRUE,tp,LOCATION_ONFIELD,LOCATION_ONFIELD,1,c) then table.insert(t,10) end
	return t
end
function s.cost(e,tp,eg,ep,ev,re,r,rp,chk)
	local opts=s.options(e,tp)
	if chk==0 then return #opts>0 and Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_HAND,0,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_CONFIRM)
	local g=Duel.SelectMatchingCard(tp,s.spfilter,tp,LOCATION_HAND,0,1,1,nil)
	Duel.ConfirmCards(1-tp,g)
	Duel.ShuffleHand(tp)
	local ct=opts[1]
	if #opts>1 then ct=Duel.AnnounceNumber(tp,table.unpack(opts)) end
	e:GetHandler():RemoveCounter(tp,0x91,ct,REASON_COST)
	e:SetLabel(ct)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	local ct=e:GetLabel()
	if ct==4 then
		e:SetCategory(CATEGORY_DAMAGE)
		Duel.SetTargetPlayer(1-tp)
		Duel.SetTargetParam(800)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,800)
	elseif ct==7 then
		e:SetCategory(CATEGORY_DRAW)
		Duel.SetTargetPlayer(tp)
		Duel.SetTargetParam(1)
		Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,1)
	else
		e:SetCategory(CATEGORY_DESTROY)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,nil,1,PLAYER_ALL,LOCATION_ONFIELD)
	end
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local ct=e:GetLabel()
	if ct==4 then
		local p,d=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER,CHAININFO_TARGET_PARAM)
		Duel.Damage(p,d,REASON_EFFECT)
	elseif ct==7 then
		local p,d=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER,CHAININFO_TARGET_PARAM)
		Duel.Draw(p,d,REASON_EFFECT)
	else
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		local g=Duel.SelectMatchingCard(tp,aux.TRUE,tp,LOCATION_ONFIELD,LOCATION_ONFIELD,1,1,e:GetHandler())
		if #g>0 then
			Duel.HintSelection(g)
			Duel.Destroy(g,REASON_EFFECT)
		end
	end
end

--las dos "Speed World (Custom)" comparten esta marca: solo una se activa al empezar el Duelo
local FLAG=276448299
function s.common(c)
	c:EnableCounterPermit(0x91)
	c:SetCounterLimit(0x91,12)
	--Activar (por si se roba otra copia; no se puede, porque ya hay una activa)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e1)
	--Al empezar el Duelo: se activa desde el Deck o la mano; si estaba en la mano, robas 1 carta en su lugar
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e0:SetProperty(EFFECT_FLAG_UNCOPYABLE+EFFECT_FLAG_CANNOT_DISABLE)
	e0:SetCode(EVENT_STARTUP)
	e0:SetRange(LOCATION_DECK|LOCATION_HAND)
	e0:SetCountLimit(1)
	e0:SetOperation(s.startop)
	c:RegisterEffect(e0)
	--No es afectada por los efectos de otras cartas
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetRange(LOCATION_FZONE)
	e2:SetCode(EFFECT_IMMUNE_EFFECT)
	e2:SetValue(function(e,te) return te:GetOwner()~=e:GetOwner() end)
	c:RegisterEffect(e2)
	--Su controlador no puede activar ni colocar otras Mágicas de Campo (el rival sí)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e3:SetCode(EFFECT_CANNOT_ACTIVATE)
	e3:SetRange(LOCATION_FZONE)
	e3:SetTargetRange(1,0)
	e3:SetValue(function(e,re,tp) return re:IsHasType(EFFECT_TYPE_ACTIVATE) and re:IsActiveType(TYPE_FIELD) end)
	c:RegisterEffect(e3)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD)
	e4:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e4:SetCode(EFFECT_CANNOT_SSET)
	e4:SetRange(LOCATION_FZONE)
	e4:SetTargetRange(1,0)
	e4:SetTarget(function(e,tc) return tc:IsType(TYPE_FIELD) end)
	c:RegisterEffect(e4)
	--En cada Standby Phase: 1 Contador de Velocidad (máx. 12)
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetRange(LOCATION_FZONE)
	e5:SetCode(EVENT_PHASE_START+PHASE_STANDBY)
	e5:SetCountLimit(1)
	e5:SetCondition(function(e,tp) return not Duel.IsPlayerAffectedByEffect(tp,100100090) end)
	e5:SetOperation(function(e) e:GetHandler():AddCounter(0x91,1) end)
	c:RegisterEffect(e5)
end
function s.startop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local p=c:GetControler()
	if Duel.GetFlagEffect(p,FLAG)>0 or not c:IsLocation(LOCATION_DECK|LOCATION_HAND) then return end
	Duel.RegisterFlagEffect(p,FLAG,0,0,1)
	local fromhand=c:IsLocation(LOCATION_HAND)
	Duel.DisableShuffleCheck(true)
	local ok=Duel.ActivateFieldSpell(c,e,p,eg,ep,ev,re,r,rp)
	Duel.DisableShuffleCheck(false)
	if ok and fromhand then Duel.Draw(p,1,REASON_RULE) end
end
