--ZS - Vanish Sage (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando se destierra exactamente 1 monstruo que controlas (y ninguna otra carta): destierra esta carta del campo;
	--invoca ese monstruo y luego destierra los monstruos del campo con menos ATK que él
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_REMOVE)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_REMOVE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCondition(function(e,tp,eg)
		local tc=eg:GetFirst()
		return #eg==1 and tc~=e:GetHandler() and tc:IsPreviousLocation(LOCATION_MZONE) and tc:IsPreviousControler(tp) and tc:IsFaceup()
	end)
	e1:SetCost(Cost.SelfBanish)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local tc=eg:GetFirst()
		if chk==0 then return Duel.GetMZoneCount(tp,e:GetHandler())>0 and tc:IsCanBeSpecialSummoned(e,0,tp,false,false) end
		Duel.SetTargetCard(tc)
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,tc,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e) and Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)>0) then return end
		local g=Duel.GetMatchingGroup(function(mc) return mc:IsFaceup() and mc:GetAttack()<tc:GetAttack() and mc:IsAbleToRemove() end,tp,LOCATION_MZONE,LOCATION_MZONE,tc)
		if #g>0 then Duel.BreakEffect() Duel.Remove(g,POS_FACEUP,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
	--Una vez por turno, si controlas un monstruo "Utopic": roba 1 carta
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_DRAW)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1)
	e2:SetCondition(function(e,tp)
		return Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_UTOPIC) end,tp,LOCATION_MZONE,0,1,nil)
	end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return Duel.IsPlayerCanDraw(tp,1) end
		Duel.SetTargetPlayer(tp) Duel.SetTargetParam(1) Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,1) end)
	e2:SetOperation(function(e)
		local p,d=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER,CHAININFO_TARGET_PARAM)
		Duel.Draw(p,d,REASON_EFFECT)
	end)
	c:RegisterEffect(e2)
end
s.listed_series={SET_UTOPIC}
