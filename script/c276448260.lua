--Shuttleroid (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando es elegido como objetivo de un ataque: puedes desterrarlo; en tu segunda Standby Phase después se invoca en tu
	--campo e inflige 1000 de daño al rival
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_REMOVE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return e:GetHandler():IsAbleToRemove() end
		Duel.SetOperationInfo(0,CATEGORY_REMOVE,e:GetHandler(),1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		if not c:IsRelateToEffect(e) or Duel.Remove(c,POS_FACEUP,REASON_EFFECT)==0 then return end
		c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
		local e1=Effect.CreateEffect(c)
		e1:SetDescription(aux.Stringid(id,1))
		e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_DAMAGE)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
		e1:SetCode(EVENT_PHASE+PHASE_STANDBY)
		e1:SetCountLimit(1)
		e1:SetLabel(0)
		e1:SetLabelObject(c)
		e1:SetCondition(function(e,tp)
			if not Duel.IsTurnPlayer(tp) then return false end
			e:SetLabel(e:GetLabel()+1)
			return e:GetLabel()>=2 and e:GetLabelObject():HasFlagEffect(id)
		end)
		e1:SetOperation(function(e,tp)
			local tc=e:GetLabelObject()
			e:Reset()
			if tc:IsLocation(LOCATION_REMOVED) and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
				and Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)>0 then
				Duel.Damage(1-tp,1000,REASON_EFFECT)
			end
		end)
		Duel.RegisterEffect(e1,tp)
	end)
	c:RegisterEffect(e1)
end
