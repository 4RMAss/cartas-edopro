--Meteor of Destruction (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--1000 de daño al rival; luego puedes obligar a 1 monstruo en Ataque del rival a atacar a su controlador o a ti
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,1000) end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.filter(c)
	return c:IsFaceup() and c:IsAttackPos()
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	Duel.Damage(1-tp,1000,REASON_EFFECT)
	if Duel.GetLP(1-tp)<=0 or not Duel.IsExistingMatchingCard(s.filter,tp,0,LOCATION_MZONE,1,nil)
		or not Duel.SelectYesNo(tp,aux.Stringid(id,2)) then return end
	Duel.BreakEffect()
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local a=Duel.SelectMatchingCard(tp,s.filter,tp,0,LOCATION_MZONE,1,1,nil):GetFirst()
	Duel.HintSelection(a)
	--a quién ataca: a su controlador (tu rival) o a ti
	local op=Duel.SelectOption(tp,aux.Stringid(id,1),aux.Stringid(id,0))
	local p=(op==0) and (1-tp) or tp
	local g=Duel.GetMatchingGroup(aux.TRUE,p,LOCATION_MZONE,0,a)
	if #g==0 then
		Duel.Damage(p,a:GetAttack(),REASON_BATTLE)
	else
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACKTARGET)
		local d=g:Select(tp,1,1,nil):GetFirst()
		Duel.CalculateDamage(a,d)
	end
end
