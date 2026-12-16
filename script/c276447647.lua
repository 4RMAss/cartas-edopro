--Kuriboh (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Al ser elegido como objetivo de un ataque: puedes negar ese ataque; luego se destruye y recibes daño igual a su ATK
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_BE_BATTLE_TARGET)
	e1:SetOperation(s.atkop)
	c:RegisterEffect(e1)
	--Al ser elegido como objetivo por un efecto: cuando ese efecto se resuelva, se destruye y recibes daño igual a su ATK
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_BECOME_TARGET)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetCondition(function(e,tp,eg,ep,ev,re) return re and not re:IsHasType(EFFECT_TYPE_CONTINUOUS) end)
	e2:SetOperation(s.tgop)
	c:RegisterEffect(e2)
end
function s.boom(c,tp)
	local atk=math.max(c:GetAttack(),0)
	if Duel.Destroy(c,REASON_EFFECT)>0 and atk>0 then Duel.Damage(tp,atk,REASON_EFFECT) end
end
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if Duel.NegateAttack() and c:IsRelateToEffect(e) then
		Duel.BreakEffect()
		s.boom(c,tp)
	end
end
function s.tgop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local cid=Duel.GetChainInfo(ev,CHAININFO_CHAIN_ID)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_CHAIN_SOLVING)
	e1:SetLabel(cid)
	e1:SetOperation(function(e,tp,eg,ep,ev)
		if Duel.GetChainInfo(ev,CHAININFO_CHAIN_ID)~=e:GetLabel() then return end
		if c:IsOnField() and c:IsFaceup() then
			Duel.Hint(HINT_CARD,0,id)
			s.boom(c,c:GetControler())
		end
		e:Reset()
	end)
	e1:SetReset(RESET_CHAIN)
	Duel.RegisterEffect(e1,tp)
end
