--Doom Accelerator (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
s.counter_place_list={0x91}
function s.initial_effect(c)
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_COUNTER)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_BATTLE_DAMAGE)
	e1:SetCondition(s.condition)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	return ep==tp and a and a:IsControler(1-tp)
end

--pone ct Contadores de Velocidad en la Speed World de p (máx. 12)
function s.addspd(p,ct)
	local fc=Duel.GetFieldCard(p,LOCATION_FZONE,0)
	if not fc or not fc:IsFaceup() or ct<=0 then return end
	ct=math.min(ct,12-fc:GetCounter(0x91))
	if ct>0 then fc:AddCounter(0x91,ct) end
end

function s.activate(e,tp,eg,ep,ev,re,r,rp)
	--los contadores que el daño de este combate le quitó a tu "Speed World (Free Version)" vuelven
	local back=0
	for _,v in ipairs({Duel.GetFlagEffectLabel(tp,id)}) do back=back+v end
	Duel.ResetFlagEffect(tp,id)
	--y ganas 1 por cada 500 de daño de batalla
	s.addspd(tp,back+math.floor(ev/500))
end
