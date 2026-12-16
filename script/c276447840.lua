--All-Eyes Phantom Dragon (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Pendulum.AddProcedure(c)
	c:EnableReviveLimit()
	c:EnableUnsummonable()
	--No puede ser Invocado por Péndulo desde la mano
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(function(e,se,sp,st) return not (e:GetHandler():IsLocation(LOCATION_HAND) and (st&SUMMON_TYPE_PENDULUM)==SUMMON_TYPE_PENDULUM) end)
	c:RegisterEffect(e0)
	--Invocación especial de la mano ofreciendo todos tus monstruos, incluido 1 monstruo de Péndulo Dragón
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_SPSUMMON_PROC)
	e1:SetProperty(EFFECT_FLAG_UNCOPYABLE)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(s.spcon)
	e1:SetOperation(s.spop)
	c:RegisterEffect(e1)
	--Si su ataque es negado: el rival se salta su siguiente turno
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_ATTACK_DISABLED)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCondition(function(e) return Duel.GetAttacker()==e:GetHandler() end)
	e2:SetOperation(function(e,tp)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e1:SetCode(EFFECT_SKIP_TURN)
		e1:SetTargetRange(0,1)
		e1:SetReset(RESET_PHASE|PHASE_END|RESET_OPPO_TURN)
		Duel.RegisterEffect(e1,tp)
	end)
	c:RegisterEffect(e2)
	--Al atacar: gana 1000 ATK por cada Péndulo Dragón ofrecido para invocarlo, y el monstruo con que batalla pierde lo mismo
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_BATTLE_START)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCondition(function(e) return Duel.GetAttacker()==e:GetHandler() and e:GetHandler():GetFlagEffectLabel(id) end)
	e3:SetOperation(function(e)
		local c=e:GetHandler()
		local v=1000*(c:GetFlagEffectLabel(id) or 0)
		if v<=0 then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_UPDATE_ATTACK)
		e1:SetValue(v)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE)
		c:RegisterEffect(e1)
		local bc=c:GetBattleTarget()
		if bc and bc:IsFaceup() then
			local e2=e1:Clone()
			e2:SetValue(-v)
			bc:RegisterEffect(e2)
		end
	end)
	c:RegisterEffect(e3)
	--(Efecto Rápido) Cuando el rival activa una Magia/Trampa o su efecto: manda 1 Magia/Trampa que controles al
	--Cementerio; niega la activación y el rival coloca esa carta, que no puede activarse este turno
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,0))
	e4:SetCategory(CATEGORY_NEGATE)
	e4:SetType(EFFECT_TYPE_QUICK_O)
	e4:SetCode(EVENT_CHAINING)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
		return rp==1-tp and re:IsSpellTrapEffect() and Duel.IsChainNegatable(ev)
	end)
	e4:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.stfilter,tp,LOCATION_ONFIELD,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		Duel.SendtoGrave(Duel.SelectMatchingCard(tp,s.stfilter,tp,LOCATION_ONFIELD,0,1,1,nil),REASON_COST)
	end)
	e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
		local code=re:GetHandler():GetCode()
		Duel.SetChainLimit(function(ce) return not ce:GetHandler():IsCode(code) end)
	end)
	e4:SetOperation(function(e,tp,eg,ep,ev,re)
		local rc=re:GetHandler()
		if not Duel.NegateActivation(ev) or not rc:IsRelateToEffect(re) then return end
		if re:IsHasType(EFFECT_TYPE_ACTIVATE) and rc:IsLocation(LOCATION_SZONE) then
			rc:CancelToGrave()
			if Duel.ChangePosition(rc,POS_FACEDOWN)>0 then
				Duel.RaiseEvent(rc,EVENT_SSET,e,REASON_EFFECT,tp,tp,0)
				local e1=Effect.CreateEffect(e:GetHandler())
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetCode(EFFECT_CANNOT_TRIGGER)
				e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
				rc:RegisterEffect(e1)
			end
		end
	end)
	c:RegisterEffect(e4)
end
function s.stfilter(c)
	return c:IsSpellTrap() and c:IsAbleToGraveAsCost()
end
function s.dpfilter(c)
	return c:IsRace(RACE_DRAGON) and c:IsType(TYPE_PENDULUM)
end
function s.spcon(e,c)
	if c==nil then return true end
	local tp=c:GetControler()
	local g=Duel.GetFieldGroup(tp,LOCATION_MZONE,0)
	return #g>0 and g:IsExists(s.dpfilter,1,nil) and Duel.GetReleaseGroup(tp):FilterCount(aux.TRUE,nil)==#g
		and Duel.GetMZoneCount(tp,g)>0
end
function s.spop(e,tp,eg,ep,ev,re,r,rp,c)
	local g=Duel.GetFieldGroup(tp,LOCATION_MZONE,0)
	local ct=g:FilterCount(s.dpfilter,nil)
	Duel.Release(g,REASON_COST)
	c:RegisterFlagEffect(id,RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD),0,1,ct)
end
