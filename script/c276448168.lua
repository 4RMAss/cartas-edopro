--Mutant Mindmaster (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando declara un ataque: puedes tomar el control de 1 monstruo boca arriba en Ataque del rival y atacar con él en vez
	--de con esta carta; se devuelve al rival al final de la Battle Phase
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_CONTROL)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_ATTACK_ANNOUNCE)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and s.filter(chkc) end
		if chk==0 then return Duel.IsExistingTarget(s.filter,tp,0,LOCATION_MZONE,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_CONTROL)
		local g=Duel.SelectTarget(tp,s.filter,tp,0,LOCATION_MZONE,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_CONTROL,g,1,0,0)
	end)
	e1:SetOperation(function(e,tp)
		local c=e:GetHandler()
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
		Duel.AdjustInstantly(tc)
		if Duel.GetControl(tc,tp,PHASE_BATTLE,1)==0 then return end
		--Esta carta no sigue con su ataque
		Duel.NegateAttack()
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_CANNOT_ATTACK)
		e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
		c:RegisterEffect(e1,true)
		--Ataca con el monstruo tomado
		if tc:CanAttack() and not tc:IsImmuneToEffect(e) then
			local ats=tc:GetAttackableTarget()
			if #ats>0 then
				Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATTACKTARGET)
				Duel.CalculateDamage(tc,ats:Select(tp,1,1,nil):GetFirst())
			elseif not tc:IsHasEffect(EFFECT_CANNOT_DIRECT_ATTACK) and Duel.GetFieldGroupCount(tp,0,LOCATION_MZONE)==0 then
				Duel.CalculateDamage(tc,nil)
			end
		end
	end)
	c:RegisterEffect(e1)
end
function s.filter(c)
	return c:IsPosition(POS_FACEUP_ATTACK) and c:IsControlerCanBeChanged()
end
