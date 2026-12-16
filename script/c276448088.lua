--Gorgonic Gargoyle (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Monstruos "Gorgonic"
local GORGONIC={37168514,37984162,64379261,84401683,90764875}
function s.initial_effect(c)
	--Cuando un monstruo "Gorgonic" es Invocado de Modo Normal: puedes invocar esta carta de tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_SUMMON_SUCCESS)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,tp,eg)
		local tc=eg:GetFirst()
		return tc:IsControler(tp) and tc:IsCode(table.unpack(GORGONIC))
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
end
s.listed_names={37168514,37984162,64379261,84401683,90764875}
