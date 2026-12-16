--Basara (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	c:RegisterEffect(e0)
	--Una vez por turno: ofrece 1 monstruo; destruye 1 monstruo del campo con mayor Nivel e inflige 800 de daño a su controlador
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_SZONE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCountLimit(1)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.CheckReleaseGroupCost(tp,s.rfilter,1,false,nil,nil,tp) end
		local g=Duel.SelectReleaseGroupCost(tp,s.rfilter,1,1,false,nil,nil,tp)
		e:SetLabel(g:GetFirst():GetLevel())
		Duel.Release(g,REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local lv=e:GetLabel()
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsFaceup() and chkc:IsLevelAbove(lv+1) end
		if chk==0 then return true end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		local g=Duel.SelectTarget(tp,function(tc) return tc:IsFaceup() and tc:IsLevelAbove(lv+1) end,tp,LOCATION_MZONE,LOCATION_MZONE,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,1,0,0)
	end)
	e1:SetOperation(function(e)
		local tc=Duel.GetFirstTarget()
		if tc and tc:IsRelateToEffect(e) then
			local p=tc:GetControler()
			if Duel.Destroy(tc,REASON_EFFECT)>0 then Duel.Damage(p,800,REASON_EFFECT) end
		end
	end)
	c:RegisterEffect(e1)
end
function s.rfilter(c,tp)
	return c:HasLevel() and Duel.IsExistingTarget(function(tc) return tc:IsFaceup() and tc:IsLevelAbove(c:GetLevel()+1) end,tp,LOCATION_MZONE,LOCATION_MZONE,1,c)
end
