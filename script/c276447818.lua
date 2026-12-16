--Castle of Dark Illusions (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Tus demás monstruos quedan ocultos en la oscuridad: los monstruos del rival no pueden atacarlos y los efectos del
	--rival no pueden elegirlos; no se aplica si el rival controla "Swords of Revealing Light" boca arriba
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_BE_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(LOCATION_MZONE,0)
	e1:SetCondition(s.dark)
	e1:SetTarget(function(e,tc) return tc~=e:GetHandler() end)
	e1:SetValue(aux.imval1)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_CANNOT_BE_EFFECT_TARGET)
	e2:SetValue(aux.tgoval)
	c:RegisterEffect(e2)
	--La primera vez que fuera a ser destruido mientras el rival controla "Swords of Revealing Light": no se destruye,
	--pero se destruye en cuanto el rival deje de controlarla
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EFFECT_DESTROY_REPLACE)
	e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local c=e:GetHandler()
		if chk==0 then return not s.dark(e) and not c:HasFlagEffect(id) and not c:IsReason(REASON_REPLACE) end
		c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
		return true
	end)
	c:RegisterEffect(e3)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e4:SetCode(EVENT_ADJUST)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCondition(function(e) return e:GetHandler():HasFlagEffect(id) and s.dark(e) end)
	e4:SetOperation(function(e) Duel.Destroy(e:GetHandler(),REASON_EFFECT) end)
	c:RegisterEffect(e4)
end
s.listed_names={72302403}
function s.dark(e)
	return not Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(72302403) end,e:GetHandlerPlayer(),0,LOCATION_ONFIELD,1,nil)
end
