--Brilliant Fusion (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Invoca por Fusión 1 Monstruo de Fusión "Gem-Knight" usando monstruos de tu Deck como materiales; su ATK y DEF pasan a ser 0
	local e1=Fusion.CreateSummonEff({handler=c,fusfilter=aux.FilterBoolFunction(Card.IsSetCard,SET_GEM_KNIGHT),
		matfilter=aux.FALSE,extrafil=s.extrafil,stage2=s.stage2,extratg=s.extratg})
	c:RegisterEffect(e1)
	--Una vez por turno: manda 1 Magia de tu mano al Cementerio; el ATK y DEF de ese monstruo vuelven a ser los originales
	--hasta tu siguiente Standby Phase
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_ATKCHANGE+CATEGORY_DEFCHANGE+CATEGORY_TOGRAVE)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_SZONE)
	e2:SetCountLimit(1)
	e2:SetCondition(function(e) return e:GetHandler():GetFirstCardTarget()~=nil end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.spellfilter,tp,LOCATION_HAND,0,1,nil) end
		Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,nil,1,tp,LOCATION_HAND)
	end)
	e2:SetOperation(function(e,tp)
		local c=e:GetHandler()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
		local g=Duel.SelectMatchingCard(tp,s.spellfilter,tp,LOCATION_HAND,0,1,1,nil)
		if #g==0 or Duel.SendtoGrave(g,REASON_EFFECT)==0 then return end
		local tc=c:GetFirstCardTarget()
		if not (c:IsRelateToEffect(e) and tc and tc:IsFaceup()) then return end
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(tc:GetBaseAttack())
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_STANDBY|RESET_SELF_TURN)
		tc:RegisterEffect(e1)
		local e2=e1:Clone()
		e2:SetCode(EFFECT_SET_DEFENSE_FINAL)
		e2:SetValue(tc:GetBaseDefense())
		tc:RegisterEffect(e2)
	end)
	c:RegisterEffect(e2)
	--Si esta carta deja el campo: destruye ese monstruo
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_LEAVE_FIELD)
	e3:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e3:SetOperation(function(e)
		local tc=e:GetHandler():GetFirstCardTarget()
		if tc and tc:IsLocation(LOCATION_MZONE) then Duel.Destroy(tc,REASON_EFFECT) end
	end)
	c:RegisterEffect(e3)
	--Si ese monstruo deja el campo: destruye esta carta
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e4:SetCode(EVENT_LEAVE_FIELD)
	e4:SetRange(LOCATION_SZONE)
	e4:SetCondition(function(e,tp,eg)
		local c=e:GetHandler()
		return c:HasFlagEffect(id) and eg:IsExists(function(tc) return tc:HasFlagEffect(id) and tc:GetFlagEffectLabel(id)==c:GetFieldID() end,1,nil)
	end)
	e4:SetOperation(function(e) Duel.Destroy(e:GetHandler(),REASON_EFFECT) end)
	c:RegisterEffect(e4)
end
s.listed_series={SET_GEM_KNIGHT}
function s.extrafil(e,tp,mg1)
	return Duel.GetMatchingGroup(Fusion.IsMonsterFilter(Card.IsAbleToGrave),tp,LOCATION_DECK,0,nil)
end
function s.extratg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,nil,0,tp,LOCATION_DECK)
end
function s.stage2(e,tc,tp,sg,chk)
	local c=e:GetHandler()
	if chk==0 then
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_SET_ATTACK_FINAL)
		e1:SetValue(0)
		e1:SetReset(RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD))
		tc:RegisterEffect(e1)
		local e2=e1:Clone()
		e2:SetCode(EFFECT_SET_DEFENSE_FINAL)
		tc:RegisterEffect(e2)
	end
	if chk==1 and c:IsRelateToEffect(e) and c:IsLocation(LOCATION_SZONE) then
		c:SetCardTarget(tc)
		c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
		tc:RegisterFlagEffect(id,RESET_EVENT|(RESETS_STANDARD&~(RESET_LEAVE|RESET_TOGRAVE|RESET_REMOVE|RESET_TOHAND|RESET_TODECK)),0,1,c:GetFieldID())
	end
end
function s.spellfilter(c)
	return c:IsSpell() and c:IsAbleToGrave()
end
