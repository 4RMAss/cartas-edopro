--Landstar Shot (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local SET_LANDSTAR=0x533
function s.initial_effect(c)
	aux.AddEquipProcedure(c,nil,aux.FilterBoolFunction(Card.IsSetCard,SET_LANDSTAR))
	--Gana 600 ATK
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_EQUIP)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(600)
	c:RegisterEffect(e1)
	--Si el monstruo equipado ataca: el objetivo del ataque pierde 400 ATK
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_BATTLE_START)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCondition(function(e)
		local ec=e:GetHandler():GetEquipTarget()
		return ec and Duel.GetAttacker()==ec and Duel.GetAttackTarget()~=nil
	end)
	e2:SetOperation(function(e)
		local d=Duel.GetAttackTarget()
		if d and d:IsRelateToBattle() and d:IsFaceup() then
			Duel.Hint(HINT_CARD,0,id)
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_UPDATE_ATTACK)
			e1:SetValue(-400)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			d:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e2)
	--Si el monstruo equipado destruye un monstruo en batalla y lo manda al Cementerio: gana 500 ATK
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_BATTLE_DESTROYING)
	e3:SetRange(LOCATION_SZONE)
	e3:SetCondition(function(e,tp,eg)
		local ec=e:GetHandler():GetEquipTarget()
		if not (ec and eg:IsContains(ec)) then return false end
		local bc=ec:GetBattleTarget()
		return bc and bc:IsLocation(LOCATION_GRAVE) and bc:IsReason(REASON_BATTLE)
	end)
	e3:SetOperation(function(e)
		local ec=e:GetHandler():GetEquipTarget()
		if not ec then return end
		Duel.Hint(HINT_CARD,0,id)
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_UPDATE_ATTACK)
		e1:SetValue(500)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		ec:RegisterEffect(e1)
	end)
	c:RegisterEffect(e3)
end
