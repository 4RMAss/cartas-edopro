--Neo Galaxy-Eyes Photon Dragon (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	Xyz.AddProcedure(c,nil,8,3)
	c:EnableReviveLimit()
	--Si es Invocado por Xyz usando "Galaxy-Eyes Photon Dragon" como material: niega los efectos de todos los demás
	--monstruos que haya en ese momento en el campo
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetCode(EFFECT_MATERIAL_CHECK)
	e0:SetValue(function(e,c)
		e:GetLabelObject():SetLabel(c:GetMaterial():IsExists(Card.IsCode,1,nil,93717133) and 1 or 0)
	end)
	c:RegisterEffect(e0)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DISABLE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetCondition(function(e) return e:GetHandler():IsSummonType(SUMMON_TYPE_XYZ) and e:GetLabel()==1 end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		for tc in Duel.GetMatchingGroup(Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,c):Iter() do
			Duel.NegateRelatedChain(tc,RESET_TURN_SET)
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_DISABLE)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			tc:RegisterEffect(e1)
			local e2=e1:Clone()
			e2:SetCode(EFFECT_DISABLE_EFFECT)
			e2:SetValue(RESET_TURN_SET)
			tc:RegisterEffect(e2)
		end
	end)
	c:RegisterEffect(e1)
	e0:SetLabelObject(e1)
	--Quita 1 material: manda al Cementerio todos los materiales de los demás monstruos del campo; gana 500 ATK por cada uno
	--y puede atacar esa cantidad de veces en cada Battle Phase de este turno
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_ATKCHANGE)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCost(Cost.DetachFromSelf(1))
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return #s.mats(e:GetHandler(),tp)>0 end
	end)
	e2:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local g=s.mats(c,tp)
		if #g==0 then return end
		local ct=Duel.SendtoGrave(g,REASON_EFFECT)
		if ct>0 and c:IsRelateToEffect(e) and c:IsFaceup() then
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_UPDATE_ATTACK)
			e1:SetValue(ct*500)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			c:RegisterEffect(e1)
			local e2=Effect.CreateEffect(c)
			e2:SetType(EFFECT_TYPE_SINGLE)
			e2:SetCode(EFFECT_EXTRA_ATTACK)
			e2:SetValue(ct-1)
			e2:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			c:RegisterEffect(e2)
		end
	end)
	c:RegisterEffect(e2)
end
s.listed_names={93717133}
function s.mats(c,tp)
	local g=Group.CreateGroup()
	for tc in Duel.GetMatchingGroup(function(mc) return mc:GetOverlayCount()>0 end,tp,LOCATION_MZONE,LOCATION_MZONE,c):Iter() do
		g:Merge(tc:GetOverlayGroup())
	end
	return g
end
