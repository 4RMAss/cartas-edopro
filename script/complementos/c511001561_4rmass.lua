--Nightmare Tri-Mirror (Anime) · complemento solo del servidor Anime Server by 4RMAss
--Script: 4RMAss · Anime Server by 4RMAss
--Se carga encima del script de la carta del juego (no lo reemplaza y no cambia su texto) y la deja como la versión
--del server (antes era la carta aparte 276447413):
--  • Invoca tantos "Copy Token" como pueda (hasta los monstruos que el rival invocó este turno de otra forma que por
--    Invocación Normal o Colocación), aunque no tenga zonas para todos.
--  • Los Copy Tokens copian ATK, DEF, Nivel, Tipo y Atributo originales del monstruo elegido y solo no pueden
--    atacar el turno en que se invocan.
local s,id=GetID()
local TOKEN=id+1 --"Copy Token"
local FLAG=276447413 --cuenta propia de este complemento de los monstruos invocados este turno (no Normal)
local base_initial_effect=s.initial_effect

local function cancopy(tc,tp)
	return Duel.IsPlayerCanSpecialSummonMonster(tp,TOKEN,0,TYPES_TOKEN,tc:GetTextAttack(),tc:GetTextDefense(),
		tc:GetOriginalLevel(),tc:GetOriginalRace(),tc:GetOriginalAttribute())
end
local function filter(c,tp)
	return c:IsFaceup() and c:GetOriginalLevel()>0 and cancopy(c,tp)
end
local function target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and filter(chkc,tp) end
	if chk==0 then return Duel.GetFlagEffect(1-tp,FLAG)>0 and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
		and Duel.IsExistingTarget(filter,tp,LOCATION_MZONE,0,1,nil,tp) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	Duel.SelectTarget(tp,filter,tp,LOCATION_MZONE,0,1,1,nil,tp)
	Duel.SetOperationInfo(0,CATEGORY_TOKEN,nil,1,0,0)
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,0,0)
end
local function activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() or not cancopy(tc,tp) then return end
	local ct=math.min(Duel.GetFlagEffect(1-tp,FLAG),Duel.GetLocationCount(tp,LOCATION_MZONE))
	if ct>1 and Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ct=1 end
	local reset=RESET_EVENT|(RESETS_STANDARD&~RESET_TOFIELD)
	for _=1,ct do
		local token=Duel.CreateToken(tp,TOKEN)
		local vals={{EFFECT_SET_BASE_ATTACK,tc:GetTextAttack()},{EFFECT_SET_BASE_DEFENSE,tc:GetTextDefense()},
			{EFFECT_CHANGE_LEVEL,tc:GetOriginalLevel()},{EFFECT_CHANGE_RACE,tc:GetOriginalRace()},
			{EFFECT_CHANGE_ATTRIBUTE,tc:GetOriginalAttribute()}}
		for _,v in ipairs(vals) do
			local e1=Effect.CreateEffect(c)
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(v[1])
			e1:SetValue(v[2])
			e1:SetReset(reset)
			token:RegisterEffect(e1,true)
		end
		if Duel.SpecialSummonStep(token,0,tp,tp,false,false,POS_FACEUP) then
			local e2=Effect.CreateEffect(c)
			e2:SetDescription(3206)
			e2:SetType(EFFECT_TYPE_SINGLE)
			e2:SetProperty(EFFECT_FLAG_CLIENT_HINT)
			e2:SetCode(EFFECT_CANNOT_ATTACK)
			e2:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
			token:RegisterEffect(e2,true)
		end
	end
	Duel.SpecialSummonComplete()
end

function s.initial_effect(c)
	base_initial_effect(c)
	--Cuenta los monstruos que cada jugador Invoca de Modo Especial o por Volteo este turno
	if not s.global_check_4rmass then
		s.global_check_4rmass=true
		local ge1=Effect.CreateEffect(c)
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_SPSUMMON_SUCCESS)
		ge1:SetOperation(function(e,tp,eg)
			for tc in eg:Iter() do Duel.RegisterFlagEffect(tc:GetSummonPlayer(),FLAG,RESET_PHASE|PHASE_END,0,1) end
		end)
		Duel.RegisterEffect(ge1,0)
		local ge2=ge1:Clone()
		ge2:SetCode(EVENT_FLIP_SUMMON_SUCCESS)
		Duel.RegisterEffect(ge2,0)
	end
	for _,eff in ipairs({c:GetOwnEffects()}) do
		if eff:IsHasType(EFFECT_TYPE_ACTIVATE) then
			eff:SetProperty(EFFECT_FLAG_CARD_TARGET)
			eff:SetTarget(target)
			eff:SetOperation(activate)
		end
	end
end
