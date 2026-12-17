--Sphere Field · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta (no lo reemplaza y no cambia su texto).
--Efectos ocultos, como los de "Speed World (Free Version)":
-- · Al empezar el Duelo se activa sola desde el Deck o la mano (si estaba en la mano, robas 1 carta en su lugar).
-- · No la afectan los efectos de otras cartas y no puede ser objetivo de efectos de cartas.
local s,id=GetID()
local base_initial_effect=s.initial_effect
function s.initial_effect(c)
	base_initial_effect(c)
	--Al empezar el Duelo: se activa desde el Deck o la mano
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e0:SetProperty(EFFECT_FLAG_UNCOPYABLE+EFFECT_FLAG_CANNOT_DISABLE)
	e0:SetCode(EVENT_STARTUP)
	e0:SetRange(LOCATION_DECK|LOCATION_HAND)
	e0:SetCountLimit(1)
	e0:SetOperation(s.startop_4rmass)
	c:RegisterEffect(e0)
	--No la afectan los efectos de otras cartas
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetRange(LOCATION_FZONE)
	e1:SetCode(EFFECT_IMMUNE_EFFECT)
	e1:SetValue(function(e,te) return te:GetOwner()~=e:GetOwner() end)
	c:RegisterEffect(e1)
	--No puede ser objetivo de efectos de cartas
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetRange(LOCATION_FZONE)
	e2:SetCode(EFFECT_CANNOT_BE_EFFECT_TARGET)
	e2:SetValue(1)
	c:RegisterEffect(e2)
end
--se activa una sola por jugador: la de la mano antes que la del Deck
function s.startop_4rmass(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local p=c:GetControler()
	if Duel.GetFlagEffect(p,id)>0 then return end
	local g=Duel.GetMatchingGroup(Card.IsOriginalCode,p,LOCATION_HAND|LOCATION_DECK,0,nil,id)
	local hg=g:Filter(Card.IsLocation,nil,LOCATION_HAND)
	if (#hg>0 and hg or g):GetFirst()~=c then return end
	Duel.RegisterFlagEffect(p,id,0,0,1)
	--si ya tiene otra Mágica de Campo activa al empezar (p. ej. un Speed World), no la reemplaza
	if Duel.GetFieldCard(p,LOCATION_FZONE,0) then return end
	local fromhand=c:IsLocation(LOCATION_HAND)
	Duel.DisableShuffleCheck(true)
	local ok=Duel.ActivateFieldSpell(c,c:GetActivateEffect(),p,eg,ep,ev,re,r,rp)
	Duel.DisableShuffleCheck(false)
	if ok and fromhand then Duel.Draw(p,1,REASON_RULE) end
end
