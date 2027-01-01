--Critical Overlay (Anime) · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no cambia su texto ni el resto de su efecto). Como dice la carta
--(ARC-V 086), el monstruo Invocado por Xyz con ella se destruye en la End Phase: en la del juego base la marca para
--destruirlo se ponía mientras seguía en el Extra Deck y se borraba al salir al campo, así que nunca se destruía.
local s,id=GetID()
local base_activate=s.activate
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local orig=Duel.XyzSummon
	Duel.XyzSummon=function(p,xyz,...)
		Duel.XyzSummon=orig
		s.destroy_at_end(c,xyz,p)
		return orig(p,xyz,...)
	end
	base_activate(e,tp,eg,ep,ev,re,r,rp)
	Duel.XyzSummon=orig
end
--Cuando el monstruo queda Invocado (la Invocación se hace justo después de este efecto), se anota para destruirlo
--en la End Phase de este turno.
function s.destroy_at_end(c,sc,tp)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e0:SetCode(EVENT_SPSUMMON_SUCCESS)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetReset(RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD))
	e0:SetOperation(function(e)
		local h=e:GetHandler()
		local fid=h:GetFieldID()
		h:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1,fid)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
		e1:SetCode(EVENT_PHASE+PHASE_END)
		e1:SetCountLimit(1)
		e1:SetLabel(fid)
		e1:SetLabelObject(h)
		e1:SetCondition(s.descon4rmass)
		e1:SetOperation(s.desop)
		e1:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e1,tp)
		e:Reset()
	end)
	sc:RegisterEffect(e0,true)
end
function s.descon4rmass(e,tp,eg,ep,ev,re,r,rp)
	if e:GetLabelObject():GetFlagEffectLabel(id)==e:GetLabel() then return true end
	e:Reset()
	return false
end
