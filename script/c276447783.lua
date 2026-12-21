--Spike Egg (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--En la End Phase del turno en que fue destruida en batalla o por un efecto: puedes invocar al azar 1 "Mystic Dragon",
	--"Mystic Knight" o "Mystic Magician" de tu Cementerio, ignorando sus condiciones de Invocación
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e0:SetCode(EVENT_DESTROYED)
	e0:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&(REASON_BATTLE|REASON_EFFECT)~=0 end)
	--(la marca no se borra al llegar al Cementerio o quedar desterrada: solo si vuelve al campo, a la mano o al Deck)
	e0:SetOperation(function(e) e:GetHandler():RegisterFlagEffect(id,RESET_EVENT|RESET_TOFIELD|RESET_TOHAND|RESET_TODECK|RESET_PHASE|PHASE_END,0,1) end)
	c:RegisterEffect(e0)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_PHASE+PHASE_END)
	e1:SetRange(LOCATION_GRAVE|LOCATION_REMOVED)
	e1:SetCountLimit(1)
	e1:SetCondition(function(e) return e:GetHandler():HasFlagEffect(id) end)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
--(Mystic Knight y Mystic Magician del servidor llevan el código de su versión base: 511009187 y 511009188)
local MYSTIC={511009186,511009187,511009188}
function s.filter(c,e,tp)
	return c:IsCode(table.unpack(MYSTIC)) and c:IsCanBeSpecialSummoned(e,0,tp,true,true)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
		and Duel.IsExistingMatchingCard(s.filter,tp,LOCATION_GRAVE,0,1,nil,e,tp) end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_GRAVE)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
	local g=Duel.GetMatchingGroup(aux.NecroValleyFilter(s.filter),tp,LOCATION_GRAVE,0,nil,e,tp)
	if #g==0 then return end
	local tc=g:RandomSelect(tp,1):GetFirst()
	if Duel.SpecialSummon(tc,0,tp,tp,true,true,POS_FACEUP)>0 then tc:CompleteProcedure() end
end
