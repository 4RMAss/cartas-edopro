--Script: 4RMAss · Anime Server by 4RMAss
--The Seal of Orichalcos (Anime)
if not GetID then function GetID() return self_table,self_code end end
local s,id=GetID()
local FLAG_MOVED=id  -- marca para monstruos que están en la zona S/T por este efecto
local FLAG_CLONED=id+400  -- marca para monstruos a los que ya se les copiaron sus efectos para la zona S/T
local FLAG_DEFHINT=id+500  -- aviso en la carta: está en Posición de Defensa (el juego la dibuja derecha en la zona S/T)
--efecto del motor 4RMAss (core/orichalcos-ataque-zona-mt.patch): el monstruo puede atacar y ser tributado
--desde la zona S/T, y solo se le puede atacar si su dueño no tiene monstruos en la Zona de Monstruos
local EFFECT_SZONE_ATTACK=276447239
--"The Fang of Critias", "The Eye of Timaeus" y "The Claw of Hermos" (oficiales; las
--versiones Anime los llevan como alias, así que IsCode las reconoce también)
local CARD_CRITIAS,CARD_TIMAEUS,CARD_HERMOS=11082056,1784686,46232525
function s.initial_effect(c)
	--activate
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
	--cannot be destroyed by card effects
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetCode(EFFECT_INDESTRUCTABLE_EFFECT)
	e2:SetValue(1)
	c:RegisterEffect(e2)
	--cannot be negated
	local e2b=Effect.CreateEffect(c)
	e2b:SetType(EFFECT_TYPE_SINGLE)
	e2b:SetCode(EFFECT_CANNOT_DISABLE)
	c:RegisterEffect(e2b)
	local e2c=e2b:Clone()
	e2c:SetCode(EFFECT_CANNOT_DISEFFECT)
	c:RegisterEffect(e2c)
	--all monsters you control gain 500 ATK (also the ones in your Spell & Trap Zone)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_UPDATE_ATTACK)
	e3:SetRange(LOCATION_SZONE)
	e3:SetTargetRange(LOCATION_MZONE|LOCATION_SZONE,0)
	e3:SetTarget(function(e,c) return c:IsLocation(LOCATION_MZONE) or c:GetFlagEffect(FLAG_MOVED)>0 end)
	e3:SetValue(500)
	c:RegisterEffect(e3)
	--invocar monstruos a la zona S/T y moverlos ahí
	s.addmove(c)
	--registro global: Critias y Hermos no guardan sus materiales en la carta que crean,
	--así que se apunta aquí qué cartas mandaron al Cementerio para crearla
	aux.GlobalCheck(s,function()
		s.matmap={}
		local ge1=Effect.GlobalEffect()
		ge1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge1:SetCode(EVENT_TO_GRAVE)
		ge1:SetOperation(s.pendop)
		Duel.RegisterEffect(ge1,0)
		local ge2=ge1:Clone()
		ge2:SetCode(EVENT_CHAIN_SOLVED)
		ge2:SetOperation(s.mapop)
		Duel.RegisterEffect(ge2,0)
		local ge3=Effect.GlobalEffect()
		ge3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
		ge3:SetCode(EVENT_ADJUST)
		ge3:SetOperation(s.grantop)
		Duel.RegisterEffect(ge3,0)
	end)
end
s.listed_names={CARD_CRITIAS,CARD_TIMAEUS,CARD_HERMOS}
--efectos de invocar y mover monstruos a la zona S/T; también se le dan a
--"Orichalcos Deuteros" y "Orichalcos Tritos" mientras estén boca arriba en la Zona de Campo
function s.addmove(c,reset)
	--During your Main Phase: move any number of monsters from your Monster Zone to your Spell & Trap Zone
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,0))
	e4:SetType(EFFECT_TYPE_IGNITION)
	e4:SetRange(LOCATION_SZONE)
	e4:SetTarget(s.movetg)
	e4:SetOperation(s.moveop)
	if reset then e4:SetReset(reset) end
	c:RegisterEffect(e4)
	--You can Summon monsters to your Spell & Trap Zones: right after you Summon them, you can put them there
	--(es un efecto que se activa, así los efectos de "cuando se invoca" del monstruo no se pierden)
	local e5=Effect.CreateEffect(c)
	e5:SetDescription(aux.Stringid(id,1))
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e5:SetCode(EVENT_SUMMON_SUCCESS)
	e5:SetProperty(EFFECT_FLAG_DELAY)
	e5:SetRange(LOCATION_SZONE)
	e5:SetCondition(s.sumcon)
	e5:SetTarget(s.sumtg)
	e5:SetOperation(s.sumop)
	if reset then e5:SetReset(reset) end
	c:RegisterEffect(e5)
	local e6=e5:Clone()
	e6:SetCode(EVENT_SPSUMMON_SUCCESS)
	c:RegisterEffect(e6)
	--aviso de Posición de Defensa en los monstruos de la zona S/T
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e7:SetCode(EVENT_CHANGE_POS)
	e7:SetRange(LOCATION_SZONE)
	e7:SetOperation(function(e,tp,eg) for tc in eg:Iter() do s.poshint(tc) end end)
	if reset then e7:SetReset(reset) end
	c:RegisterEffect(e7)
end
--"Orichalcos Deuteros" y "Orichalcos Tritos" copian el script del Sello oficial, que no
--tiene estos efectos; aquí se les añaden cuando están boca arriba en la Zona de Campo
local CARD_DEUTEROS,CARD_TRITOS=110000100,110000101
local FLAG_GRANTED=id+200
function s.upfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_DEUTEROS,CARD_TRITOS) and c:GetFlagEffect(FLAG_GRANTED)==0
end
function s.grantop(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetMatchingGroup(s.upfilter,0,LOCATION_FZONE,LOCATION_FZONE,nil)
	for tc in g:Iter() do
		tc:RegisterFlagEffect(FLAG_GRANTED,RESET_EVENT|RESETS_STANDARD,0,1)
		s.addmove(tc,RESET_EVENT|RESETS_STANDARD)
	end
end
function s.isdragon(c)
	return c:IsCode(CARD_CRITIAS,CARD_TIMAEUS,CARD_HERMOS)
end
--¿la carta lleva a Timaeus, Critias o Hermos como Material de Fusión?
--(lista de materiales del script, o las marcas que usan Critias y Hermos)
function s.desfilter(c)
	if c.material_trap or c.hermos_filter then return true end
	return c:ListsCodeAsMaterial(CARD_CRITIAS,CARD_TIMAEUS,CARD_HERMOS)
end
------- registro de materiales de Critias / Hermos -------
function s.pendop(e,tp,eg,ep,ev,re,r,rp)
	if not re then return end
	local rc=re:GetHandler()
	if not rc or not s.isdragon(rc) then return end
	local g=eg:Filter(function(c) return c~=rc end,nil)
	if #g==0 then return end
	if s.pending then s.pending:DeleteGroup() end
	g:KeepAlive()
	s.pending=g
	s.pending_rc=rc
end
function s.newfusfilter(c)
	return c:IsPreviousLocation(LOCATION_EXTRA) and c:GetTurnID()==Duel.GetTurnCount()
		and s.desfilter(c) and not s.matmap[c:GetFieldID()]
end
function s.mapop(e,tp,eg,ep,ev,re,r,rp)
	if not s.pending or not re or re:GetHandler()~=s.pending_rc then return end
	local g=Duel.GetMatchingGroup(s.newfusfilter,0,LOCATION_ONFIELD,LOCATION_ONFIELD,nil)
	for tc in g:Iter() do
		local mg=s.pending:Clone()
		mg:KeepAlive()
		s.matmap[tc:GetFieldID()]=mg
	end
	s.pending:DeleteGroup()
	s.pending=nil
	s.pending_rc=nil
end
------- al activarse: destruir esas cartas y devolver el otro material -------
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(s.desfilter,tp,LOCATION_ONFIELD,0,c)
	if #g==0 then return end
	--antes de destruir, se apunta el otro Material de Fusión de cada una
	local mats=Group.CreateGroup()
	for tc in g:Iter() do
		local mg=tc:GetMaterial()
		if (not mg or #mg==0) and s.matmap then mg=s.matmap[tc:GetFieldID()] end
		if mg then
			for mc in mg:Iter() do
				if not s.isdragon(mc) then mats:AddCard(mc) end
			end
		end
	end
	if Duel.Destroy(g,REASON_EFFECT)==0 then return end
	--devolver al campo el otro Material de Fusión, si lo hay
	local mons=mats:Filter(s.retmonfilter,nil,e,tp)
	local sts=mats:Filter(s.retstfilter,nil)
	if #mons>0 then
		local ft=Duel.GetLocationCount(tp,LOCATION_MZONE)
		if ft>0 then
			if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ft=1 end
			if #mons>ft then
				Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
				mons=mons:Select(tp,ft,ft,nil)
			end
			Duel.BreakEffect()
			Duel.SpecialSummon(mons,0,tp,tp,true,false,POS_FACEUP)
		end
	end
	if #sts>0 and Duel.GetLocationCount(tp,LOCATION_SZONE)>0 then
		Duel.BreakEffect()
		Duel.SSet(tp,sts)
	end
end
function s.retmonfilter(c,e,tp)
	return c:IsLocation(LOCATION_GRAVE|LOCATION_REMOVED) and c:IsMonster()
		and (c:IsFaceup() or c:IsLocation(LOCATION_GRAVE))
		and c:IsCanBeSpecialSummoned(e,0,tp,true,false)
end
function s.retstfilter(c)
	return c:IsLocation(LOCATION_GRAVE|LOCATION_REMOVED) and c:IsSpellTrap()
		and (c:IsFaceup() or c:IsLocation(LOCATION_GRAVE)) and c:IsSSetable()
end
--------- mover / invocar a la zona S/T ----------
function s.mzfilter(c)
	return c:IsFaceup() and c:IsMonster() and c:IsLocation(LOCATION_MZONE)
end
function s.movetg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_SZONE)>0
		and Duel.IsExistingMatchingCard(s.mzfilter,tp,LOCATION_MZONE,0,1,nil) end
end
function s.moveop(e,tp,eg,ep,ev,re,r,rp)
	local ft=Duel.GetLocationCount(tp,LOCATION_SZONE)
	if ft<=0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,aux.Stringid(id,0))
	local g=Duel.SelectMatchingCard(tp,s.mzfilter,tp,LOCATION_MZONE,0,1,ft,nil)
	for tc in g:Iter() do s.toszone(tc,tp) end
end
--monstruos que acabas de invocar: puedes ponerlos en tu zona S/T
function s.sumfilter(c,tp)
	return c:IsFaceup() and c:IsControler(tp) and c:IsLocation(LOCATION_MZONE) and c:IsSummonPlayer(tp)
end
function s.sumcon(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(s.sumfilter,1,nil,tp)
end
function s.sumtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_SZONE)>0 end
	local g=eg:Filter(s.sumfilter,nil,tp)
	g:KeepAlive()
	e:SetLabelObject(g)
end
function s.sumop(e,tp,eg,ep,ev,re,r,rp)
	local sg=e:GetLabelObject()
	if not sg then return end
	local g=sg:Filter(s.sumfilter,nil,tp)
	sg:DeleteGroup()
	e:SetLabelObject(nil)
	local ft=Duel.GetLocationCount(tp,LOCATION_SZONE)
	if #g==0 or ft<=0 then return end
	if #g>1 then
		Duel.Hint(HINT_SELECTMSG,tp,aux.Stringid(id,1))
		g=g:Select(tp,1,math.min(ft,#g),nil)
	end
	for tc in g:Iter() do s.toszone(tc,tp) end
end
function s.toszone(tc,tp)
	if Duel.GetLocationCount(tp,LOCATION_SZONE)<=0 or not tc:IsFaceup() then return end
	--se marca antes de moverlo: así el motor le deja sus Equipos y materiales Xyz
	s.giveattack(tc)
	local pos=tc:IsDefensePos() and POS_FACEUP_DEFENSE or POS_FACEUP_ATTACK
	if not Duel.MoveToField(tc,tp,tp,LOCATION_SZONE,pos,true) then return end
	tc:RegisterFlagEffect(FLAG_MOVED,RESET_EVENT+RESETS_STANDARD,0,1)
	s.giveszone(tc)
	s.poshint(tc)
end
function s.poshint(tc)
	tc:ResetFlagEffect(FLAG_DEFHINT)
	if tc:IsLocation(LOCATION_SZONE) and tc:GetFlagEffect(FLAG_MOVED)>0 and tc:IsFaceup() and tc:IsDefensePos() then
		tc:RegisterFlagEffect(FLAG_DEFHINT,RESET_EVENT|RESETS_STANDARD,EFFECT_FLAG_CLIENT_HINT,1,0,aux.Stringid(id,2))
	end
end
--------- los monstruos de la zona S/T pueden atacar y ser tributados desde ahí (motor 4RMAss) ----------
function s.giveattack(tc)
	local e1=Effect.CreateEffect(tc)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SZONE_ATTACK)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	--sin RESET_TOFIELD/RESET_LEAVE: se registra antes de pasar a la zona S/T y tiene que seguir ahí
	e1:SetReset(RESET_EVENT|RESET_TODECK|RESET_TOHAND|RESET_TOGRAVE|RESET_REMOVE|RESET_TEMP_REMOVE|RESET_OVERLAY|RESET_TURN_SET)
	tc:RegisterEffect(e1)
end
--------- los monstruos movidos a la zona S/T siguen aplicando/activando sus efectos ----------
--se copian sus efectos que funcionan en la Zona de Monstruos para que funcionen en la zona S/T
--(solo mientras sigan ahí movidos por este efecto); los originales siguen igual
function s.giveszone(tc)
	if tc:GetFlagEffect(FLAG_CLONED)>0 then return end
	tc:RegisterFlagEffect(FLAG_CLONED,RESET_EVENT|RESETS_STANDARD,0,1)
	local effs={tc:GetOwnEffects()}
	for _,pe in ipairs(effs) do
		local rg=pe:GetRange()
		if pe:GetOwner()==tc and (rg&LOCATION_MZONE)~=0
			and not pe:IsHasType(EFFECT_TYPE_ACTIVATE|EFFECT_TYPE_EQUIP|EFFECT_TYPE_XMATERIAL) then
			local ce=pe:Clone()
			ce:SetRange((rg&~LOCATION_MZONE)|LOCATION_SZONE)
			local con=pe:GetCondition()
			ce:SetCondition(function(e,...)
				return e:GetHandler():GetFlagEffect(FLAG_MOVED)>0 and (not con or con(e,...))
			end)
			ce:SetReset(RESET_EVENT|RESETS_STANDARD)
			tc:RegisterEffect(ce,true)
		end
	end
end
