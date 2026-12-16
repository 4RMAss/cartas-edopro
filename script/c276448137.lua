--Blue-Eyes Tyrant Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--"Tyrant Burst Dragon" + "Blue-Eyes White Dragon"
	Fusion.AddProcMix(c,true,true,58293343,CARD_BLUEEYES_W_DRAGON)
	--Primero debe ser invocado de tu Deck Extra desterrando esas cartas que controlas (sin "Polymerization")
	Fusion.AddContactProc(c,s.contactfil,s.contactop,s.splimit)
	--Puede atacar una vez a cada monstruo que controle el rival
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_ATTACK_ALL)
	e1:SetValue(1)
	c:RegisterEffect(e1)
end
s.listed_names={58293343,CARD_BLUEEYES_W_DRAGON}
function s.contactfil(tp)
	return Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsAbleToRemoveAsCost() end,tp,LOCATION_ONFIELD,0,nil)
end
function s.contactop(g)
	Duel.Remove(g,POS_FACEUP,REASON_COST|REASON_MATERIAL)
end
function s.splimit(e,se,sp,st)
	return not e:GetHandler():IsLocation(LOCATION_EXTRA)
end
