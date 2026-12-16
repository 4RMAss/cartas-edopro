--Hate Buster (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un Demonio que controlas es elegido como objetivo de un ataque: destruye el atacante y ese monstruo tuyo; daño
	--al rival igual al ATK de su monstruo destruido
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker():IsControler(1-tp) and d and d:IsControler(tp) and d:IsFaceup() and d:IsRace(RACE_FIEND)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,Group.FromCards(Duel.GetAttacker(),Duel.GetAttackTarget()),2,0,0) end)
	e1:SetOperation(function(e,tp)
		local a,d=Duel.GetAttacker(),Duel.GetAttackTarget()
		local g=Group.CreateGroup()
		if a and a:IsRelateToBattle() then g:AddCard(a) end
		if d and d:IsRelateToBattle() then g:AddCard(d) end
		local atk=(a and a:IsFaceup()) and a:GetAttack() or 0
		if Duel.Destroy(g,REASON_EFFECT)>0 and a and a:IsLocation(LOCATION_GRAVE|LOCATION_REMOVED|LOCATION_EXTRA) and atk>0 then
			Duel.Damage(1-tp,atk,REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
end
