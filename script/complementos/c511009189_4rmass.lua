--Mystic Revolution · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no lo reemplaza y no cambia su texto) y corrige su error
--(«Parameter 2 should be "Int" but is "nil"» al intentar activarla: su filtro usaba tp y e sin tenerlos).
--Funciona como dice su texto: Tributa 1 "Mystic Baby Dragon", "Mystic Baby Knight" o "Mystic Baby Magician"
--boca arriba que controles e Invoca de Modo Especial, desde tu mano, Deck o Cementerio, el monstruo que nombra
--el texto de esa carta, ignorando sus condiciones de Invocación (es la forma de invocarlo, así que también sale del
--Cementerio aunque no se haya invocado antes).
local s,id=GetID()
--cada "Mystic Baby" y el monstruo que nombra su texto
local LIST={[511009183]=511009186,[511009184]=511009187,[511009185]=511009188}
local function named(c)
	for baby,code in pairs(LIST) do
		if c:IsCode(baby) then return code end
	end
	return nil
end
function s.spfilter(c,code,e,tp)
	return c:IsCode(code) and c:IsCanBeSpecialSummoned(e,0,tp,true,true)
end
function s.cfilter(c,e,tp)
	local code=named(c)
	return code and c:IsFaceup() and c:IsLocation(LOCATION_MZONE) and Duel.GetMZoneCount(tp,c)>0
		and Duel.IsExistingMatchingCard(aux.NecroValleyFilter(s.spfilter),tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,c,code,e,tp)
end
function s.cost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.CheckReleaseGroupCost(tp,s.cfilter,1,false,nil,nil,e,tp) end
	local tc=Duel.SelectReleaseGroupCost(tp,s.cfilter,1,1,false,nil,nil,e,tp):GetFirst()
	e:SetLabel(named(tc))
	Duel.Release(tc,REASON_COST)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local code=e:GetLabel()
	if not code or code==0 or Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local g=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.spfilter),tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,1,nil,code,e,tp)
	if #g>0 and Duel.SpecialSummon(g,0,tp,tp,true,true,POS_FACEUP)>0 then
		g:GetFirst():CompleteProcedure()
	end
end
