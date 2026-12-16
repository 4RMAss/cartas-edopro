--Dragon Knight Draco-Equiste (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--1 Monstruo de Sincronía Dragón + 1 monstruo Guerrero
	Fusion.AddProcMix(c,true,true,s.ffilter,aux.FilterBoolFunctionEx(Card.IsRace,RACE_WARRIOR))
	--Primero debe ser Invocado por Fusión
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(aux.fuslimit)
	c:RegisterEffect(e0)
	--Una vez por turno, en el turno de cualquiera: elige 1 Monstruo de Sincronía del Cementerio usado como Material de
	--Fusión para esta carta; destiérralo y, si lo haces, esta carta gana sus efectos
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_REMOVE)
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetRange(LOCATION_MZONE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCountLimit(1)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local c=e:GetHandler()
		local mg=c:GetMaterial():Filter(s.mfilter,nil,c)
		if chkc then return mg:IsContains(chkc) end
		if chk==0 then return mg:IsExists(Card.IsCanBeEffectTarget,1,nil,e) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
		local g=mg:FilterSelect(tp,Card.IsCanBeEffectTarget,1,1,nil,e)
		Duel.SetTargetCard(g)
		Duel.SetOperationInfo(0,CATEGORY_REMOVE,g,1,0,0)
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if tc and tc:IsRelateToEffect(e) and Duel.Remove(tc,POS_FACEUP,REASON_EFFECT)>0 and c:IsRelateToEffect(e) and c:IsFaceup() then
			c:CopyEffect(tc:GetOriginalCode(),RESET_EVENT|RESETS_STANDARD)
		end
	end)
	c:RegisterEffect(e1)
	--Mientras esté en Ataque, el rival recibe el daño de efectos de sus cartas que ibas a recibir tú
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e2:SetCode(EFFECT_REFLECT_DAMAGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetTargetRange(1,0)
	e2:SetCondition(function(e) return e:GetHandler():IsAttackPos() end)
	e2:SetValue(function(e,_,val,r,rp) return (r&REASON_EFFECT)~=0 and rp==1-e:GetHandlerPlayer() end)
	c:RegisterEffect(e2)
end
function s.ffilter(c,fc,sumtype,tp)
	return c:IsRace(RACE_DRAGON,fc,sumtype,tp) and c:IsType(TYPE_SYNCHRO,fc,sumtype,tp)
end
function s.mfilter(c,fc)
	return c:IsType(TYPE_SYNCHRO) and c:IsLocation(LOCATION_GRAVE) and c:GetReasonCard()==fc and c:IsAbleToRemove()
end
