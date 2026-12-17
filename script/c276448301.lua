--Ogre of the Scarlet Sorrow (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
--Basado en los scripts oficiales de Project Ignis (EDOPro), con licencia AGPL-3.0.
local s,id=GetID()
--Basado en "Ogre of the Scarlet Sorrow" (82670878); en el anime su ATK/DEF es el daño de batalla del primer ataque directo
--y el monstruo que declaró el segundo ataque directo pasa a atacar a esta carta.
function s.initial_effect(c)
	--Invocar de Modo Especial desde la mano cuando el rival declara un segundo ataque directo en la misma Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_CUSTOM+id)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
	aux.GlobalCheck(s,function()
		--s[p]: ataques directos declarados contra p este turno; s.dmg[p]: daño de batalla del primero
		s[0]=0
		s[1]=0
		s.dmg={[0]=0,[1]=0}
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_ATTACK_ANNOUNCE)
		ge1:SetOperation(s.check)
		Duel.RegisterEffect(ge1,0)
		local ge2=Effect.CreateEffect(c)
		ge2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge2:SetCode(EVENT_ATTACK_DISABLED)
		ge2:SetOperation(s.check2)
		Duel.RegisterEffect(ge2,0)
		local ge3=Effect.CreateEffect(c)
		ge3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge3:SetCode(EVENT_BATTLE_DAMAGE)
		ge3:SetOperation(s.check3)
		Duel.RegisterEffect(ge3,0)
		aux.AddValuesReset(function()
			s[0]=0
			s[1]=0
			s.dmg={[0]=0,[1]=0}
		end)
	end)
end
function s.check(e,tp,eg,ep,ev,re,r,rp)
	local tc=eg:GetFirst()
	if Duel.GetAttackTarget()==nil then
		local p=1-tc:GetControler()
		s[p]=s[p]+1
		if s[p]==1 then
			tc:RegisterFlagEffect(id,RESETS_STANDARD_PHASE_END,0,1)
		elseif s[p]==2 then
			Duel.RaiseEvent(tc,EVENT_CUSTOM+id,e,0,0,0,0)
		end
	end
end
function s.check2(e,tp,eg,ep,ev,re,r,rp)
	local tc=eg:GetFirst()
	if tc:GetFlagEffect(id)~=0 and Duel.GetAttackTarget()~=nil then
		s[1-tc:GetControler()]=s[1-tc:GetControler()]-1
	end
end
--daño de batalla del primer ataque directo de este turno
function s.check3(e,tp,eg,ep,ev,re,r,rp)
	if Duel.GetAttackTarget()==nil and s[ep]==1 then s.dmg[ep]=ev end
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsTurnPlayer(1-tp) and Duel.GetAttackTarget()==nil and s[tp]==2
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
		and c:IsCanBeSpecialSummoned(e,0,tp,false,false) end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) or Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)==0 then return end
	--su ATK y DEF pasan a ser el daño de batalla que recibiste de ese ataque directo
	local val=s.dmg[tp]
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SET_ATTACK_FINAL)
	e1:SetValue(val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD_DISABLE)
	c:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_SET_DEFENSE_FINAL)
	c:RegisterEffect(e2)
	--el monstruo que declaró el segundo ataque directo pasa a atacar a esta carta
	local a=Duel.GetAttacker()
	if a and a:IsControler(1-tp) and a:IsRelateToBattle() and not a:IsImmuneToEffect(e) then
		Duel.ChangeAttackTarget(c)
	end
end
