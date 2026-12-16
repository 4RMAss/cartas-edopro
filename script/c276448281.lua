--Wisel Guard 3 (Anime)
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
	--Cuando otro monstruo que controlas es elegido como objetivo de un ataque: puedes cambiar el objetivo a esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,1))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return d and d~=e:GetHandler() and d:IsControler(tp) and Duel.GetAttacker():IsControler(1-tp)
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		local a=Duel.GetAttacker()
		if c:IsRelateToEffect(e) and c:IsFaceup() and a and a:IsRelateToBattle() and not a:IsImmuneToEffect(e) then
			Duel.ChangeAttackTarget(c)
		end
	end)
	c:RegisterEffect(e1)
	--Una vez por turno, no puede ser destruido en batalla
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCode(EFFECT_INDESTRUCTABLE_COUNT)
	e2:SetCountLimit(1)
	e2:SetValue(function(e,re,r) return (r&REASON_BATTLE)~=0 end)
	c:RegisterEffect(e2)
end

s.listed_series={SET_MEKLORD_EMPEROR}
function s.inf(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
