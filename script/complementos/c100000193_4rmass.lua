--Sun Scale · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta (no lo reemplaza y no cambia su texto).
--Efecto oculto: mientras tengas "Sun Scale" en el Deck o en el campo y un "Number 7" en el Extra Deck o en el
--campo, todos los dados que tires salen 6. Los dados del rival se tiran normal.
local s,id=GetID()
local base_initial_effect=s.initial_effect
function s.initial_effect(c)
	base_initial_effect(c)
	if s.complemento_4rmass then return end
	s.complemento_4rmass=true
	--el dado ya sale con el resultado (se ve un 6 normal, sin avisos)
	local ge=Effect.CreateEffect(c)
	ge:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	ge:SetCode(EFFECT_TOSS_DICE_CHOOSE)
	ge:SetCondition(s.dicecon)
	ge:SetOperation(s.diceop)
	Duel.RegisterEffect(ge,0)
end
function s.sunfilter(c)
	return c:IsOriginalCode(id)
end
function s.n7filter(c)
	return c:IsSetCard(SET_NUMBER) and c.xyz_number==7 and (c:IsLocation(LOCATION_EXTRA) or c:IsFaceup())
end
function s.lucky(p)
	return Duel.IsExistingMatchingCard(s.sunfilter,p,LOCATION_DECK|LOCATION_ONFIELD,0,1,nil)
		and Duel.IsExistingMatchingCard(s.n7filter,p,LOCATION_EXTRA|LOCATION_MZONE,0,1,nil)
end
function s.dicecon(e,tp,eg,ep,ev,re,r,rp)
	--"Probability Change (Manga)" rehace el resultado según su propio texto (no puede repetir el mismo)
	local pc=_G["c276447320"]
	if pc and pc.busy then return false end
	return ((ev&0xff)>0 and s.lucky(ep)) or ((ev>>16)>0 and s.lucky(1-ep))
end
function s.diceop(e,tp,eg,ep,ev,re,r,rp)
	--primero los dados de quien tira (ep) y luego los del otro jugador, como los deja el motor
	local res={}
	for i,p in ipairs({ep,1-ep}) do
		local n=(i==1) and (ev&0xff) or (ev>>16)
		local six=n>0 and s.lucky(p)
		for _=1,n do
			res[#res+1]=six and 6 or Duel.GetRandomNumber(1,6)
		end
	end
	Duel.SetDiceResult(table.unpack(res))
end
