--Galaxy Queen's Light (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local QUEEN={80208158,16796157,43791861,79185500}
function s.initial_effect(c)
	--Elige 1 "D.D. Esper Star Sparrow", "Beast-Warrior Puma", "Phoenix Beast Gairuda" o "Ironhammer the Giant" que controles:
	--los demás monstruos boca arriba que controlas pasan a tener su Nivel hasta la End Phase
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_LVCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.filter(chkc) end
		if chk==0 then return Duel.IsExistingTarget(s.filter,tp,LOCATION_MZONE,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		Duel.SelectTarget(tp,s.filter,tp,LOCATION_MZONE,0,1,1,nil)
	end)
	e1:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
		local lv=tc:GetLevel()
		for mc in Duel.GetMatchingGroup(function(x) return x:IsFaceup() and x:HasLevel() end,tp,LOCATION_MZONE,0,tc):Iter() do
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_CHANGE_LEVEL)
			e1:SetValue(lv)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			mc:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
end
s.listed_names={80208158,16796157,43791861,79185500}
function s.filter(c)
	return c:IsFaceup() and c:IsCode(table.unpack(QUEEN))
end
