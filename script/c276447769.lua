--XY-Dragon Cannon (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	Fusion.AddProcMix(c,true,true,62651957,65622692)
	--Debe ser invocado primero del Extra Deck mandando los materiales que controlas al Cementerio (cuenta como
	--Invocación por Fusión; no se usa "Polymerization")
	Fusion.AddContactProc(c,s.contactfil,s.contactop,s.splimit)

end
s.listed_names={62651957,65622692}
function s.contactfil(tp)
	return Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsAbleToGraveAsCost() end,tp,LOCATION_ONFIELD,0,nil)
end
function s.contactop(g)
	Duel.SendtoGrave(g,REASON_COST|REASON_MATERIAL)
end
function s.splimit(e,se,sp,st)
	return e:GetHandler():GetLocation()~=LOCATION_EXTRA or (st&SUMMON_TYPE_FUSION)==SUMMON_TYPE_FUSION
end
