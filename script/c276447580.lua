--Trap Sluzer (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--You are unaffected by the effects of Continuous Trap Cards: no effect damage from them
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
end
function s.con(e)
	local c=e:GetHandler()
	return c:IsFaceup() and c:IsAttackPos()
end
function s.isctrap(te)
	return te:IsActiveType(TYPE_TRAP) and te:IsActiveType(TYPE_CONTINUOUS)
end
function s.damval(e,re,val,r,rp,rc)
	if r&REASON_EFFECT~=0 and re and s.isctrap(re) then return 0 end
	return val
end
