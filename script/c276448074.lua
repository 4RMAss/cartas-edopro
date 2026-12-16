--Neo-Spacian Twinkle Moss (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--No puede ser invocado de Modo Especial excepto con "NEX"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(function(e,se) return se and se:GetHandler():IsCode(81913510) end)
	c:RegisterEffect(e0)
	--Cuando ataca o es atacado: roba 1 carta y revélala; Monstruo: termina la Battle Phase; Magia: puedes cambiar su
	--ataque a un ataque directo; Trampa: pasa a Defensa
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DRAW)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(function(e) local c=e:GetHandler() return c==Duel.GetAttacker() or c==Duel.GetAttackTarget() end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return not e:GetHandler():HasFlagEffect(id) end
		e:GetHandler():RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE,0,1)
		Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,1)
	end)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EVENT_BE_BATTLE_TARGET)
	c:RegisterEffect(e2)
end
s.listed_names={81913510}
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if Duel.Draw(tp,1,REASON_EFFECT)==0 then return end
	local tc=Duel.GetOperatedGroup():GetFirst()
	Duel.ConfirmCards(1-tp,tc)
	if tc:IsMonster() then
		Duel.SkipPhase(Duel.GetTurnPlayer(),PHASE_BATTLE,RESET_PHASE|PHASE_BATTLE_STEP,1)
	elseif tc:IsSpell() then
		if c==Duel.GetAttacker() and c:IsRelateToEffect(e) and c:IsFaceup() and not c:IsHasEffect(EFFECT_CANNOT_DIRECT_ATTACK)
			and Duel.SelectYesNo(tp,aux.Stringid(id,2)) then
			Duel.ChangeAttackTarget(nil)
		end
	elseif c:IsRelateToEffect(e) and c:IsFaceup() and c:IsAttackPos() then
		Duel.ChangePosition(c,POS_FACEUP_DEFENSE)
	end
	Duel.ShuffleHand(tp)
end
