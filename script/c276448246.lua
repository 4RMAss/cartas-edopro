--Oxygeddon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando es destruido en batalla con un monstruo de FUEGO o Piro: ambos jugadores reciben 800 de daño
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_BATTLE_DESTROYED)
	e1:SetCondition(function(e)
		local rc=e:GetHandler():GetReasonCard()
		return rc and (rc:IsAttribute(ATTRIBUTE_FIRE) or rc:IsRace(RACE_PYRO))
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,PLAYER_ALL,800) end)
	e1:SetOperation(function(e,tp)
		Duel.Damage(tp,800,REASON_EFFECT,true)
		Duel.Damage(1-tp,800,REASON_EFFECT,true)
		Duel.RDComplete()
	end)
	c:RegisterEffect(e1)
end
