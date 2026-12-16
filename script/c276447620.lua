--Destiny Hero - Diamond Dude (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
function s.initial_effect(c)
	--Una vez por turno: revela la carta de arriba de tu Deck; si es una Magia, mándala al Cementerio y en la
	--Main Phase de tu siguiente turno puedes activar su efecto; si no, ponla al fondo del Deck
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DECKDES)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetFieldGroupCount(tp,LOCATION_DECK,0)>0 end
	Duel.SetPossibleOperationInfo(0,CATEGORY_TOGRAVE,nil,1,tp,LOCATION_DECK)
end
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	if Duel.GetFieldGroupCount(tp,LOCATION_DECK,0)==0 then return end
	Duel.ConfirmDecktop(tp,1)
	local tc=Duel.GetDecktopGroup(tp,1):GetFirst()
	if tc:IsSpell() then
		Duel.DisableShuffleCheck()
		Duel.SendtoGrave(tc,REASON_EFFECT|REASON_REVEAL)
		local ae=tc:GetActivateEffect()
		--los efectos de las Magias de Campo y Continuas no se activan
		if tc:IsLocation(LOCATION_GRAVE) and ae and not tc:IsType(TYPE_FIELD|TYPE_CONTINUOUS|TYPE_EQUIP) then
			local e1=Effect.CreateEffect(tc)
			e1:SetDescription(aux.Stringid(id,1))
			e1:SetType(EFFECT_TYPE_IGNITION)
			e1:SetCountLimit(1)
			e1:SetRange(LOCATION_GRAVE)
			e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_CONTROL|RESET_PHASE|PHASE_END|RESET_SELF_TURN&~RESET_TOFIELD,2)
			e1:SetCondition(function(e) return e:GetHandler():GetTurnID()~=Duel.GetTurnCount() end)
			e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
				local fc=e:GetHandler():GetActivateEffect():GetCost()
				if chk==0 then return not fc or fc(e,tp,eg,ep,ev,re,r,rp,0) end
				if fc then fc(e,tp,eg,ep,ev,re,r,rp,1) end
			end)
			e1:SetTarget(s.spelltg)
			e1:SetOperation(s.spellop)
			tc:RegisterEffect(e1)
		end
	else
		Duel.MoveToDeckBottom(tc)
	end
end
function s.spelltg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local ae=e:GetHandler():GetActivateEffect()
	local ftg=ae:GetTarget()
	if chkc then return ftg and ftg(e,tp,eg,ep,ev,re,r,rp,0,chkc) end
	if chk==0 then
		local fcon=ae:GetCondition()
		return (not fcon or fcon(e,tp,eg,ep,ev,re,r,rp)) and (not ftg or ftg(e,tp,eg,ep,ev,re,r,rp,0))
	end
	e:SetProperty(ae:IsHasProperty(EFFECT_FLAG_CARD_TARGET) and EFFECT_FLAG_CARD_TARGET or 0)
	e:SetCategory(ae:GetCategory())
	if ftg then ftg(e,tp,eg,ep,ev,re,r,rp,1) end
end
function s.spellop(e,tp,eg,ep,ev,re,r,rp)
	local fop=e:GetHandler():GetActivateEffect():GetOperation()
	if fop then fop(e,tp,eg,ep,ev,re,r,rp) end
end
