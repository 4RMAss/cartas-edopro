--Dimension Reflector (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--1 monstruo atacante del rival; destierra 2 Lanzadores de Conjuros que controles para invocar esta carta en Ataque
	--(Lanzador de Conjuros/OSCURIDAD/Nivel 4/ATK 0/DEF 0). Su ATK y DEF son el ATK del atacante; al invocarse inflige ese
	--daño al rival
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local f=function(tc) return tc:IsFaceup() and tc:IsRace(RACE_SPELLCASTER) and tc:IsAbleToRemoveAsCost() end
		if chk==0 then return Duel.IsExistingMatchingCard(f,tp,LOCATION_MZONE,0,2,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
		Duel.Remove(Duel.SelectMatchingCard(tp,f,tp,LOCATION_MZONE,0,2,2,nil),POS_FACEUP,REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		local a=Duel.GetAttacker()
		if chkc then return chkc==a end
		if chk==0 then return a:IsCanBeEffectTarget(e) and Duel.GetMZoneCount(tp,nil)>=0
			and Duel.IsPlayerCanSpecialSummonMonster(tp,id,0,TYPE_MONSTER|TYPE_EFFECT|TYPE_TRAP,0,0,4,RACE_SPELLCASTER,ATTRIBUTE_DARK,POS_FACEUP_ATTACK) end
		Duel.SetTargetCard(a)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,e:GetHandler(),1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local a=Duel.GetFirstTarget()
		if not c:IsRelateToEffect(e) or Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
		local atk=(a and a:IsRelateToEffect(e) and a:IsFaceup()) and a:GetAttack() or 0
		c:AddMonsterAttribute(TYPE_EFFECT|TYPE_TRAP)
		if Duel.SpecialSummonStep(c,1,tp,tp,true,false,POS_FACEUP_ATTACK) then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_SET_BASE_ATTACK)
			e1:SetValue(atk)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD&~RESET_TOFIELD)
			c:RegisterEffect(e1,true)
			local e2=e1:Clone()
			e2:SetCode(EFFECT_SET_BASE_DEFENSE)
			c:RegisterEffect(e2,true)
		end
		if Duel.SpecialSummonComplete()>0 and c:GetAttack()>0 then
			Duel.Damage(1-tp,c:GetAttack(),REASON_EFFECT)
		end
	end)
	c:RegisterEffect(e1)
end
