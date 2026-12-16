--Yugioh World (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Al empezar el Duelo: destierra esta carta boca arriba; ambos jugadores pueden invocar monstruos de su mano en
	--Defensa boca arriba (en vez de colocarlos boca abajo). Su activación y efectos no pueden ser negados
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetProperty(EFFECT_FLAG_UNCOPYABLE+EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EVENT_STARTUP)
	e1:SetRange(0x5f)
	e1:SetCountLimit(1)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		Duel.Remove(c,POS_FACEUP,REASON_RULE)
		if Duel.GetFlagEffect(0,id)>0 then return end
		Duel.RegisterFlagEffect(0,id,0,0,1)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CANNOT_DISABLE)
		e1:SetCode(EFFECT_LIGHT_OF_INTERVENTION)
		e1:SetTargetRange(1,1)
		Duel.RegisterEffect(e1,tp)
	end)
	c:RegisterEffect(e1)
end
