--XYZ-Dragon Cannon (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	Fusion.AddProcMix(c,true,true,62651957,65622692,64500000)
	--Debe ser invocado primero del Extra Deck mandando los materiales que controlas al Cementerio (cuenta como
	--Invocación por Fusión; no se usa "Polymerization")
	Fusion.AddContactProc(c,s.contactfil,s.contactop,s.splimit)

	--También con "XY-Dragon Cannon" + "Z-Metal Tank"
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,0))
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_SPSUMMON_PROC)
	e3:SetProperty(EFFECT_FLAG_UNCOPYABLE)
	e3:SetRange(LOCATION_EXTRA)
	e3:SetCondition(s.altcon)
	e3:SetTarget(s.alttg)
	e3:SetOperation(s.altop)
	e3:SetValue(SUMMON_TYPE_FUSION)
	c:RegisterEffect(e3)
end
local ALT={2111707,64500000}
function s.altfilter(c,code)
	return c:IsFaceup() and c:IsCode(code) and c:IsAbleToGraveAsCost()
end
function s.altcon(e,c)
	if c==nil then return true end
	local tp=c:GetControler()
	local g1=Duel.GetMatchingGroup(s.altfilter,tp,LOCATION_ONFIELD,0,nil,ALT[1])
	local g2=Duel.GetMatchingGroup(s.altfilter,tp,LOCATION_ONFIELD,0,nil,ALT[2])
	if #g1==0 or #g2==0 then return false end
	for a in g1:Iter() do for b in g2:Iter() do
		if a~=b and Duel.GetLocationCountFromEx(tp,tp,Group.FromCards(a,b),c)>0 then return true end
	end end
	return false
end
function s.alttg(e,tp,eg,ep,ev,re,r,rp,chk,c)
	local g1=Duel.GetMatchingGroup(s.altfilter,tp,LOCATION_ONFIELD,0,nil,ALT[1])
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local a=g1:Select(tp,1,1,nil)
	local g2=Duel.GetMatchingGroup(s.altfilter,tp,LOCATION_ONFIELD,0,a:GetFirst(),ALT[2])
	if #g2==0 then return false end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	a:Merge(g2:Select(tp,1,1,nil))
	a:KeepAlive()
	e:SetLabelObject(a)
	return true
end
function s.altop(e,tp,eg,ep,ev,re,r,rp,c)
	local g=e:GetLabelObject()
	c:SetMaterial(g)
	Duel.SendtoGrave(g,REASON_COST|REASON_MATERIAL|REASON_FUSION)
	g:DeleteGroup()

end
s.listed_names={62651957,65622692,64500000}
function s.contactfil(tp)
	return Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsAbleToGraveAsCost() end,tp,LOCATION_ONFIELD,0,nil)
end
function s.contactop(g)
	Duel.SendtoGrave(g,REASON_COST|REASON_MATERIAL)
end
function s.splimit(e,se,sp,st)
	return e:GetHandler():GetLocation()~=LOCATION_EXTRA or (st&SUMMON_TYPE_FUSION)==SUMMON_TYPE_FUSION
end
