--Morphtronic Staplen (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--● En Ataque: el rival no puede elegir otro monstruo como objetivo de un ataque
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(0,LOCATION_MZONE)
	e1:SetCondition(function(e) return e:GetHandler():IsAttackPos() end)
	e1:SetValue(function(e,tc) return tc~=e:GetHandler() end)
	c:RegisterEffect(e1)
	--● En Ataque: si es destruida en batalla, el monstruo que la destruyó pierde 300 ATK
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_ATKCHANGE)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e2:SetCode(EVENT_BATTLE_DESTROYED)
	e2:SetCondition(function(e) return e:GetHandler():IsPreviousPosition(POS_ATTACK) end)
	e2:SetOperation(function(e)
		local rc=e:GetHandler():GetReasonCard()
		if rc and rc:IsRelateToBattle() and rc:IsFaceup() then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_UPDATE_ATTACK)
			e1:SetValue(-300)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD)
			rc:RegisterEffect(e1)
		end
	end)
	c:RegisterEffect(e2)
	--● En Defensa: no puede ser destruida en batalla
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e3:SetCondition(function(e) return e:GetHandler():IsDefensePos() end)
	e3:SetValue(1)
	c:RegisterEffect(e3)
	--● En Defensa: si batalla, después del cálculo de daño cambia la posición de esta carta, del monstruo con que batalló y de otro monstruo del campo
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,1))
	e4:SetCategory(CATEGORY_POSITION)
	e4:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e4:SetCode(EVENT_BATTLED)
	e4:SetCondition(function(e) local c=e:GetHandler() return c:IsDefensePos() and c:GetBattleTarget()~=nil end)
	e4:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local bc=c:GetBattleTarget()
		local g=Group.CreateGroup()
		if c:IsRelateToBattle() then g:AddCard(c) end
		if bc and bc:IsRelateToBattle() then g:AddCard(bc) end
		local og=Duel.GetMatchingGroup(Card.IsCanChangePosition,tp,LOCATION_MZONE,LOCATION_MZONE,g)
		if #og>0 then
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_POSCHANGE)
			g:Merge(og:Select(tp,1,1,nil))
		end
		if #g>0 then Duel.ChangePosition(g,POS_FACEUP_DEFENSE,POS_FACEUP_DEFENSE,POS_FACEUP_ATTACK,POS_FACEUP_ATTACK) end
	end)
	c:RegisterEffect(e4)
end
