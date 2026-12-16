--Full Armor Canine - Bullfortress (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local SET_ARMOR_CANINE=0x516
function s.initial_effect(c)
	c:EnableReviveLimit()
	--2 monstruos "Armor Canine"
	Fusion.AddProcMixN(c,true,true,aux.FilterBoolFunctionEx(Card.IsSetCard,SET_ARMOR_CANINE),2)
	--Manda cualquier número de cartas "Polymerization"/"Fusion" de tu mano al Cementerio: gana 1000 ATK por cada una
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.cfilter,tp,LOCATION_HAND,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		local g=Duel.SelectMatchingCard(tp,s.cfilter,tp,LOCATION_HAND,0,1,99,nil)
		e:SetLabel(Duel.SendtoGrave(g,REASON_COST))
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		if c:IsRelateToEffect(e) and c:IsFaceup() and e:GetLabel()>0 then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_UPDATE_ATTACK)
			e1:SetValue(e:GetLabel()*1000)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			c:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_FUSION}
function s.cfilter(c)
	return c:IsSetCard(SET_FUSION) and c:IsAbleToGraveAsCost()
end
