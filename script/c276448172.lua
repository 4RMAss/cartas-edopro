--Doppelwarrior (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando monstruos son invocados de Modo Especial desde tu Cementerio (excepto en el Damage Step): puedes invocar esta carta de tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,tp,eg)
		return eg:IsExists(function(tc) return tc:IsPreviousLocation(LOCATION_GRAVE) and tc:IsPreviousControler(tp) end,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and c:IsCanBeSpecialSummoned(e,0,tp,false,false) end
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		if c:IsRelateToEffect(e) then Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP) end
	end)
	c:RegisterEffect(e1)
	--Si es mandado al Cementerio como Material de Sincronía: invoca hasta 2 "Doppel Tokens" (Guerrero/OSCURIDAD/Nivel 1/ATK 400/DEF 400)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_TOKEN)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e2:SetCode(EVENT_BE_MATERIAL)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetCondition(function(e,tp,eg,ep,ev,re,r) return r==REASON_SYNCHRO and e:GetHandler():IsLocation(LOCATION_GRAVE) end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_TOKEN,nil,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,0) end)
	e2:SetOperation(function(e,tp)
		local ct=math.min(2,Duel.GetLocationCount(tp,LOCATION_MZONE))
		if ct<=0 or not Duel.IsPlayerCanSpecialSummonMonster(tp,53855410,0,TYPES_TOKEN,400,400,1,RACE_WARRIOR,ATTRIBUTE_DARK) then return end
		if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ct=1 end
		if ct>1 then ct=Duel.AnnounceNumberRange(tp,1,ct) end
		for i=1,ct do Duel.SpecialSummonStep(Duel.CreateToken(tp,53855410),0,tp,tp,false,false,POS_FACEUP) end
		Duel.SpecialSummonComplete()
	end)
	c:RegisterEffect(e2)
end
s.listed_names={53855410}
