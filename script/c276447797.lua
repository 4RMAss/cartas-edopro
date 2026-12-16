--Mirror Force Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--Se invoca con "The Fang of Critias"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	c:RegisterEffect(e0)

	--Al inicio del Damage Step, si batalla contra un monstruo del rival con ATK igual o mayor: el rival recibe daño de
	--batalla igual a la suma de las diferencias con sus monstruos de menos ATK, y luego se destruyen todos sus monstruos
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DAMAGE+CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_BATTLE_START)
	e1:SetCondition(function(e,tp)
		local c=e:GetHandler()
		local bc=c:GetBattleTarget()
		return bc and bc:IsControler(1-tp) and bc:IsFaceup() and bc:GetAttack()>=c:GetAttack()
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local g=Duel.GetFieldGroup(tp,0,LOCATION_MZONE)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,#g,0,0) end)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
s.material_trap=44095762
s.listed_names={11082056,44095762}
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not (c:IsRelateToEffect(e) and c:IsFaceup()) then return end
	local atk=c:GetAttack()
	local dam=0
	for tc in Duel.GetMatchingGroup(Card.IsFaceup,tp,0,LOCATION_MZONE,nil):Iter() do
		if tc:GetAttack()<atk then dam=dam+atk-tc:GetAttack() end
	end
	if dam>0 then Duel.Damage(1-tp,dam,REASON_BATTLE) end
	Duel.Destroy(Duel.GetFieldGroup(tp,0,LOCATION_MZONE),REASON_EFFECT)
end
