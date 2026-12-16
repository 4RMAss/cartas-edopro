--Garmr of the Nordic Beasts (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si batalla contra un monstruo de Nivel 4 o menor, después del cálculo de daño: puedes devolver ese monstruo y esta
	--carta a la mano
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOHAND)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BATTLED)
	e1:SetCondition(function(e) local bc=e:GetHandler():GetBattleTarget() return bc and bc:IsLevelBelow(4) and bc:IsRelateToBattle() end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		local bc=c:GetBattleTarget()
		if chk==0 then return bc:IsAbleToHand() end
		Duel.SetOperationInfo(0,CATEGORY_TOHAND,Group.FromCards(c,bc),2,0,0)
	end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		local bc=c:GetBattleTarget()
		local g=Group.CreateGroup()
		if bc and bc:IsRelateToBattle() then g:AddCard(bc) end
		if c:IsRelateToEffect(e) then g:AddCard(c) end
		if #g>0 then Duel.SendtoHand(g,nil,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
