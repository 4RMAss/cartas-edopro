--Infinite Feast (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--En el turno en que un Monstruo de Sincronía equipado a un "Meklord Emperor" que controlas fue mandado al Cementerio:
	--equípalo a un "Meklord Emperor" boca arriba que controles; luego 600 de daño al rival por cada vez que se equipó un
	--Monstruo de Sincronía a un "Meklord Emperor" tuyo este turno, y ganas 600 LP
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_EQUIP+CATEGORY_DAMAGE+CATEGORY_RECOVER)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.sfilter,tp,LOCATION_GRAVE,0,1,nil)
			and Duel.IsExistingMatchingCard(s.mfilter,tp,LOCATION_MZONE,0,1,nil) and Duel.GetLocationCount(tp,LOCATION_SZONE)>0 end
		Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,1,tp,LOCATION_GRAVE)
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
	aux.GlobalCheck(s,function()
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_LEAVE_FIELD_P)
		ge1:SetOperation(function(e,tp,eg)
			for tc in eg:Iter() do
				local ec=tc:GetEquipTarget()
				if tc:IsType(TYPE_SYNCHRO) and ec and ec:IsSetCard(SET_MEKLORD_EMPEROR) then
					tc:RegisterFlagEffect(id,RESET_PHASE|PHASE_END,0,1,ec:GetControler())
				end
			end
		end)
		Duel.RegisterEffect(ge1,0)
		local ge2=Effect.CreateEffect(c)
		ge2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge2:SetCode(EVENT_EQUIP)
		ge2:SetOperation(function(e,tp,eg)
			for tc in eg:Iter() do
				local ec=tc:GetEquipTarget()
				if tc:IsType(TYPE_SYNCHRO) and ec and ec:IsSetCard(SET_MEKLORD_EMPEROR) then
					Duel.RegisterFlagEffect(ec:GetControler(),id,RESET_PHASE|PHASE_END,0,1)
				end
			end
		end)
		Duel.RegisterEffect(ge2,0)
	end)
end
s.listed_series={SET_MEKLORD_EMPEROR}
function s.sfilter(c,tp)
	return c:IsType(TYPE_SYNCHRO) and c:HasFlagEffect(id) and (not tp or c:GetFlagEffectLabel(id)==tp)
end
function s.mfilter(c)
	return c:IsFaceup() and c:IsSetCard(SET_MEKLORD_EMPEROR)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local mc=Duel.SelectMatchingCard(tp,s.mfilter,tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
	if not mc then return end
	local g=Duel.GetMatchingGroup(aux.NecroValleyFilter(s.sfilter),tp,LOCATION_GRAVE,0,nil)
	local ft=Duel.GetLocationCount(tp,LOCATION_SZONE)
	if #g>ft then Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP) g=g:Select(tp,ft,ft,nil) end
	for tc in g:Iter() do
		if Duel.Equip(tp,tc,mc,false,true) then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_EQUIP_LIMIT)
			e1:SetValue(function(e,ec) return ec==e:GetLabelObject() end)
			e1:SetLabelObject(mc)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			tc:RegisterEffect(e1)
		end
	end
	Duel.EquipComplete()
	local ct=Duel.GetFlagEffect(tp,id)
	if ct>0 then
		Duel.BreakEffect()
		Duel.Damage(1-tp,ct*600,REASON_EFFECT,true)
		Duel.Recover(tp,600,REASON_EFFECT,true)
		Duel.RDComplete()
	end
end
