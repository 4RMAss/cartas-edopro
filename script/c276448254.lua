--Star Light, Star Bright (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--2 o más monstruos que controles con el mismo ATK o la misma DEF: elige 1 de ellos; los demás pasan a tener su Nivel
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_LVCHANGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local g=Duel.GetMatchingGroup(s.filter,tp,LOCATION_MZONE,0,nil,e)
		if chkc then return false end
		if chk==0 then return aux.SelectUnselectGroup(g,e,tp,2,#g,s.rescon,0) end
		local sg=aux.SelectUnselectGroup(g,e,tp,2,#g,s.rescon,1,tp,HINTMSG_TARGET)
		Duel.SetTargetCard(sg)
	end)
	e1:SetOperation(function(e,tp)
		local g=Duel.GetTargetCards(e):Filter(Card.IsFaceup,nil)
		if #g<2 then return end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		local sc=g:Select(tp,1,1,nil):GetFirst()
		local lv=sc:GetLevel()
		for tc in g:Iter() do
			if tc~=sc and tc:HasLevel() then
				local e1=Effect.CreateEffect(e:GetHandler())
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetCode(EFFECT_CHANGE_LEVEL)
				e1:SetValue(lv)
				e1:SetReset(RESET_EVENT|RESETS_STANDARD)
				tc:RegisterEffect(e1)
			end
		end
	end)
	c:RegisterEffect(e1)
end
function s.filter(c,e)
	return c:IsFaceup() and c:HasLevel() and c:IsCanBeEffectTarget(e)
end
function s.rescon(sg)
	return sg:GetClassCount(Card.GetAttack)==1 or sg:GetClassCount(Card.GetDefense)==1
end
