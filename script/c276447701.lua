--Tomato Paradise (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Cuando un jugador Invoca un monstruo Planta (salvo por este efecto): ese jugador puede invocar 1 "Tomato Token"
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_TOKEN)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_SUMMON_SUCCESS)
	e1:SetRange(LOCATION_FZONE)
	e1:SetProperty(EFFECT_FLAG_DELAY+EFFECT_FLAG_BOTH_SIDE)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EVENT_SPSUMMON_SUCCESS)
	c:RegisterEffect(e2)
	local e3=e1:Clone()
	e3:SetCode(EVENT_FLIP_SUMMON_SUCCESS)
	c:RegisterEffect(e3)
end
local TOKEN=511000104
function s.cfilter(c)
	return c:IsFaceup() and c:IsRace(RACE_PLANT)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(s.cfilter,1,nil) and not (re and re:GetHandler()==e:GetHandler())
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	local tg=eg:Filter(s.cfilter,nil)
	local b1=tg:IsExists(Card.IsSummonPlayer,1,nil,tp)
	local b2=tg:IsExists(Card.IsSummonPlayer,1,nil,1-tp)
	local p=(b1 and b2) and PLAYER_ALL or (b1 and tp or 1-tp)
	if chk==0 then return (b1 or b2) and (p==PLAYER_ALL or Duel.GetLocationCount(p,LOCATION_MZONE)>0) end
	Duel.SetTargetPlayer(p)
	Duel.SetOperationInfo(0,CATEGORY_TOKEN,nil,1,0,0)
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,p,0)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	if not e:GetHandler():IsRelateToEffect(e) then return end
	local p=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER)
	local ps=(p==PLAYER_ALL) and {tp,1-tp} or {p}
	for _,q in ipairs(ps) do
		if Duel.GetLocationCount(q,LOCATION_MZONE)>0
			and Duel.IsPlayerCanSpecialSummonMonster(q,TOKEN,0,TYPES_TOKEN,0,0,1,RACE_PLANT,ATTRIBUTE_EARTH) then
			Duel.SpecialSummonStep(Duel.CreateToken(q,TOKEN),0,q,q,false,false,POS_FACEUP)
		end
	end
	Duel.SpecialSummonComplete()
end
