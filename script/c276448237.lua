--Contaminated Earth (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Solo si este turno se destruyeron y mandaron al Cementerio 2 o más monstruos, incluyendo uno de Nivel 8 o más que
	--controlabas: invoca 1 "Earthbound Immortal" de tu mano, Deck o Cementerio; este turno no puede atacar ni activar sus efectos
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCondition(function(e,tp) return (s.count or 0)>=2 and s.big and s.big[tp] end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsExistingMatchingCard(s.filter,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,nil,e,tp) end
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE)
	end)
	e1:SetOperation(function(e,tp)
		if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local tc=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.filter),tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,1,nil,e,tp):GetFirst()
		if tc and Duel.SpecialSummonStep(tc,0,tp,tp,false,false,POS_FACEUP) then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_CANNOT_ATTACK)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			tc:RegisterEffect(e1)
			local e2=e1:Clone()
			e2:SetCode(EFFECT_CANNOT_TRIGGER)
			tc:RegisterEffect(e2)
		end
		Duel.SpecialSummonComplete()
	end)
	c:RegisterEffect(e1)
	aux.GlobalCheck(s,function()
		s.count=0
		s.big={[0]=false,[1]=false}
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_TO_GRAVE)
		ge1:SetOperation(function(e,tp,eg)
			for tc in eg:Iter() do
				if tc:IsReason(REASON_DESTROY) and tc:IsMonster() then
					s.count=s.count+1
					if tc:IsPreviousLocation(LOCATION_MZONE) and tc:GetPreviousLevelOnField()>=8 then s.big[tc:GetPreviousControler()]=true end
				end
			end
		end)
		Duel.RegisterEffect(ge1,0)
		local ge2=Effect.CreateEffect(c)
		ge2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge2:SetCode(EVENT_TURN_END)
		ge2:SetOperation(function() s.count=0 s.big[0]=false s.big[1]=false end)
		Duel.RegisterEffect(ge2,0)
	end)
end
s.listed_series={SET_EARTHBOUND_IMMORTAL}
function s.filter(c,e,tp)
	return c:IsSetCard(SET_EARTHBOUND_IMMORTAL) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
