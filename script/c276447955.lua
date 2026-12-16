--Gravity Collapse (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Ofrece 1 Monstruo de Sincronía: niega la Invocación de un monstruo del rival con menos ATK que él y destrúyelo
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DISABLE_SUMMON+CATEGORY_DESTROY)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_SUMMON)
	e1:SetCondition(function(e,tp,eg) return Duel.GetCurrentChain()==0 and eg:IsExists(Card.IsSummonPlayer,1,nil,1-tp) end)
	e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local atk=eg:GetMaxGroup(Card.GetAttack):GetFirst():GetAttack()
		local f=function(tc) return tc:IsType(TYPE_SYNCHRO) and tc:GetAttack()>atk end
		if chk==0 then return Duel.CheckReleaseGroupCost(tp,f,1,false,nil,nil) end
		Duel.Release(Duel.SelectReleaseGroupCost(tp,f,1,1,false,nil,nil),REASON_COST)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_DISABLE_SUMMON,eg,#eg,0,0)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,eg,#eg,0,0)
	end)
	e1:SetOperation(function(e,tp,eg)
		Duel.NegateSummon(eg)
		Duel.Destroy(eg,REASON_EFFECT)
	end)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EVENT_FLIP_SUMMON)
	c:RegisterEffect(e2)
	local e3=e1:Clone()
	e3:SetCode(EVENT_SPSUMMON)
	c:RegisterEffect(e3)
end
