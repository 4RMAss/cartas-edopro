--Icy Crevasse (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Cuando un monstruo que controlas es destruido por un efecto del rival: destruye 1 monstruo que controle el rival e
	--inflige a su controlador daño igual al ATK original de ese monstruo
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_DESTROYED)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET+EFFECT_FLAG_DAMAGE_STEP+EFFECT_FLAG_DELAY)
	e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
		return rp==1-tp and (r&REASON_EFFECT)~=0
			and eg:IsExists(function(tc) return tc:IsPreviousControler(tp) and tc:IsPreviousLocation(LOCATION_MZONE) end,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
		if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) end
		if chk==0 then return Duel.IsExistingTarget(nil,tp,0,LOCATION_MZONE,1,nil) end
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
		local g=Duel.SelectTarget(tp,nil,tp,0,LOCATION_MZONE,1,1,nil)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,math.max(g:GetFirst():GetBaseAttack(),0))
	end)
	e1:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if not (tc and tc:IsRelateToEffect(e)) then return end
		local p=tc:GetControler()
		local atk=math.max(tc:GetBaseAttack(),0)
		if Duel.Destroy(tc,REASON_EFFECT)>0 and atk>0 then Duel.Damage(p,atk,REASON_EFFECT) end
	end)
	c:RegisterEffect(e1)
end
