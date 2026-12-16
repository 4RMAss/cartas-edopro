--Blackwing - Boobytrap (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si esta carta colocada es destruida por un efecto: roba 1 carta; además, si controlas un "Blackwing", 1000 de daño al rival
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DRAW+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_DESTROYED)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
		local c=e:GetHandler()
		return r&REASON_EFFECT~=0 and c:IsPreviousLocation(LOCATION_SZONE) and c:IsPreviousPosition(POS_FACEDOWN)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,1) end)
	e1:SetOperation(function(e,tp)
		Duel.Draw(tp,1,REASON_EFFECT)
		if Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_BLACKWING) end,tp,LOCATION_MZONE,0,1,nil) then
			Duel.Damage(1-tp,1000,REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
	--Solo se usa colocada
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_ACTIVATE)
	e0:SetCode(EVENT_FREE_CHAIN)
	e0:SetCondition(aux.FALSE)
	c:RegisterEffect(e0)
end
s.listed_series={SET_BLACKWING}
