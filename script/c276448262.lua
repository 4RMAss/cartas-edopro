--Card of Last Will (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
Duel.EnableUnofficialProc(PROC_STATS_CHANGED)
function s.initial_effect(c)
	--Cuando el ATK de un monstruo que controlas pasa a ser 0: roba hasta tener 5 cartas en tu mano
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DRAW)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(511000883)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_DAMAGE_STEP)
	e1:SetCondition(function(e,tp,eg) return eg:IsExists(s.cfilter,1,nil,tp) end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local ct=Duel.GetFieldGroupCount(tp,LOCATION_HAND,0)
		if chk==0 then return ct<5 and Duel.IsPlayerCanDraw(tp,5-ct) end
		Duel.SetTargetPlayer(tp)
		Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,5-ct)
	end)
	e1:SetOperation(function(e)
		local p=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER)
		local ct=Duel.GetFieldGroupCount(p,LOCATION_HAND,0)
		if ct<5 then Duel.Draw(p,5-ct,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
function s.cfilter(c,tp)
	local prev=c:HasFlagEffect(284) and c:GetFlagEffectLabel(284) or 0
	return c:IsControler(tp) and prev>0 and c:GetAttack()<=0
end
