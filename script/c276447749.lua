--Unification of the Cubic Lords (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Invoca por Fusión 1 Monstruo de Fusión "Cubic" usando monstruos de tu mano o campo
	c:RegisterEffect(Fusion.CreateSummonEff(c,aux.FilterBoolFunction(Card.IsSetCard,SET_CUBIC)))
end
s.listed_series={SET_CUBIC}
