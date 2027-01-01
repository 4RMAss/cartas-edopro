--Critical Tuning (Anime) · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no cambia su texto). Como en el anime (ARC-V 086), solo esta
--carta copia Tipo, Atributo, Nivel, ATK y DEF del monstruo elegido; el "C/C Critical Eye" pasa a ser Cantante con
--sus efectos negados, pero conserva su ATK (la del juego base le ponía también el ATK del monstruo elegido).
--Además, el monstruo Invocado por Sincronía ahora sí se destruye en la End Phase (en la del juego base no pasaba).
local s,id=GetID()
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if not (tc and tc:IsRelateToEffect(e) and tc:IsFaceup()) then return end
	local lv=tc:GetLevel()
	if lv<=0 then return end
	local clv=(lv<=4 and 1) or (lv<=6 and 3) or 5
	--El Nivel del objetivo pasa a ser 1, 3 o 5 hasta la End Phase
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_CHANGE_LEVEL)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	e1:SetValue(clv)
	tc:RegisterEffect(e1)
	if tc:IsImmuneToEffect(e1) or not c:IsRelateToEffect(e) then return end
	Duel.BreakEffect()
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local g=Duel.SelectMatchingCard(tp,s.ccfilter,tp,LOCATION_MZONE,0,1,1,nil,c,tc,clv,tp)
	if #g<=0 then
		g=Duel.SelectMatchingCard(tp,s.ccfilter2,tp,LOCATION_MZONE,0,1,1,nil)
		if #g<=0 then return end
	end
	Duel.HintSelection(g)
	local cc=g:GetFirst()
	--Esta carta pasa a ser un monstruo con el Tipo, Atributo, Nivel, ATK y DEF del objetivo
	c:SetStatus(STATUS_NO_LEVEL,false)
	local e2=Effect.CreateEffect(c)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_ADD_TYPE)
	e2:SetValue(TYPE_MONSTER)
	e2:SetReset(RESET_EVENT|RESETS_STANDARD)
	c:RegisterEffect(e2)
	local e3=e2:Clone()
	e3:SetCode(EFFECT_CHANGE_RACE)
	e3:SetValue(tc:GetRace())
	c:RegisterEffect(e3)
	local e4=e2:Clone()
	e4:SetCode(EFFECT_CHANGE_ATTRIBUTE)
	e4:SetValue(tc:GetAttribute())
	c:RegisterEffect(e4)
	local e5=e2:Clone()
	e5:SetCode(EFFECT_CHANGE_LEVEL)
	e5:SetValue(clv)
	c:RegisterEffect(e5)
	local e6=e2:Clone()
	e6:SetCode(EFFECT_SET_ATTACK_FINAL)
	e6:SetValue(tc:GetAttack())
	c:RegisterEffect(e6)
	local e7=e2:Clone()
	e7:SetCode(EFFECT_SET_DEFENSE_FINAL)
	e7:SetValue(tc:GetDefense())
	c:RegisterEffect(e7)
	--El "C/C Critical Eye" pasa a ser Cantante y sus efectos quedan negados
	local e8=e2:Clone()
	e8:SetValue(TYPE_TUNER)
	cc:RegisterEffect(e8)
	local e9=Effect.CreateEffect(c)
	e9:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e9:SetType(EFFECT_TYPE_SINGLE)
	e9:SetCode(EFFECT_DISABLE)
	e9:SetReset(RESET_EVENT|RESETS_STANDARD)
	cc:RegisterEffect(e9)
	local e10=e9:Clone()
	e10:SetCode(EFFECT_DISABLE_EFFECT)
	cc:RegisterEffect(e10)
	--Justo después: Invocación por Sincronía solo con esta carta y el "C/C Critical Eye"; se destruye en la End Phase
	local sg=Group.FromCards(c,cc)
	Duel.BreakEffect()
	local syng=Duel.GetMatchingGroup(Card.IsSynchroSummonable,tp,LOCATION_EXTRA,0,nil,nil,sg)
	if #syng>0 then
		c:CancelToGrave()
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local sc=syng:Select(tp,1,1,nil):GetFirst()
		s.destroy_at_end(c,sc,tp)
		Duel.SynchroSummon(tp,sc,nil,sg)
	end
end
--Cuando el monstruo queda Invocado (la Invocación se hace justo después de este efecto), se anota para destruirlo
--en la End Phase. Antes se anotaba mientras seguía en el Extra Deck y la marca se borraba al salir al campo.
function s.destroy_at_end(c,sc,tp)
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e0:SetCode(EVENT_SPSUMMON_SUCCESS)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetReset(RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD))
	e0:SetOperation(function(e)
		local h=e:GetHandler()
		local fid=h:GetFieldID()
		h:RegisterFlagEffect(51103052,RESET_EVENT|RESETS_STANDARD,0,1,fid)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
		e1:SetCode(EVENT_PHASE+PHASE_END)
		e1:SetCountLimit(1)
		e1:SetLabel(fid)
		e1:SetLabelObject(h)
		e1:SetCondition(s.descon)
		e1:SetOperation(s.desop)
		e1:SetReset(RESET_PHASE|PHASE_END)
		Duel.RegisterEffect(e1,tp)
		e:Reset()
	end)
	sc:RegisterEffect(e0,true)
end
