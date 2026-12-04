--Trap Sluzer (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--You are unaffected by the effects of Continuous Trap Cards: your cards on the field
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_IMMUNE_EFFECT)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(LOCATION_ONFIELD,0)
	e1:SetCondition(s.con)
	e1:SetTarget(s.immtg)
	e1:SetValue(s.efilter)
	c:RegisterEffect(e1)
	--No effect damage from Continuous Trap Cards
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_CHANGE_DAMAGE)
	e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e2:SetRange(LOCATION_MZONE)
	e2:SetTargetRange(1,0)
	e2:SetCondition(s.con)
	e2:SetValue(s.damval)
	c:RegisterEffect(e2)
	--The player is unaffected (checked by Continuous Traps that affect players, e.g. "Gachi Battle (Anime)")
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(id)
	e3:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e3:SetRange(LOCATION_MZONE)
	e3:SetTargetRange(1,0)
	e3:SetCondition(s.con)
	c:RegisterEffect(e3)
	--While a Continuous Trap effect resolves: it cannot make you send cards from your Deck or discard from your hand
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD)
	e4:SetCode(EFFECT_CANNOT_DISCARD_DECK)
	e4:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e4:SetRange(LOCATION_MZONE)
	e4:SetTargetRange(1,0)
	e4:SetCondition(s.rescon)
	c:RegisterEffect(e4)
	local e5=e4:Clone()
	e5:SetCode(EFFECT_CANNOT_DISCARD_HAND)
	c:RegisterEffect(e5)
end
function s.con(e)
	local c=e:GetHandler()
	return c:IsFaceup() and c:IsAttackPos()
end
function s.rescon(e)
	if not s.con(e) or Duel.GetCurrentChain()==0 then return false end
	local te=Duel.GetChainInfo(0,CHAININFO_TRIGGERING_EFFECT)
	return te and s.isctrap(te)
end
function s.isctrap(te)
	return te:IsActiveType(TYPE_TRAP) and te:IsActiveType(TYPE_CONTINUOUS)
end
function s.immtg(e,c)
	return not (c:IsType(TYPE_TRAP) and c:IsType(TYPE_CONTINUOUS))
end
function s.efilter(e,te)
	return s.isctrap(te)
end
function s.damval(e,re,val,r,rp,rc)
	if r&REASON_EFFECT~=0 and re and s.isctrap(re) then return 0 end
	return val
end
