--Flelf (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Una vez por turno: manda 1 monstruo de tu mano al Cementerio; el Nivel de esta carta aumenta en el Nivel de ese monstruo
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local f=function(tc) return tc:IsMonster() and tc:HasLevel() and tc:IsAbleToGraveAsCost() end
		if chk==0 then return Duel.IsExistingMatchingCard(f,tp,LOCATION_HAND,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		local tc=Duel.SelectMatchingCard(tp,f,tp,LOCATION_HAND,0,1,1,nil):GetFirst()
		e:SetLabel(tc:GetLevel())
		Duel.SendtoGrave(tc,REASON_COST)
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		if not (c:IsRelateToEffect(e) and c:IsFaceup()) then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_UPDATE_LEVEL)
		e1:SetValue(e:GetLabel())
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		c:RegisterEffect(e1)
	end)
	c:RegisterEffect(e1)
end
