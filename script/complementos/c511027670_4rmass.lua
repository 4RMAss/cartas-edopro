--Mirror Imagine Reflector 1 · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (que solo trae la Invocación por Péndulo) y le agrega el efecto de
--su texto (antes era la carta aparte 276447442):
--Si esta carta es elegida como objetivo de un ataque: puedes ofrecerla como Tributo; el monstruo atacante tiene sus
--efectos negados y pierde 1000 ATK hasta el final de la Battle Phase, luego Invoca de Modo Especial 1
--"Mirror Imagine Reflector 2" de tu Deck en Posición de Ataque y cambia el objetivo del ataque a ella.
local s,id=GetID()
local REFLECTOR2=276447270 --"Mirror Imagine Reflector 2 (Manga)"
local base_initial_effect=s.initial_effect

local function spfilter(c,e,tp)
	return c:IsCode(REFLECTOR2) and c:IsCanBeSpecialSummoned(e,0,tp,false,false,POS_FACEUP_ATTACK)
end
local function operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local a=Duel.GetAttacker()
	if not a or not a:IsOnField() or not a:IsFaceup() then return end
	Duel.NegateRelatedChain(a,RESET_TURN_SET)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EFFECT_DISABLE)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_BATTLE)
	a:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_DISABLE_EFFECT)
	e2:SetValue(RESET_TURN_SET)
	a:RegisterEffect(e2)
	local e3=e1:Clone()
	e3:SetCode(EFFECT_UPDATE_ATTACK)
	e3:SetValue(-1000)
	a:RegisterEffect(e3)
	if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local tc=Duel.SelectMatchingCard(tp,spfilter,tp,LOCATION_DECK,0,1,1,nil,e,tp):GetFirst()
	if tc and Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP_ATTACK)>0 and a:IsOnField()
		and a:GetAttackableTarget():IsContains(tc) then
		Duel.BreakEffect()
		Duel.ChangeAttackTarget(tc)
	end
end

function s.initial_effect(c)
	base_initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(REFLECTOR2,0)) --"Tribute this card"
	e1:SetCategory(CATEGORY_DISABLE+CATEGORY_ATKCHANGE+CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetCost(Cost.SelfTribute)
	e1:SetOperation(operation)
	c:RegisterEffect(e1)
end
