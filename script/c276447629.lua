--Burning Land (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Elige 1 Dragón boca arriba que controles que pueda atacar: ataca 1 Magia de Campo boca arriba del rival
	--(la destruye) o ataca a la vez a todos los monstruos del rival; ese monstruo no puede atacar este turno
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.filter(c)
	return c:IsFaceup() and c:IsRace(RACE_DRAGON) and c:CanAttack() and not c:IsHasEffect(EFFECT_CANNOT_ATTACK)
end
function s.ffilter(c)
	return c:IsFaceup() and c:IsFieldSpell()
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.filter(chkc) end
	local b1=Duel.IsExistingMatchingCard(s.ffilter,tp,0,LOCATION_FZONE,1,nil)
	local b2=Duel.GetFieldGroupCount(tp,0,LOCATION_MZONE)>0
	if chk==0 then return Duel.IsMainPhase() and (b1 or b2) and Duel.IsExistingTarget(s.filter,tp,LOCATION_MZONE,0,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	Duel.SelectTarget(tp,s.filter,tp,LOCATION_MZONE,0,1,1,nil)
	local op=Duel.SelectEffect(tp,{b1,aux.Stringid(id,0)},{b2,aux.Stringid(id,1)})
	e:SetLabel(op)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
	local atk=tc:GetAttack()
	if e:GetLabel()==1 then
		local g=Duel.GetMatchingGroup(s.ffilter,tp,0,LOCATION_FZONE,nil)
		Duel.Destroy(g,REASON_EFFECT)
	else
		--ataca a la vez a todos los monstruos del rival
		local g=Duel.GetFieldGroup(tp,0,LOCATION_MZONE)
		local dg,dam=Group.CreateGroup(),0
		for mc in g:Iter() do
			if mc:IsFacedown() or mc:IsDefensePos() then
				if mc:GetDefense()<atk then dg:AddCard(mc) end
			elseif mc:GetAttack()<atk then
				dg:AddCard(mc)
				dam=dam+atk-mc:GetAttack()
			end
		end
		if #dg>0 then Duel.Destroy(dg,REASON_EFFECT) end
		if dam>0 then Duel.Damage(1-tp,dam,REASON_EFFECT) end
	end
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetDescription(aux.Stringid(id,2))
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CLIENT_HINT)
	e1:SetCode(EFFECT_CANNOT_ATTACK)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	tc:RegisterEffect(e1)
end
