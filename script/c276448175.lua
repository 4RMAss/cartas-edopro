--Exploder Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando es destruido y mandado al Cementerio: puedes destruir el monstruo que lo destruyó
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_TO_GRAVE)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCondition(function(e) local rc=s.killer(e:GetHandler()) return rc~=nil end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local rc=s.killer(e:GetHandler())
		Duel.SetTargetCard(rc)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,rc,1,0,0) end)
	e1:SetOperation(function(e)
		local tc=Duel.GetFirstTarget()
		if tc and tc:IsRelateToEffect(e) then Duel.Destroy(tc,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
	--No recibes daño de batalla de los ataques en que participa esta carta
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_AVOID_BATTLE_DAMAGE)
	e2:SetValue(1)
	c:RegisterEffect(e2)
end
function s.killer(c)
	if not c:IsReason(REASON_DESTROY) then return nil end
	local rc
	if c:IsReason(REASON_BATTLE) then rc=c:GetReasonCard()
	else
		local re=c:GetReasonEffect()
		rc=re and re:GetHandler()
	end
	if rc and rc:IsLocation(LOCATION_MZONE) and rc:IsMonster() then return rc end
	return nil
end
