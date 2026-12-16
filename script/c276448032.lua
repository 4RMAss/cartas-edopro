--Cipher Bit (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	e0:SetCondition(aux.FALSE)
	c:RegisterEffect(e0)
	--Si un Monstruo Xyz "Cipher" fuera a ser destruido en batalla o por un efecto: (activando esta carta colocada) no se
	--destruye y esta carta se le acopla como Material Xyz
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EFFECT_DESTROY_REPLACE)
	e1:SetRange(LOCATION_SZONE)
	e1:SetTarget(s.reptg)
	e1:SetValue(function(e,tc) return s.filter(tc) and e:GetLabelObject() and e:GetLabelObject():IsContains(tc) end)
	e1:SetOperation(s.repop)
	c:RegisterEffect(e1)
end
s.listed_series={SET_CIPHER}
function s.filter(c)
	return c:IsFaceup() and c:IsLocation(LOCATION_MZONE) and c:IsSetCard(SET_CIPHER) and c:IsType(TYPE_XYZ)
		and c:IsReason(REASON_BATTLE|REASON_EFFECT) and not c:IsReason(REASON_REPLACE)
end
function s.reptg(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:IsFacedown() and not c:IsStatus(STATUS_SET_TURN) and eg:IsExists(s.filter,1,nil) end
	if not Duel.SelectEffectYesNo(tp,c,aux.Stringid(id,0)) then e:SetLabelObject(nil) return false end
	local g=eg:Filter(s.filter,nil)
	g:KeepAlive()
	e:SetLabelObject(g)
	return true
end
function s.repop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=e:GetLabelObject()
	if not g then return end
	Duel.Hint(HINT_CARD,0,id)
	Duel.ChangePosition(c,POS_FACEUP)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local xc=g:Select(tp,1,1,nil):GetFirst()
	if xc and not xc:IsImmuneToEffect(e) then
		c:CancelToGrave()
		Duel.Overlay(xc,c)
	end
end
