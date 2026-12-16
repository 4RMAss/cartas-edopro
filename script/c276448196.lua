--Post Duelist Kingdom - Pre Battle City Arc (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
local GATE={25955164,98434877,62340868}
function s.initial_effect(c)
	--Se retira del Duelo al empezar (roba 1 si estaba en la mano); si ambos aceptan, se aplican las reglas
	aux.EnableExtraRules(c,s,s.init)
end
s.listed_names={25955164,98434877,62340868}
function s.init(c)
	s.sum={[0]=-1,[1]=-1}
	s.endmon={[0]=-1,[1]=-1}
	--Registro: quién invocó en cada turno y quién controlaba monstruos en su End Phase
	local g1=Effect.CreateEffect(c)
	g1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	g1:SetCode(EVENT_SUMMON_SUCCESS)
	g1:SetOperation(function(e,tp,eg) for tc in eg:Iter() do s.sum[tc:GetSummonPlayer()]=Duel.GetTurnCount() end end)
	Duel.RegisterEffect(g1,0)
	local g2=g1:Clone()
	g2:SetCode(EVENT_SPSUMMON_SUCCESS)
	Duel.RegisterEffect(g2,0)
	local g3=g1:Clone()
	g3:SetCode(EVENT_FLIP_SUMMON_SUCCESS)
	Duel.RegisterEffect(g3,0)
	local g4=Effect.CreateEffect(c)
	g4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	g4:SetCode(EVENT_PHASE+PHASE_END)
	g4:SetCountLimit(1)
	g4:SetOperation(function()
		local p=Duel.GetTurnPlayer()
		if Duel.GetFieldGroupCount(p,LOCATION_MZONE,0)>0 then s.endmon[p]=Duel.GetTurnCount() end
	end)
	Duel.RegisterEffect(g4,0)
	--● No hay ataques directos si en el turno anterior el rival no invocó, o no controlaba monstruos en su End Phase
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_CANNOT_DIRECT_ATTACK)
	e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e1:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e1:SetTarget(function(e,tc)
		local o=1-tc:GetControler()
		local prev=Duel.GetTurnCount()-1
		return not (s.sum[o]==prev and s.endmon[o]==prev)
	end)
	Duel.RegisterEffect(e1,0)
	--● Solo un monstruo puede declarar un ataque por turno ("Sanga of the Thunder", "Suijin" y "Kazejin" unidos cuentan como uno)
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_FIELD)
	e2:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e2:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e2:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e2:SetTarget(function(e,tc)
		local fid=s.attacker
		if not fid or s.atkturn~=Duel.GetTurnCount() or tc:GetFieldID()==fid then return false end
		if s.gate and tc:IsCode(table.unpack(GATE)) and s.united(tc:GetControler()) then return false end
		return true
	end)
	Duel.RegisterEffect(e2,0)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3:SetCode(EVENT_ATTACK_ANNOUNCE)
	e3:SetOperation(function()
		local a=Duel.GetAttacker()
		if s.atkturn~=Duel.GetTurnCount() then
			s.atkturn=Duel.GetTurnCount()
			s.attacker=a:GetFieldID()
			s.gate=a:IsCode(table.unpack(GATE)) and s.united(a:GetControler())
		end
	end)
	Duel.RegisterEffect(e3,0)
	--● Se puede Invocar de Modo Normal en Defensa boca arriba
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD)
	e4:SetCode(EFFECT_LIGHT_OF_INTERVENTION)
	e4:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_IGNORE_IMMUNE)
	e4:SetTargetRange(1,1)
	Duel.RegisterEffect(e4,0)
	--● Se pueden Invocar de Modo Normal o Colocar monstruos de cualquier Nivel sin Sacrificios
	local e5=Effect.CreateEffect(c)
	e5:SetDescription(aux.Stringid(id,0))
	e5:SetType(EFFECT_TYPE_FIELD)
	e5:SetCode(EFFECT_SUMMON_PROC)
	e5:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e5:SetTargetRange(LOCATION_HAND,LOCATION_HAND)
	e5:SetTarget(function(e,tc) return tc:IsLevelAbove(5) end)
	e5:SetCondition(function(e,tc,minc)
		if tc==nil then return true end
		return minc==0 and Duel.GetLocationCount(tc:GetControler(),LOCATION_MZONE)>0
	end)
	Duel.RegisterEffect(e5,0)
	local e6=e5:Clone()
	e6:SetCode(EFFECT_SET_PROC)
	Duel.RegisterEffect(e6,0)
	--● No se pueden ofrecer monstruos para una Invocación por Sacrificio
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_FIELD)
	e7:SetCode(EFFECT_UNRELEASABLE_SUM)
	e7:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e7:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e7:SetValue(1)
	Duel.RegisterEffect(e7,0)
	--● Las Magias colocadas pueden activarse en cualquier momento, excepto el turno en que se colocaron
	local e8=Effect.CreateEffect(c)
	e8:SetType(EFFECT_TYPE_FIELD)
	e8:SetCode(EFFECT_BECOME_QUICK)
	e8:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e8:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
	e8:SetTarget(function(e,tc) return tc:IsSpell() and tc:IsFacedown() and not tc:IsStatus(STATUS_SET_TURN) end)
	Duel.RegisterEffect(e8,0)
	local e9=Effect.CreateEffect(c)
	e9:SetType(EFFECT_TYPE_FIELD)
	e9:SetCode(EFFECT_CANNOT_ACTIVATE)
	e9:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_IGNORE_IMMUNE)
	e9:SetTargetRange(1,1)
	e9:SetValue(function(e,re)
		local rc=re:GetHandler()
		return re:IsHasType(EFFECT_TYPE_ACTIVATE) and rc:IsSpell() and rc:IsLocation(LOCATION_SZONE) and rc:IsStatus(STATUS_SET_TURN)
			and rc:IsFacedown()
	end)
	Duel.RegisterEffect(e9,0)
end
function s.united(p)
	for _,code in ipairs(GATE) do
		if not Duel.IsExistingMatchingCard(function(tc) return tc:IsFaceup() and tc:IsCode(code) end,p,LOCATION_MZONE,0,1,nil) then return false end
	end
	return true
end
