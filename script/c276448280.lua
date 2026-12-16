--Reflect Bounder (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--El monstruo que la ataca recibe su propio ATK reflejado: su controlador recibe daño igual a ese ATK; después se
	--destruye esta carta
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_BATTLE_CONFIRM)
	e1:SetCondition(function(e) local a=Duel.GetAttacker() return Duel.GetAttackTarget()==e:GetHandler() and a and a:IsFaceup() end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		local a=Duel.GetAttacker()
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,a:GetControler(),a:GetAttack()) end)
	e1:SetOperation(function(e)
		local c=e:GetHandler()
		local a=Duel.GetAttacker()
		if not (a and a:IsRelateToBattle() and a:IsFaceup()) then return end
		if Duel.Damage(a:GetControler(),math.max(a:GetAttack(),0),REASON_EFFECT)>0 then
			c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_DAMAGE,0,1)
		end
	end)
	c:RegisterEffect(e1)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_DESTROY)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e2:SetCode(EVENT_BATTLED)
	e2:SetCondition(function(e) return e:GetHandler():HasFlagEffect(id) end)
	e2:SetOperation(function(e)
		local c=e:GetHandler()
		if c:IsRelateToBattle() then Duel.Destroy(c,REASON_EFFECT) end
	end)
	c:RegisterEffect(e2)
end
