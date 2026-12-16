--D.D. Jet Iron (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	c:EnableUnsummonable()
	--Debe ser invocado primero por "Change to Jet Iron"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(function(e,se) return se and se:GetHandler():IsCode(100000220) end)
	c:RegisterEffect(e0)
	--Su ATK es igual al ATK combinado de los monstruos ofrecidos para activar "Change to Jet Iron"
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetCondition(function(e,tp,eg,ep,ev,re) return re and re:GetHandler():IsCode(100000220) end)
	e1:SetOperation(s.atkop)
	c:RegisterEffect(e1)
	--Ofrécelo: invoca "Esper Star Sparrow", "Beast-Warrior Puma", "Phoenix Beast Gairuda" e "Ironhammer the Giant" de tu Cementerio
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_MZONE)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetCost(Cost.SelfTribute)
	e2:SetTarget(s.sptg)
	e2:SetOperation(s.spop)
	c:RegisterEffect(e2)
end
s.listed_names={100000220,80208158,16796157,43791861,79185500}
local CODES={80208158,16796157,43791861,79185500}
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(function(tc) return tc:IsReason(REASON_COST) and tc:GetReasonEffect()==re end,tp,LOCATION_GRAVE|LOCATION_REMOVED,0,nil)
	local atk=0
	for tc in g:Iter() do atk=atk+math.max(tc:GetPreviousAttackOnField(),0) end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SET_BASE_ATTACK)
	e1:SetValue(atk)
	e1:SetReset(RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD))
	c:RegisterEffect(e1)
end
function s.spfilter(c,e,tp,code)
	return c:IsCode(code) and c:IsCanBeSpecialSummoned(e,0,tp,false,false) and c:IsCanBeEffectTarget(e)
end
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return false end
	if chk==0 then
		if Duel.GetMZoneCount(tp,e:GetHandler())<4 or Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then return false end
		for _,code in ipairs(CODES) do
			if not Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_GRAVE,0,1,nil,e,tp,code) then return false end
		end
		return true
	end
	local g=Group.CreateGroup()
	for _,code in ipairs(CODES) do
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		g:Merge(Duel.SelectTarget(tp,s.spfilter,tp,LOCATION_GRAVE,0,1,1,nil,e,tp,code))
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,g,#g,0,0)
end
function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetTargetCards(e)
	if #g~=4 or Duel.GetLocationCount(tp,LOCATION_MZONE)<4 then return end
	Duel.SpecialSummon(g,0,tp,tp,false,false,POS_FACEUP)
end
