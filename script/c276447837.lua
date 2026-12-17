--Super Fusion God (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--12 monstruos, 1 de cada Nivel del 1 al 12
	--(se revisa Nivel por Nivel; no se prueban combinaciones, así no se congela aunque Chain Material deje usar todo el Deck)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_FUSION_MATERIAL)
	e0:SetCondition(s.fcon)
	e0:SetOperation(s.fop)
	c:RegisterEffect(e0)
	--Solo puede ser invocado de Modo Especial con "Super Polymerization"
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e1:SetCode(EFFECT_SPSUMMON_CONDITION)
	e1:SetValue(function(e,se) return se and se:GetHandler():IsCode(48130397) end)
	c:RegisterEffect(e1)
	--Su Invocación por Fusión no puede ser negada
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e2:SetCode(EFFECT_CANNOT_DISABLE_SPSUMMON)
	c:RegisterEffect(e2)
	--Al ser Invocado por Fusión: el rival no puede activar cartas ni efectos, y el jugador que lo invocó gana el Duelo
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_SPSUMMON_SUCCESS)
	e3:SetOperation(function(e,tp)
		Duel.SetChainLimitTillChainEnd(function(re,rp,ep) return rp==ep end)
		Duel.Win(e:GetHandler():GetSummonPlayer(),0x60)
	end)
	c:RegisterEffect(e3)
end
s.listed_names={48130397}
s.min_material_count=12
s.max_material_count=12
--material: un monstruo con Nivel del 1 al 12 que pueda ser Material de Fusión de esta carta
function s.matfilter(c,fc)
	return c:HasLevel() and c:IsLevelBetween(1,12) and c:IsCanBeFusionMaterial(fc,SUMMON_TYPE_FUSION|MATERIAL_FUSION)
end
--zona para invocarlo (igual que el procedimiento de Fusión normal)
function s.forcedzone(chkfnf)
	local zone=(chkfnf>>40)&0xff
	if zone==0 then zone=0xff end
	return zone
end
function s.zoneok(tp,chkf,sg,fc,zone)
	if chkf==PLAYER_NONE then return true end
	if fc:IsLocation(LOCATION_EXTRA) then return Duel.GetLocationCountFromEx(chkf,tp,sg,fc,zone)>0 end
	return Duel.GetMZoneCount(chkf,sg,tp)>0
end
--true si el grupo ya tiene un monstruo de ese Nivel
function s.haslv(sg,lv)
	return sg:IsExists(Card.IsLevel,1,nil,lv)
end
--los monstruos que obligatoriamente se usan deben tener Niveles distintos
function s.mustok(mustg)
	local used={}
	for tc in aux.Next(mustg) do
		local lv=tc:GetLevel()
		if used[lv] then return false end
		used[lv]=true
	end
	return true
end
--monstruos que liberan una zona: si no hay zona libre, uno de los materiales debe dejar la suya
function s.zonefilter(tc,sg,tp,chkf,fc,zone)
	if sg:IsContains(tc) or s.haslv(sg,tc:GetLevel()) then return false end
	local g=sg:Clone()
	g:AddCard(tc)
	return s.zoneok(tp,chkf,g,fc,zone)
end
--grupo de prueba: un monstruo por Nivel, prefiriendo los propios (para condiciones extra como la de "Super Polymerization")
function s.sample(mg,mustg,tp,chkf,fc,zone)
	local sg=mustg:Clone()
	local own=function(tc) return tc:IsControler(tp) end
	if not s.zoneok(tp,chkf,sg,fc,zone) then
		local zg=mg:Filter(s.zonefilter,nil,sg,tp,chkf,fc,zone)
		local tc=zg:Filter(own,nil):GetFirst() or zg:GetFirst()
		if not tc then return nil end
		sg:AddCard(tc)
	end
	for lv=1,12 do
		if not s.haslv(sg,lv) then
			local lg=mg:Filter(Card.IsLevel,sg,lv)
			local tc=lg:Filter(own,nil):GetFirst() or lg:GetFirst()
			if not tc then return nil end
			sg:AddCard(tc)
		end
	end
	return sg
end
function s.fcon(e,g,gc,chkfnf)
	local c=e:GetHandler()
	local tp=c:GetControler()
	if g==nil then
		return #aux.GetMustBeMaterialGroup(tp,nil,tp,c,nil,REASON_FUSION)==0
	end
	local chkf=chkfnf&0xff
	local zone=s.forcedzone(chkfnf)
	local mg=g:Filter(s.matfilter,c,c)
	local mustg=aux.GetMustBeMaterialGroup(tp,g,tp,c,mg,REASON_FUSION)
	if gc then
		if gc:IsExists(aux.NOT(s.matfilter),1,nil,c) then return false end
		mustg:Merge(gc)
	end
	if not mg:Includes(mustg) or #mustg>12 or not s.mustok(mustg) then return false end
	--hace falta al menos un monstruo de cada Nivel del 1 al 12
	for lv=1,12 do
		if not s.haslv(mustg,lv) and not mg:IsExists(Card.IsLevel,1,mustg,lv) then return false end
	end
	--cartas que piden un número exacto/mínimo/máximo de materiales
	if (Fusion.CheckExact and Fusion.CheckExact~=12) or (Fusion.CheckMax and Fusion.CheckMax<12) or (Fusion.CheckMin and Fusion.CheckMin>12) then return false end
	--y que quede una zona libre para él
	if not (s.zoneok(tp,chkf,mustg,c,zone) or mg:IsExists(s.zonefilter,1,nil,mustg,tp,chkf,c,zone)) then return false end
	if Fusion.CheckAdditional then
		local sg=s.sample(mg,mustg,tp,chkf,c,zone)
		if not sg or not Fusion.CheckAdditional(tp,sg,c,SUMMON_TYPE_FUSION|MATERIAL_FUSION,tp) then return false end
	end
	return true
end
function s.fop(e,tp,eg,ep,ev,re,r,rp,gc,chkfnf)
	local c=e:GetHandler()
	local chkf=chkfnf&0xff
	local zone=s.forcedzone(chkfnf)
	local mg=eg:Filter(s.matfilter,c,c)
	local mustg=aux.GetMustBeMaterialGroup(tp,eg,tp,c,mg,REASON_FUSION)
	if gc then mustg:Merge(gc) end
	local sg=mustg:Clone()
	--sin zona libre: primero un monstruo del campo que deje su zona
	if not s.zoneok(tp,chkf,sg,c,zone) then
		local zg=mg:Filter(s.zonefilter,nil,sg,tp,chkf,c,zone)
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FMATERIAL)
		local tc=zg:Select(tp,1,1,nil):GetFirst()
		if tc then sg:AddCard(tc) end
	end
	--después, un monstruo por cada Nivel que falte, del 1 al 12
	for lv=1,12 do
		if not s.haslv(sg,lv) then
			local lg=mg:Filter(Card.IsLevel,sg,lv)
			--último material: respetar la condición extra de la carta que lo invoca, si la hay
			if #sg==11 and Fusion.CheckAdditional then
				local ok=lg:Filter(function(tc) local g=sg:Clone() g:AddCard(tc) return Fusion.CheckAdditional(tp,g,c,SUMMON_TYPE_FUSION|MATERIAL_FUSION,tp) end,nil)
				if #ok>0 then lg=ok end
			end
			if #lg>0 then
				local tc=lg:GetFirst()
				if #lg>1 then
					Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FMATERIAL)
					tc=lg:Select(tp,1,1,nil):GetFirst()
				end
				sg:AddCard(tc)
			end
		end
	end
	Duel.SetFusionMaterial(sg)
end
