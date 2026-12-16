--Counter Gate (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo del rival con 1500 o más ATK ataca directamente: niega el ataque y roba 1 carta; si es un
	--monstruo, puedes Invocarlo de Modo Normal
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DRAW+CATEGORY_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetCondition(function(e,tp)
		local a=Duel.GetAttacker()
		return a:IsControler(1-tp) and Duel.GetAttackTarget()==nil and a:IsAttackAbove(1500)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return Duel.IsPlayerCanDraw(tp,1) end
		Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,tp,1) end)
	e1:SetOperation(function(e,tp)
		if not Duel.NegateAttack() or Duel.Draw(tp,1,REASON_EFFECT)==0 then return end
		local tc=Duel.GetOperatedGroup():GetFirst()
		Duel.ConfirmCards(1-tp,tc)
		if tc:IsMonster() and tc:IsSummonable(true,nil) and Duel.SelectYesNo(tp,aux.Stringid(id,1)) then
			Duel.Summon(tp,tc,true,nil)
		else
			Duel.ShuffleHand(tp)
		end
	end)
	c:RegisterEffect(e1)
end
