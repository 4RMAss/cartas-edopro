--D/D/D Oracle King d'Arc (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--2 monstruos "D/D"
	Fusion.AddProcMixN(c,true,true,aux.FilterBoolFunctionEx(Card.IsSetCard,SET_DD),2)
	--En el turno de cualquiera, si se activa un efecto que infligiría daño: puedes hacer que ese daño sea 0 y que el
	--jugador gane esa cantidad de LP
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_CHAINING)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return aux.damcon1(e,tp,eg,ep,ev,re,r,rp) or aux.damcon1(e,1-tp,eg,ep,ev,re,r,rp) end)
	e1:SetOperation(function(e,tp,eg,ep,ev)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e1:SetCode(EFFECT_REVERSE_DAMAGE)
		e1:SetTargetRange(1,1)
		e1:SetLabel(Duel.GetChainInfo(ev,CHAININFO_CHAIN_ID))
		e1:SetValue(function(e,re,r)
			if Duel.GetCurrentChain()==0 or (r&REASON_EFFECT)==0 then return false end
			return Duel.GetChainInfo(0,CHAININFO_CHAIN_ID)==e:GetLabel()
		end)
		e1:SetReset(RESET_CHAIN)
		Duel.RegisterEffect(e1,tp)
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_DD}
s.material_setcode={SET_DD}
