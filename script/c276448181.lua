--Swamp Battleguard (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Gana 500 ATK por cada "Lava Battleguard" que controles
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetValue(function(e) return 500*Duel.GetMatchingGroupCount(function(tc) return tc:IsFaceup() and tc:IsCode(20394040) end,e:GetHandlerPlayer(),LOCATION_MZONE,0,nil) end)
	c:RegisterEffect(e1)
	--Combinación con "Lava Battleguard" (no puede ser negada): si un monstruo del rival ataca a "Lava Battleguard", el
	--ataque pasa a esta carta
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e2:SetCode(EVENT_BE_BATTLE_TARGET)
	e2:SetRange(LOCATION_MZONE)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetCondition(function(e,tp)
		local d=Duel.GetAttackTarget()
		return Duel.GetAttacker():IsControler(1-tp) and d and d:IsControler(tp) and d:IsCode(20394040) and d:IsFaceup() and e:GetHandler():IsFaceup()
	end)
	e2:SetOperation(function(e)
		local a=Duel.GetAttacker()
		if a:IsRelateToBattle() and not a:IsImmuneToEffect(e) then
			Duel.Hint(HINT_CARD,0,id)
			Duel.ChangeAttackTarget(e:GetHandler())
		end
	end)
	c:RegisterEffect(e2)
	--Si el atacante supera a esta carta y a "Lava Battleguard": no recibes daño por "Lava Battleguard", el daño por esta
	--carta pasa a ser la diferencia entre el ATK/DEF del atacante y el ATK original de esta carta, y se destruyen ambas
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e3:SetRange(LOCATION_MZONE)
	e3:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e3:SetCondition(function(e,tp)
		local c=e:GetHandler()
		local a=Duel.GetAttacker()
		if Duel.GetAttackTarget()~=c or not a:IsControler(1-tp) then return false end
		local lava=Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsCode(20394040) end,tp,LOCATION_MZONE,0,nil):GetFirst()
		return lava and s.beats(a,c) and s.beats(a,lava)
	end)
	e3:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local a=Duel.GetAttacker()
		local lava=Duel.GetMatchingGroup(function(tc) return tc:IsFaceup() and tc:IsCode(20394040) end,tp,LOCATION_MZONE,0,nil):GetFirst()
		Duel.Hint(HINT_CARD,0,id)
		local val=s.val(a)-math.max(c:GetBaseAttack(),0)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetCode(EVENT_PRE_BATTLE_DAMAGE)
		e1:SetOperation(function(e,tp,eg,ep) if ep==e:GetOwnerPlayer() then Duel.ChangeBattleDamage(ep,math.max(val,0)) end end)
		e1:SetReset(RESET_PHASE|PHASE_DAMAGE)
		Duel.RegisterEffect(e1,tp)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e2:SetCode(EVENT_BATTLED)
		e2:SetLabelObject(lava)
		e2:SetOperation(function(e)
			local lc=e:GetLabelObject()
			local g=Group.CreateGroup()
			if lc and lc:IsLocation(LOCATION_MZONE) then g:AddCard(lc) end
			if c:IsLocation(LOCATION_MZONE) and not c:IsStatus(STATUS_BATTLE_DESTROYED) then g:AddCard(c) end
			if #g>0 then Duel.Destroy(g,REASON_BATTLE) end
		end)
		e2:SetReset(RESET_PHASE|PHASE_DAMAGE)
		Duel.RegisterEffect(e2,tp)
	end)
	c:RegisterEffect(e3)
end
function s.val(a)
	return a:IsAttackPos() and a:GetAttack() or a:GetDefense()
end
function s.beats(a,tc)
	local v=s.val(a)
	if tc:IsAttackPos() then return v>tc:GetAttack() end
	return v>tc:GetDefense()
end
s.listed_names={20394040}
