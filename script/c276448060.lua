--Blackwing Anchor (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Activación: ofrece 1 monstruo "Blackwing"
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.CheckReleaseGroupCost(tp,s.rfilter,1,false,nil,nil) end
		local tc=Duel.SelectReleaseGroupCost(tp,s.rfilter,1,1,false,nil,nil):GetFirst()
		e:SetLabel(math.max(tc:GetBaseAttack(),0))
		Duel.Release(tc,REASON_COST)
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		if c:IsRelateToEffect(e) then c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1,e:GetLabel()) end
	end)
	c:RegisterEffect(e1)
	--Manda esta carta boca arriba al Cementerio: 1 Monstruo de Sincronía que controles gana, hasta la End Phase, el ATK
	--original del "Blackwing" ofrecido para activarla
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_ATKCHANGE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_SZONE)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetCondition(function(e) return e:GetHandler():HasFlagEffect(id) end)
	e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return c:IsAbleToGraveAsCost() end
		e:SetLabel(c:GetFlagEffectLabel(id) or 0)
		Duel.SendtoGrave(c,REASON_COST)
	end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.sfilter(chkc) end
		if chk==0 then return Duel.IsExistingTarget(s.sfilter,tp,LOCATION_MZONE,0,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		Duel.SelectTarget(tp,s.sfilter,tp,LOCATION_MZONE,0,1,1,nil)
	end)
	e2:SetOperation(function(e)
		local tc=Duel.GetFirstTarget()
		if tc and tc:IsRelateToEffect(e) and tc:IsFaceup() and e:GetLabel()>0 then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_UPDATE_ATTACK)
			e1:SetValue(e:GetLabel())
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			tc:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_BLACKWING}
function s.rfilter(c)
	return c:IsSetCard(SET_BLACKWING)
end
function s.sfilter(c)
	return c:IsFaceup() and c:IsType(TYPE_SYNCHRO)
end
