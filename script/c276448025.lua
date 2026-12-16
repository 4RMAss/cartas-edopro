--Time Stream (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Fósiles de cada familia: {Cenozoico (Nivel 4), Mesozoico (Nivel 6), Paleozoico (Nivel 8)}
local LADDER={{86520461,59531356,96897184},{10040267,83656563,57157964},{12015000,0,21225115}}
function s.initial_effect(c)
	--Paga la mitad de tus LP y elige 1 Fusión "Cenozoico" o "Mesozoico" que controles: devuélvela al Deck Extra e invoca
	--1 Fusión de la siguiente era de su misma familia, ignorando sus condiciones (se trata como Invocación por Fusión)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_TOEXTRA+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCost(Cost.PayLP(1/2))
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
s.listed_names={86520461,59531356,96897184,10040267,83656563,57157964,12015000,21225115}
function s.nextcode(c)
	for _,l in ipairs(LADDER) do
		for i=1,2 do
			if l[i]~=0 and l[i+1]~=0 and c:IsCode(l[i]) then return l[i+1] end
		end
	end
	return 0
end
function s.spfilter(c,e,tp,code,mc)
	return c:IsCode(code) and c:IsType(TYPE_FUSION) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_FUSION,tp,true,false)
		and Duel.GetLocationCountFromEx(tp,tp,mc,c)>0
end
function s.tgfilter(c,e,tp)
	local code=s.nextcode(c)
	return c:IsFaceup() and c:IsType(TYPE_FUSION) and code~=0 and c:IsAbleToExtra()
		and Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_EXTRA,0,1,nil,e,tp,code,c)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.tgfilter(chkc,e,tp) end
	if chk==0 then return Duel.IsExistingTarget(s.tgfilter,tp,LOCATION_MZONE,0,1,nil,e,tp) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
	local g=Duel.SelectTarget(tp,s.tgfilter,tp,LOCATION_MZONE,0,1,1,nil,e,tp)
	Duel.SetOperationInfo(0,CATEGORY_TOEXTRA,g,1,0,0)
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if not (tc and tc:IsRelateToEffect(e)) then return end
	local code=s.nextcode(tc)
	if code==0 or Duel.SendtoDeck(tc,nil,SEQ_DECKSHUFFLE,REASON_EFFECT)==0 or not tc:IsLocation(LOCATION_EXTRA) then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local sc=Duel.SelectMatchingCard(tp,s.spfilter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp,code,nil):GetFirst()
	if not sc then return end
	sc:SetMaterial(nil)
	if Duel.SpecialSummon(sc,SUMMON_TYPE_FUSION,tp,tp,true,false,POS_FACEUP)>0 then sc:CompleteProcedure() end
end
