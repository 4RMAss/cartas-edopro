--Break Hydradrive (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local SET_HYDRADRIVE=0x577
function s.initial_effect(c)
	--(Efecto Rápido) Si el rival activa una carta o efecto que ofrece monstruos mientras controlas un "Hydradrive": manda
	--esta carta de tu mano al Cementerio; niega la activación y, si lo haces, 800 de daño al rival
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_NEGATE+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_CHAINING)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
		if rp~=1-tp or not Duel.IsChainNegatable(ev) then return false end
		if not Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsSetCard(SET_HYDRADRIVE) end,tp,LOCATION_MZONE,0,1,nil) then return false end
		return re:IsHasCategory(CATEGORY_RELEASE) or Duel.GetOperationInfo(ev,CATEGORY_RELEASE) or s[0]==Duel.GetChainInfo(ev,CHAININFO_CHAIN_ID)
	end)
	e1:SetCost(Cost.SelfToGrave)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,800) end)
	e1:SetOperation(function(e,tp,eg,ep,ev)
		if Duel.NegateActivation(ev) then Duel.Damage(1-tp,800,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
	--Si monstruos "Hydradrive" son invocados de Modo Especial en tu campo mientras está en tu Cementerio: puedes invocarla
	--(se destierra cuando deja el campo)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_SPSUMMON_SUCCESS)
	e2:SetRange(LOCATION_GRAVE)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetCondition(function(e,tp,eg) return eg:IsExists(function(tc) return tc:IsControler(tp) and tc:IsSetCard(SET_HYDRADRIVE) end,1,e:GetHandler()) end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and c:IsCanBeSpecialSummoned(e,0,tp,false,false) end
		Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
	end)
	e2:SetOperation(function(e,tp)
		local c=e:GetHandler()
		if c:IsRelateToEffect(e) and Duel.SpecialSummonStep(c,0,tp,tp,false,false,POS_FACEUP) then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_LEAVE_FIELD_REDIRECT)
			e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
			e1:SetValue(LOCATION_REMOVED)
			e1:SetReset(RESET_EVENT|RESETS_REDIRECT)
			c:RegisterEffect(e1,true)
		end
		Duel.SpecialSummonComplete()
	end)
	c:RegisterEffect(e2)
	aux.GlobalCheck(s,function()
		s[0]=nil
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_RELEASE)
		ge1:SetOperation(function(e,tp,eg,ep,ev,re,r)
			local cid=Duel.GetCurrentChain()
			if (r&REASON_COST)~=0 and cid>0 then s[0]=Duel.GetChainInfo(cid,CHAININFO_CHAIN_ID) end
		end)
		Duel.RegisterEffect(ge1,0)
	end)
end
