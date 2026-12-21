--Speed World 2 (Free Version)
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

--inmune a los efectos de otras cartas, salvo los que ponen Contadores de Velocidad (Doom Accelerator, Acceleration Zone...):
--si no, el motor no deja que otra carta le ponga contadores
function s.immval(e,te)
	local oc=te:GetOwner()
	if oc==e:GetOwner() then return false end
	local mt=oc:GetMetatable()
	if mt and mt.counter_place_list then
		for _,ct in ipairs(mt.counter_place_list) do
			if ct==0x91 then return false end
		end
	end
	return true
end
--las dos "Speed World (Free Version)" comparten esta marca: solo una se activa al empezar el Duelo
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
	e2:SetValue(s.immval)
	c:RegisterEffect(e2)
	--No puede ser objetivo de efectos de cartas
	local e2b=Effect.CreateEffect(c)
	e2b:SetType(EFFECT_TYPE_SINGLE)
	e2b:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE)
	e2b:SetRange(LOCATION_FZONE)
	e2b:SetCode(EFFECT_CANNOT_BE_EFFECT_TARGET)
	e2b:SetValue(1)
	c:RegisterEffect(e2b)
	--Con la regla de una sola Mágica de Campo (Master Rule 1/2, GOAT): no se destruye porque el rival active otra Speed World
	local e2c=Effect.CreateEffect(c)
	e2c:SetType(EFFECT_TYPE_SINGLE)
	--(el motor apaga sus efectos mientras se resuelve la del rival; si no se destruye, se vuelven a encender)
	e2c:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_IMMEDIATELY_APPLY)
	e2c:SetRange(LOCATION_FZONE)
	e2c:SetCode(EFFECT_INDESTRUCTABLE)
	e2c:SetValue(function(e,re,r,rp)
		local fc=Duel.GetFieldCard(1-e:GetHandlerPlayer(),LOCATION_FZONE,0)
		if r&REASON_RULE~=0 and fc and fc:IsFaceup() and s.isAnySW(fc) then
			e:GetHandler():SetStatus(STATUS_EFFECT_ENABLED,true)
			return true
		end
		return false
	end)
	c:RegisterEffect(e2c)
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
	--Cuando esta carta gana Contadores de Velocidad, lo avisa a todo el campo (el aviso del motor solo lo ve esta carta);
	--así responde "Acceleration Zone (Anime)"
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e7:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e7:SetCode(EVENT_ADD_COUNTER+0x91)
	e7:SetOperation(function(e,tp,eg,ep,ev,re,r,rp)
		local c=e:GetHandler()
		if c:IsLocation(LOCATION_FZONE) then Duel.RaiseEvent(c,EVENT_CUSTOM+276448314,re,r,rp,c:GetControler(),ev) end
	end)
	c:RegisterEffect(e7)
end
--Inicio del Duelo (lo hace la primera Speed World (Free Version) que lo procese, para los 2 jugadores a la vez):
--cada jugador activa su Speed World (Free Version) de la mano o el Deck. Si los dos llevan una y son distintas,
--se juega piedra, papel o tijera: el ganador elige cuál se usa y los dos juegan con esa.
local SW1,SW2=276448299,276448300
local FLAG_DUEL=276448300
function s.isSW(c) return c:IsOriginalCode(SW1,SW2) end
--la que usará el jugador p: la de la mano antes que la del Deck; si tiene las dos versiones, él elige
function s.candidate(p)
	local g=Duel.GetMatchingGroup(s.isSW,p,LOCATION_HAND|LOCATION_DECK,0,nil)
	if #g==0 then return nil end
	local hg=g:Filter(Card.IsLocation,nil,LOCATION_HAND)
	local pool=#hg>0 and hg or g
	if pool:IsExists(Card.IsOriginalCode,1,nil,SW1) and pool:IsExists(Card.IsOriginalCode,1,nil,SW2) then
		local pick=Group.CreateGroup()
		pick:AddCard(pool:Filter(Card.IsOriginalCode,nil,SW1):GetFirst())
		pick:AddCard(pool:Filter(Card.IsOriginalCode,nil,SW2):GetFirst())
		Duel.Hint(HINT_SELECTMSG,p,HINTMSG_TOFIELD)
		return pick:Select(p,1,1,nil):GetFirst()
	end
	return pool:GetFirst()
end
--la carta del perdedor pasa a ser la versión elegida (mismo nombre, imagen y efectos); se hace antes de
--activarla, mientras sigue en la mano o el Deck (en el campo ya no la afectan efectos de otras cartas)
function s.transform(c,code)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_CHANGE_CODE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetValue(code)
	c:RegisterEffect(e1,true)
	c:ReplaceEffect(code,0)
end
--cualquier Speed World (las dos Free Version y las del anime/videojuego de EDOPro)
local ANY_SW={SW1,SW2,511600371,511600372,511600373,511600374,511001727}
function s.isAnySW(c) return c:IsCode(table.unpack(ANY_SW)) end
--coloca la Speed World en la Zona de Campo de p como si se activara, sin destruir la del rival
--(Duel.ActivateFieldSpell la destruye cuando el Duelo usa una sola Mágica de Campo: Master Rule 1/2, GOAT)
function s.place(tc,p,eg,ep,ev,re,r,rp)
	local fc=Duel.GetFieldCard(p,LOCATION_FZONE,0)
	if fc and Duel.SendtoGrave(fc,REASON_RULE)==0 then return false end
	if not Duel.MoveToField(tc,p,p,LOCATION_FZONE,POS_FACEUP,true) then return false end
	local te=tc:GetActivateEffect()
	te:UseCountLimit(p,1,true)
	local cost=te:GetCost()
	if cost then cost(te,p,eg,ep,ev,re,r,rp,1) end
	Duel.RaiseEvent(tc,4179255,te,0,p,p,Duel.GetCurrentChain())
	return true
end
function s.startop(e,tp,eg,ep,ev,re,r,rp)
	if Duel.GetFlagEffect(0,FLAG_DUEL)>0 then return end
	Duel.RegisterFlagEffect(0,FLAG_DUEL,0,0,1)
	local cand={[0]=s.candidate(0),[1]=s.candidate(1)}
	local chosen=nil
	if cand[0] and cand[1] and cand[0]:GetOriginalCode()~=cand[1]:GetOriginalCode() then
		local w=Duel.RockPaperScissors()
		local pick=Group.CreateGroup()
		pick:AddCard(cand[0])
		pick:AddCard(cand[1])
		Duel.Hint(HINT_SELECTMSG,w,HINTMSG_TOFIELD)
		chosen=pick:Select(w,1,1,nil):GetFirst():GetOriginalCode()
	end
	for p=0,1 do
		local tc=cand[p]
		if tc then
			Duel.RegisterFlagEffect(p,FLAG,0,0,1)
			if chosen and tc:GetOriginalCode()~=chosen then s.transform(tc,chosen) end
			local fromhand=tc:IsLocation(LOCATION_HAND)
			Duel.DisableShuffleCheck(true)
			local ok=s.place(tc,p,eg,ep,ev,re,r,rp)
			Duel.DisableShuffleCheck(false)
			if ok and fromhand then Duel.Draw(p,1,REASON_RULE) end
		end
	end
end
