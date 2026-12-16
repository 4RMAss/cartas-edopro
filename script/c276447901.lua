--Xyz Double Back (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un Monstruo Xyz que controlas es destruido, si no controlas otros monstruos: invoca ese Monstruo Xyz y 1
	--monstruo de tu Cementerio con ATK igual o menor; se destruyen en la End Phase de tu siguiente turno
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_DESTROYED)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp,eg)
		return Duel.GetFieldGroupCount(tp,LOCATION_MZONE,0)==0 and eg:IsExists(s.xfilter,1,nil,tp)
	end)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.xfilter(c,tp)
	return c:IsPreviousControler(tp) and c:IsPreviousLocation(LOCATION_MZONE) and c:IsPreviousPosition(POS_FACEUP)
		and c:IsType(TYPE_XYZ) and c:IsLocation(LOCATION_GRAVE)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return false end
	local xg=eg:Filter(s.xfilter,nil,tp):Filter(Card.IsCanBeSpecialSummoned,nil,e,0,tp,false,false)
	xg=xg:Filter(Card.IsCanBeEffectTarget,nil,e)
	if chk==0 then return #xg>0 and Duel.GetLocationCount(tp,LOCATION_MZONE)>1 and not Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT)
		and xg:IsExists(function(xc) return Duel.IsExistingTarget(s.mfilter,tp,LOCATION_GRAVE,0,1,xc,e,tp,xc:GetAttack()) end,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local xc=xg:FilterSelect(tp,function(x) return Duel.IsExistingTarget(s.mfilter,tp,LOCATION_GRAVE,0,1,x,e,tp,x:GetAttack()) end,1,1,nil):GetFirst()
	Duel.SetTargetCard(xc)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local g=Duel.SelectTarget(tp,s.mfilter,tp,LOCATION_GRAVE,0,1,1,xc,e,tp,xc:GetAttack())
	g:AddCard(xc)
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,g,2,0,0)
end
function s.mfilter(c,e,tp,atk)
	return c:IsMonster() and c:IsAttackBelow(atk) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetTargetCards(e)
	if #g==0 or Duel.GetLocationCount(tp,LOCATION_MZONE)<#g or (#g>1 and Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT)) then return end
	if Duel.SpecialSummon(g,0,tp,tp,false,false,POS_FACEUP)==0 then return end
	local og=Duel.GetOperatedGroup()
	og:KeepAlive()
	for tc in og:Iter() do tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1) end
	local turn=Duel.IsTurnPlayer(tp) and Duel.GetTurnCount()+2 or Duel.GetTurnCount()+1
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_PHASE+PHASE_END)
	e1:SetCountLimit(1)
	e1:SetLabel(turn)
	e1:SetCondition(function(e) return Duel.GetTurnCount()==e:GetLabel() end)
	e1:SetOperation(function(e)
		local dg=og:Filter(Card.HasFlagEffect,nil,id)
		if #dg>0 then Duel.Hint(HINT_CARD,0,id) Duel.Destroy(dg,REASON_EFFECT) end
		og:DeleteGroup()
		e:Reset()
	end)
	Duel.RegisterEffect(e1,tp)
end
