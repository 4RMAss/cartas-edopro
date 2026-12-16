--Dragon Piper (Manga)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Una vez por turno, cuando pasa a Posición de Ataque: puedes poner en tu campo 1 Dragón atrapado por un "Dragon Capture
	--Jar" (1 Dragón boca arriba del rival mientras haya un "Dragon Capture Jar" boca arriba en el campo)
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_CONTROL)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_CHANGE_POS)
	e1:SetCountLimit(1)
	e1:SetCondition(function(e)
		local c=e:GetHandler()
		return c:IsAttackPos() and not c:IsPreviousPosition(POS_ATTACK)
			and Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(50045299) end,0,LOCATION_ONFIELD,LOCATION_ONFIELD,1,nil)
	end)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.IsExistingMatchingCard(s.filter,tp,0,LOCATION_MZONE,1,nil) end
		Duel.SetOperationInfo(0,CATEGORY_CONTROL,nil,1,1-tp,LOCATION_MZONE)
	end)
	e1:SetOperation(function(e,tp)
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_CONTROL)
		local tc=Duel.SelectMatchingCard(tp,s.filter,tp,0,LOCATION_MZONE,1,1,nil):GetFirst()
		if tc then Duel.HintSelection(tc) Duel.GetControl(tc,tp) end
	end)
	c:RegisterEffect(e1)
end
s.listed_names={50045299}
function s.filter(c)
	return c:IsFaceup() and c:IsRace(RACE_DRAGON) and c:IsControlerCanBeChanged()
end
