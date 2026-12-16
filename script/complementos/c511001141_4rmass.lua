--Silent Magician LV0 (Anime) · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no lo reemplaza y no cambia su texto).
--Cuando su efecto le sube el ATK a 2500 o más, cambia a la imagen 600000243 (antes era la carta aparte 600000242).
--Sigue siendo "Silent Magician LV0" para las reglas y vuelve a su imagen original al dejar el campo.
local s,id=GetID()
local FORM=600000243
local base_initial_effect=s.initial_effect

local function setform(c,form)
	if c:GetOriginalCode()==form then return end
	c:Recreate(form,id)
	Duel.AdjustInstantly(c)
end
local function revert(c)
	if c:GetOriginalCode()==id then return end
	c:Recreate(id)
	Duel.AdjustInstantly(c)
end

function s.initial_effect(c)
	base_initial_effect(c)
	for _,eff in ipairs({c:GetOwnEffects()}) do
		if eff:GetCode()==EVENT_DRAW and eff:GetDescription()==aux.Stringid(id,0) then
			local op=eff:GetOperation()
			eff:SetOperation(function(e,...)
				op(e,...)
				local h=e:GetHandler()
				if h:IsFaceup() and h:IsLocation(LOCATION_MZONE) and h:GetAttack()>=2500 then setform(h,FORM) end
			end)
		end
	end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_LEAVE_FIELD_P)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e1:SetCondition(function(e) return e:GetHandler():GetOriginalCode()==FORM end)
	e1:SetOperation(function(e) revert(e:GetHandler()) end)
	c:RegisterEffect(e1)
end
