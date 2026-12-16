--Ancient Lamp (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Si controlas "La Jinn the Mystical Genie of the Lamp", cuando el rival declara un ataque: 1 otro monstruo del rival;
	--el atacante lo ataca a él (se hace el cálculo de daño) e invocas esta carta como Monstruo de Efecto
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetCondition(function(e,tp)
		return Duel.GetAttacker():IsControler(1-tp)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(97590747) end,tp,LOCATION_MZONE,0,1,nil)
	end)
	e1:SetTarget(s.target)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		s.reflect(e,tp)
		if c:IsRelateToEffect(e) and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsPlayerCanSpecialSummonMonster(tp,id,0,TYPE_MONSTER|TYPE_EFFECT|TYPE_TRAP,900,1400,3,RACE_SPELLCASTER,ATTRIBUTE_WIND) then
			c:AddMonsterAttribute(TYPE_EFFECT|TYPE_TRAP)
			Duel.SpecialSummon(c,1,tp,tp,true,false,POS_FACEUP)
		end
	end)
	c:RegisterEffect(e1)
	--Boca arriba en el campo como monstruo: cuando el rival declara un ataque, redirige el ataque a otro monstruo suyo
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_ATTACK_ANNOUNCE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetCondition(function(e,tp) return Duel.GetAttacker():IsControler(1-tp) end)
	e2:SetTarget(s.target)
	e2:SetOperation(s.reflect)
	c:RegisterEffect(e2)
end
s.listed_names={97590747}
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local a=Duel.GetAttacker()
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and chkc~=a end
	if chk==0 then return Duel.IsExistingTarget(nil,tp,0,LOCATION_MZONE,1,a) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
	Duel.SelectTarget(tp,nil,tp,0,LOCATION_MZONE,1,1,a)
end
function s.reflect(e,tp)
	local a=Duel.GetAttacker()
	local tc=Duel.GetFirstTarget()
	if not (a and a:IsRelateToBattle() and tc and tc:IsRelateToEffect(e) and tc:IsLocation(LOCATION_MZONE)) then return end
	if Duel.NegateAttack() and a:IsFaceup() and a:IsAttackPos() then Duel.CalculateDamage(a,tc) end
end
