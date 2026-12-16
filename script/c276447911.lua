--Muzurhythm the String Djinn (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Xyz.AddProcedure(c,nil,3,2)
	c:EnableReviveLimit()
	--Si batalla contra un Monstruo Xyz: quita 1 material; su ATK se duplica
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_ATKCHANGE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BATTLE_START)
	e1:SetCondition(function(e) local bc=e:GetHandler():GetBattleTarget() return bc and bc:IsFaceup() and bc:IsType(TYPE_XYZ) end)
	e1:SetCost(Cost.DetachFromSelf(1))
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		if c:IsRelateToEffect(e) and c:IsFaceup() then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_SET_ATTACK_FINAL)
			e1:SetValue(c:GetAttack()*2)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			c:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e1)
end
