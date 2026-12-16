--Mystical Beast of Serket (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--Se Invoca por Ritual con "Seal of Serket" o "Cup of Sealed Soul"
	--No puede atacar el turno en que es Invocado por Ritual
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetCondition(function(e) return e:GetHandler():IsSummonType(SUMMON_TYPE_RITUAL) end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_CANNOT_ATTACK)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
		c:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
	--Cada vez que destruye en batalla un monstruo del rival: gana la mitad del ATK que ese monstruo tenía en el campo
	local e2=Effect.CreateEffect(c)
	e2:SetCategory(CATEGORY_ATKCHANGE)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e2:SetCode(EVENT_BATTLE_DESTROYING)
	e2:SetCondition(aux.bdocon)
	e2:SetOperation(s.atkop)
	c:RegisterEffect(e2)
	--Puede contar como tantos Sacrificios como monstruos haya destruido en batalla
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_DOUBLE_TRIBUTE)
	e3:SetCondition(function(e) return e:GetHandler():GetFlagEffect(id)>=2 end)
	e3:SetValue(1)
	c:RegisterEffect(e3)
	local e4=e3:Clone()
	e4:SetCode(EFFECT_TRIPLE_TRIBUTE)
	e4:SetCondition(function(e) return e:GetHandler():GetFlagEffect(id)>=3 end)
	c:RegisterEffect(e4)
end
s.listed_names={511001305,511001306}
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local bc=c:GetBattleTarget()
	c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
	if not (bc and c:IsRelateToBattle() and c:IsFaceup()) then return end
	local v=math.max(bc:GetPreviousAttackOnField(),0)//2
	if v<=0 then return end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(v)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD_DISABLE)
	c:RegisterEffect(e1)
end
