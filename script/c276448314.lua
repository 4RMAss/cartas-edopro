--Acceleration Zone (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
s.counter_place_list={0x91}
--"Speed World (Free Version)" avisa a todo el campo cuando alguien gana Contadores de Velocidad
local SPEED_GAIN=EVENT_CUSTOM+276448314
local ANY_SW={276448299,276448300,511600371,511600372,511600373,511600374,511001727}
function s.initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_COUNTER)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(SPEED_GAIN)
	e1:SetProperty(EFFECT_FLAG_DAMAGE_STEP)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	--el rival ganó contadores, y no por el efecto de "Speed World"
	return ep==1-tp and not (re and re:GetHandler():IsCode(table.unpack(ANY_SW)))
end

--pone ct Contadores de Velocidad en la Speed World de p (máx. 12)
function s.addspd(p,ct)
	local fc=Duel.GetFieldCard(p,LOCATION_FZONE,0)
	if not fc or not fc:IsFaceup() or ct<=0 then return end
	ct=math.min(ct,12-fc:GetCounter(0x91))
	if ct>0 then fc:AddCounter(0x91,ct) end
end

function s.activate(e,tp,eg,ep,ev,re,r,rp)
	s.addspd(tp,5)
end
