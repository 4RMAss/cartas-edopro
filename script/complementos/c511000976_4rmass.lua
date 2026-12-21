--Magnetic Storm · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no lo reemplaza y no cambia su texto).
--Corrige su condición: «si es la única carta en tu Zona de Magias y Trampas» contaba también la Zona de Campo,
--así que con Speed World (o cualquier Mágica de Campo) nunca se podía activar. Ahora solo cuenta las Zonas de Magias y Trampas.
local s,id=GetID()
function s.stfilter(c)
	return c:GetSequence()<5
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.GetMatchingGroupCount(s.stfilter,tp,LOCATION_SZONE,0,e:GetHandler())==0
end
