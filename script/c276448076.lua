--Twin Photon Lizard (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--"Photon Lizard" + "Photon Lizard"
	Fusion.AddProcMixN(c,true,true,38973775,2)
	--Ofrece esta carta: invoca desde tu Cementerio los dos materiales usados para su Invocación por Fusión
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCost(Cost.SelfTribute)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
s.listed_names={38973775}
function s.mgfilter(c,e,tp,fc)
	return c:IsControler(tp) and c:IsLocation(LOCATION_GRAVE)
		and (c:GetReason()&(REASON_FUSION|REASON_MATERIAL))==(REASON_FUSION|REASON_MATERIAL) and c:GetReasonCard()==fc
		and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	local g=c:GetMaterial()
	if chk==0 then
		local ct=#g
		local ft=Duel.GetLocationCount(tp,LOCATION_MZONE)
		if c:GetSequence()<5 then ft=ft+1 end
		return ct==2 and ft>=ct and not Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT)
			and c:IsSummonType(SUMMON_TYPE_FUSION) and g:FilterCount(s.mgfilter,nil,e,tp,c)==ct
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,g,#g,0,0)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then return end
	local c=e:GetHandler()
	local g=c:GetMaterial()
	if #g>0 and Duel.GetLocationCount(tp,LOCATION_MZONE)>=#g and g:FilterCount(s.mgfilter,nil,e,tp,c)==#g then
		Duel.SpecialSummon(g,0,tp,tp,false,false,POS_FACEUP)
	end
end
