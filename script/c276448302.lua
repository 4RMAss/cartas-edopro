--Maiden in Love (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Texto del anime: no puede ser destruida en batalla mientras esté boca arriba en Posición de Ataque;
--pone 1 Contador de Doncella (0x1090, el mismo de "Maiden in Love") al monstruo del rival que la ataque.
local COUNTER_MAIDEN=0x1090
s.counter_place_list={COUNTER_MAIDEN}
function s.initial_effect(c)
	--No puede ser destruida en batalla mientras esté boca arriba en Posición de Ataque
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e1:SetCondition(function(e) return e:GetHandler():IsPosition(POS_FACEUP_ATTACK) end)
	e1:SetValue(1)
	c:RegisterEffect(e1)
	--Pon 1 Contador de Doncella al monstruo del rival que ataque a esta carta (después del cálculo de daño)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_COUNTER)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e2:SetProperty(EFFECT_FLAG_DAMAGE_STEP)
	e2:SetCode(EVENT_BATTLED)
	e2:SetCondition(s.ctcon)
	e2:SetTarget(s.cttg)
	e2:SetOperation(s.ctop)
	c:RegisterEffect(e2)
end
function s.ctcon(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	return Duel.GetAttackTarget()==e:GetHandler() and a and a:IsControler(1-tp)
end
function s.cttg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_COUNTER,Duel.GetAttacker(),1,0,COUNTER_MAIDEN)
end
function s.ctop(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	if a and a:IsRelateToBattle() and a:IsFaceup() and a:IsControler(1-tp) then
		a:AddCounter(COUNTER_MAIDEN,1)
	end
end
