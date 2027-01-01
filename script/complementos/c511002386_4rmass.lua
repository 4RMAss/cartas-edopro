--Film Magician (Anime) · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no cambia su texto) y la deja como en el anime (ARC-V 086, 091):
--  • No puede ser destruido en batalla.
--  • Si es atacado por un monstruo del rival, durante el cálculo de daño: puedes hacer que su ATK y DEF pasen a ser
--    el ATK del monstruo del rival con el que combate, solo durante ese cálculo de daño.
--  (La del juego base se activaba al empezar el Damage Step también al atacar, y solo le cambiaba el ATK.)
local s,id=GetID()
function s.initial_effect(c)
	--No puede ser destruido en batalla
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e1:SetValue(1)
	c:RegisterEffect(e1)
	--Si es atacado por un monstruo del rival, en el cálculo de daño: su ATK y DEF pasan a ser el ATK del atacante
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(26593852,0))
	e2:SetCategory(CATEGORY_ATKCHANGE+CATEGORY_DEFCHANGE)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e2:SetCondition(s.atkcon)
	e2:SetOperation(s.atkop)
	c:RegisterEffect(e2)
end
function s.atkcon(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	return Duel.GetAttackTarget()==e:GetHandler() and a and a:IsControler(1-tp)
end
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local a=Duel.GetAttacker()
	if not (c:IsRelateToBattle() and c:IsFaceup() and a and a:IsRelateToBattle()) then return end
	local atk=a:GetAttack()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SET_ATTACK_FINAL)
	e1:SetValue(atk)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE_CAL)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_SET_DEFENSE_FINAL)
	c:RegisterEffect(e2)
end
