--Roulette Spider (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Paga la mitad de tus LP: el monstruo con más ATK del campo ataca a lo que señale la flecha de la ruleta
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCost(Cost.PayLP(1/2))
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,1,nil) end
	end)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetMatchingGroup(Card.IsFaceup,tp,LOCATION_MZONE,LOCATION_MZONE,nil)
	if #g==0 then return end
	local mg=g:GetMaxGroup(Card.GetAttack)
	local a=mg:GetFirst()
	if #mg>1 then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		a=mg:Select(tp,1,1,nil):GetFirst()
	end
	Duel.HintSelection(a)
	--la flecha: otro monstruo del campo o uno de los jugadores, al azar
	local others=Duel.GetMatchingGroup(aux.TRUE,tp,LOCATION_MZONE,LOCATION_MZONE,a)
	local n=#others+2
	local k=Duel.GetRandomNumber(1,n)
	if k<=#others then
		local list={}
		for tc in others:Iter() do list[#list+1]=tc end
		local tc=list[k]
		Duel.HintSelection(tc)
		if tc:IsFacedown() then Duel.ChangePosition(tc,POS_FACEUP_DEFENSE) end
		Duel.CalculateDamage(a,tc)
	else
		local p=(k==n) and a:GetControler() or 1-a:GetControler()
		Duel.Damage(p,a:GetAttack(),REASON_BATTLE)
	end
end
