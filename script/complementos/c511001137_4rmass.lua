--Silent Swordsman LV0 (Anime) · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no lo reemplaza y no cambia su texto).
--Cambia de imagen según el ATK que gana por su propio efecto (antes era la carta aparte 600000244):
--  • +1000 → 600000245 · +2000 → 600000246 · +3000 → 600000247 · +4000 o más → 600000248
--  • Sigue siendo "Silent Swordsman LV0" para las reglas durante todo el duelo.
--  • Vuelve a su imagen original si pierde lo ganado por su efecto (deja el campo o se coloca boca abajo).
local s,id=GetID()
local FORM1=600000244 --las formas son 600000245 a 600000248
local MAXFORM=4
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
--Forma según las veces que resolvió su efecto (+500 cada una): 2 → +1000, 4 → +2000, 6 → +3000, 8 → +4000
local function update(c)
	local lv=c:GetFlagEffectLabel(id) or 0
	local f=math.min(lv//2,MAXFORM)
	if f>0 then setform(c,FORM1+f) end
end

function s.initial_effect(c)
	base_initial_effect(c)
	for _,eff in ipairs({c:GetOwnEffects()}) do
		if eff:GetCode()==EVENT_PHASE+PHASE_STANDBY and eff:GetDescription()==aux.Stringid(id,0) then
			local op=eff:GetOperation()
			eff:SetOperation(function(e,...)
				op(e,...)
				local h=e:GetHandler()
				if h:IsFaceup() and h:IsLocation(LOCATION_MZONE) then update(h) end
			end)
		end
	end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_LEAVE_FIELD_P)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e1:SetCondition(function(e) return e:GetHandler():GetOriginalCode()~=id end)
	e1:SetOperation(function(e) revert(e:GetHandler()) end)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EVENT_CHANGE_POS)
	e2:SetCondition(function(e) local h=e:GetHandler() return h:IsFacedown() and h:GetOriginalCode()~=id end)
	c:RegisterEffect(e2)
end
