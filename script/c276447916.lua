--Dark Tuner Dark Ape (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando se usa para una Invocación por Sincronía y es mandado al Cementerio: puedes robar 1 carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DRAW)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_MATERIAL)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r) return r==REASON_SYNCHRO and e:GetHandler():IsLocation(LOCATION_GRAVE) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return Duel.IsPlayerCanDraw(tp,1) end
		Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,1) end)
	e1:SetOperation(function(e,tp) Duel.Draw(tp,1,REASON_EFFECT) end)
	c:RegisterEffect(e1)
end
