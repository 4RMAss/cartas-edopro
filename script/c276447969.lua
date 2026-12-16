--Crystal Beast Amber Mammoth (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si es destruido, se coloca boca arriba en tu Zona de Magias y Trampas como Magia Continua en vez de ir al Cementerio
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetCode(EFFECT_TO_GRAVE_REDIRECT_CB)
	e0:SetProperty(EFFECT_FLAG_UNCOPYABLE)
	e0:SetCondition(function(e) local c=e:GetHandler() return c:IsFaceup() and c:IsLocation(LOCATION_MZONE) and c:IsReason(REASON_DESTROY) end)
	e0:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local e1=Effect.CreateEffect(c)
		e1:SetCode(EFFECT_CHANGE_TYPE)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD&~RESET_TURN_SET)
		e1:SetValue(TYPE_SPELL|TYPE_CONTINUOUS)
		c:RegisterEffect(e1)
		Duel.RaiseEvent(c,EVENT_CUSTOM+CARD_CRYSTAL_TREE,e,0,tp,0,0)
	end)
	c:RegisterEffect(e0)
	--Cuando un "Crystal Beast" boca arriba que controlas es elegido como objetivo de un ataque: puedes cambiar el objetivo a
	--esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,1))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return d and d~=e:GetHandler() and d:IsControler(tp) and d:IsFaceup() and d:IsSetCard(SET_CRYSTAL_BEAST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetAttacker():CanAttack() and not Duel.GetAttacker():IsImmuneToEffect(e) end
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		if c:IsRelateToEffect(e) and c:IsFaceup() then Duel.ChangeAttackTarget(c) end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_CRYSTAL_BEAST}
