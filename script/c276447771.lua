--Temple of the Kings (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--El rival solo puede colocar 1 Magia y 1 Trampa por turno
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_SSET)
	e1:SetRange(LOCATION_FZONE)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e1:SetTargetRange(0,1)
	e1:SetTarget(function(e,tc)
		local p=1-e:GetHandlerPlayer()
		return (tc:IsSpell() and Duel.GetFlagEffect(p,id)>0) or (tc:IsTrap() and Duel.GetFlagEffect(p,id+1)>0)
	end)
	c:RegisterEffect(e1)
	local e1b=Effect.CreateEffect(c)
	e1b:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1b:SetCode(EVENT_SSET)
	e1b:SetRange(LOCATION_FZONE)
	e1b:SetOperation(function(e,tp,eg)
		for tc in eg:Iter() do
			local p=tc:GetControler()
			if p~=tp then
				Duel.RegisterFlagEffect(p,tc:IsSpell() and id or id+1,RESET_PHASE|PHASE_END,0,1)
			end
		end
	end)
	c:RegisterEffect(e1b)
	--En tu Main Phase: destierra boca abajo 1 Bestia Divina de tu mano (solo 1 a la vez)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_REMOVE)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_FZONE)
	e2:SetCondition(function(e) return s.sealed(e)==nil end)
	e2:SetTarget(s.rmtg)
	e2:SetOperation(s.rmop)
	c:RegisterEffect(e2)
	--Mientras haya una carta desterrada así: no te afectan los ataques ni las Magias del rival
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e3:SetRange(LOCATION_FZONE)
	e3:SetTargetRange(LOCATION_MZONE,0)
	e3:SetCondition(function(e) return s.sealed(e)~=nil end)
	e3:SetValue(1)
	c:RegisterEffect(e3)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD)
	e4:SetCode(EFFECT_AVOID_BATTLE_DAMAGE)
	e4:SetRange(LOCATION_FZONE)
	e4:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e4:SetTargetRange(1,0)
	e4:SetCondition(function(e) return s.sealed(e)~=nil end)
	e4:SetValue(1)
	c:RegisterEffect(e4)
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD)
	e5:SetCode(EFFECT_IMMUNE_EFFECT)
	e5:SetRange(LOCATION_FZONE)
	e5:SetTargetRange(LOCATION_ONFIELD,0)
	e5:SetCondition(function(e) return s.sealed(e)~=nil end)
	e5:SetValue(function(e,te) return te:IsSpellEffect() and te:GetOwnerPlayer()~=e:GetHandlerPlayer() end)
	c:RegisterEffect(e5)
	--En tu Main Phase: paga la mitad de tus LP; Invoca de Modo Normal el monstruo desterrado así, si se puede
	local e6=Effect.CreateEffect(c)
	e6:SetDescription(aux.Stringid(id,1))
	e6:SetCategory(CATEGORY_SUMMON)
	e6:SetType(EFFECT_TYPE_IGNITION)
	e6:SetRange(LOCATION_FZONE)
	e6:SetCondition(function(e) return s.sealed(e)~=nil end)
	e6:SetCost(Cost.PayLP(1/2))
	e6:SetOperation(s.sumop)
	c:RegisterEffect(e6)
	--Si deja el campo con un monstruo todavía sellado, pierdes el Duelo
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e7:SetCode(EVENT_LEAVE_FIELD)
	e7:SetOperation(function(e)
		if s.sealed(e) then Duel.Win(1-e:GetHandler():GetPreviousControler(),0x60) end
	end)
	c:RegisterEffect(e7)
end
function s.sealed(e)
	local c=e:GetHandler()
	return Duel.GetMatchingGroup(function(tc) return tc:HasFlagEffect(id) and tc:GetFlagEffectLabel(id)==c:GetFieldID() end,
		0,LOCATION_REMOVED,LOCATION_REMOVED,nil):GetFirst()
end
function s.dfilter(c)
	return c:IsRace(RACE_DIVINE) and c:IsAbleToRemove(c:GetControler(),POS_FACEDOWN)
end
function s.rmtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.dfilter,tp,LOCATION_HAND,0,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,nil,1,tp,LOCATION_HAND)
end
function s.rmop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) or s.sealed(e) then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	local tc=Duel.SelectMatchingCard(tp,s.dfilter,tp,LOCATION_HAND,0,1,1,nil):GetFirst()
	if tc and Duel.Remove(tc,POS_FACEDOWN,REASON_EFFECT)>0 then
		tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1,c:GetFieldID())
	end
end
function s.sumop(e,tp,eg,ep,ev,re,r,rp)
	local tc=s.sealed(e)
	if not tc then return end
	Duel.SendtoHand(tc,nil,REASON_EFFECT)
	if tc:IsLocation(LOCATION_HAND) then
		Duel.ConfirmCards(1-tp,tc)
		if tc:IsSummonable(true,nil) then Duel.Summon(tp,tc,true,nil) end
	end
end
