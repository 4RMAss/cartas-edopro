--Infinity Force (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si controlas un monstruo "∞" boca arriba, cuando el rival activa un efecto que te infligiría daño: ese daño pasa a ser
	--0 y, si lo hace, destruye todos los monstruos del rival
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_CHAINING)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
		return rp==1-tp and aux.damcon1(e,tp,eg,ep,ev,re,r,rp)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsSetCard(0x562) end,tp,LOCATION_MZONE,0,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local g=Duel.GetFieldGroup(tp,0,LOCATION_MZONE)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,#g,0,0) end)
	e1:SetOperation(function(e,tp,eg,ep,ev)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e1:SetCode(EFFECT_CHANGE_DAMAGE)
		e1:SetTargetRange(1,0)
		e1:SetLabel(Duel.GetChainInfo(ev,CHAININFO_CHAIN_ID))
		e1:SetValue(function(e,re,val,r)
			if (r&REASON_EFFECT)~=0 and Duel.GetChainInfo(0,CHAININFO_CHAIN_ID)==e:GetLabel() then return 0 end
			return val
		end)
		e1:SetReset(RESET_CHAIN)
		Duel.RegisterEffect(e1,tp)
		local g=Duel.GetFieldGroup(tp,0,LOCATION_MZONE)
		if #g>0 then Duel.Destroy(g,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
