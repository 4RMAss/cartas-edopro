--Blackwing - Etesian of Two Swords (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si un "Blackwing" que controlas batalla contra un monstruo del rival y el rival sigue controlando ese monstruo al final
	--del Damage Step: manda esta carta de tu mano al Cementerio; inflige daño igual al ATK de ese "Blackwing"
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_DAMAGE_STEP_END)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,tp)
		local mc,oc=Duel.GetBattleMonster(tp)
		return mc and oc and mc:IsSetCard(SET_BLACKWING) and mc:IsRelateToBattle() and oc:IsRelateToBattle() and oc:IsControler(1-tp)
	end)
	e1:SetCost(Cost.SelfToGrave)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local mc=Duel.GetBattleMonster(tp)
		if chk==0 then return mc:GetAttack()>0 end
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,mc:GetAttack())
	end)
	e1:SetOperation(function(e,tp)
		local mc=Duel.GetBattleMonster(tp)
		if mc and mc:IsFaceup() and mc:GetAttack()>0 then Duel.Damage(1-tp,mc:GetAttack(),REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
s.listed_series={SET_BLACKWING}
