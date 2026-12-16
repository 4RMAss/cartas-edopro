--Magician's Circle (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un Lanzador de Conjuros del rival ataca: cada jugador puede invocar 1 Lanzador de Conjuros de su Deck
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp)
		local a=Duel.GetAttacker()
		return a:IsControler(1-tp) and a:IsRace(RACE_SPELLCASTER)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetPossibleOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,PLAYER_ALL,LOCATION_DECK) end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.filter(c,e,p)
	return c:IsRace(RACE_SPELLCASTER) and c:IsCanBeSpecialSummoned(e,0,p,false,false)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	for _,p in ipairs({tp,1-tp}) do
		if Duel.GetLocationCount(p,LOCATION_MZONE)>0 and Duel.IsExistingMatchingCard(s.filter,p,LOCATION_DECK,0,1,nil,e,p)
			and Duel.SelectYesNo(p,aux.Stringid(id,0)) then
			Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
			local g=Duel.SelectMatchingCard(p,s.filter,p,LOCATION_DECK,0,1,1,nil,e,p)
			if #g>0 then Duel.SpecialSummonStep(g:GetFirst(),0,p,p,false,false,POS_FACEUP) end
		end
	end
	Duel.SpecialSummonComplete()
end
