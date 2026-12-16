--Question (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cada jugador adivina la carta de arriba del Cementerio del otro; si falla y es un monstruo, se invoca en el campo de su dueño
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.GetFieldGroupCount(tp,LOCATION_GRAVE,LOCATION_GRAVE)>0 end
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.top(p)
	local g=Duel.GetFieldGroup(p,LOCATION_GRAVE,0)
	if #g==0 then return nil end
	return g:GetMaxGroup(Card.GetSequence):GetFirst()
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local sum={}
	for _,owner in ipairs({tp,1-tp}) do
		local tc=s.top(owner)
		if tc then
			local guesser=1-owner
			Duel.Hint(HINT_SELECTMSG,guesser,HINTMSG_CODE)
			local code=Duel.AnnounceCard(guesser)
			Duel.ConfirmCards(guesser,tc)
			if tc:IsCode(code) then
				Duel.Hint(HINT_MESSAGE,guesser,aux.Stringid(id,0))
			else
				Duel.Hint(HINT_MESSAGE,guesser,aux.Stringid(id,1))
				if tc:IsMonster() then sum[#sum+1]={tc,owner} end
			end
		end
	end
	for _,x in ipairs(sum) do
		local tc,owner=x[1],x[2]
		if Duel.GetLocationCount(owner,LOCATION_MZONE)>0 and tc:IsCanBeSpecialSummoned(e,0,owner,false,false) then
			Duel.SpecialSummonStep(tc,0,owner,owner,false,false,POS_FACEUP)
		end
	end
	Duel.SpecialSummonComplete()
end
