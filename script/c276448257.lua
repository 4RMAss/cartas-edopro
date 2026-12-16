--DMZ Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Al final del Damage Step, si atacó tu monstruo equipado con una Carta de Equipo: destierra esta carta de tu Cementerio;
	--destruye todas las cartas equipadas a ese monstruo y, si lo haces, puede atacar otra vez seguida
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_DAMAGE_STEP_END)
	e1:SetRange(LOCATION_GRAVE)
	e1:SetCondition(function(e,tp)
		local a=Duel.GetAttacker()
		return a and a:IsControler(tp) and a:IsRelateToBattle() and a:GetEquipCount()>0 and a:CanChainAttack()
	end)
	e1:SetCost(Cost.SelfBanish)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local g=Duel.GetAttacker():GetEquipGroup()
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,#g,0,0) end)
	e1:SetOperation(function(e)
		local a=Duel.GetAttacker()
		if not (a and a:IsRelateToBattle()) then return end
		if Duel.Destroy(a:GetEquipGroup(),REASON_EFFECT)>0 and a:CanChainAttack() then Duel.ChainAttack() end
	end)
	c:RegisterEffect(e1)
end
