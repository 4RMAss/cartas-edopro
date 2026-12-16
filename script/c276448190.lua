--Fire Jinn the Flame Genie of the Lamp (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
local s,id=GetID()
--Monstruos "Lamp"
local LAMPS={97590747,54912977,511009005,98049915,99510761,35834119,42596828,18236002,76937326}
function s.initial_effect(c)
	c:EnableReviveLimit()
	--"La Jinn the Mystical Genie of the Lamp" + "Red Lamp"
	Fusion.AddProcMix(c,true,true,97590747,511009005)
	--Si es Invocado de Modo Especial: 600 de daño al rival
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_DAMAGE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk) if chk==0 then return true end
		Duel.SetTargetPlayer(1-tp) Duel.SetTargetParam(600) Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,600) end)
	e1:SetOperation(function(e)
		local p,d=Duel.GetChainInfo(0,CHAININFO_TARGET_PLAYER,CHAININFO_TARGET_PARAM)
		Duel.Damage(p,d,REASON_EFFECT)
	end)
	c:RegisterEffect(e1)
	--Si es destruido en batalla: puedes ofrecer 1 monstruo "Lamp"; destruye el monstruo que lo destruyó y 600 de daño al rival
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_BATTLE_DESTROYED)
	e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return Duel.CheckReleaseGroupCost(tp,s.lamp,1,false,nil,nil) end
		Duel.Release(Duel.SelectReleaseGroupCost(tp,s.lamp,1,1,false,nil,nil),REASON_COST)
	end)
	e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		local rc=e:GetHandler():GetReasonCard()
		if chk==0 then return rc and rc:IsRelateToBattle() end
		Duel.SetTargetCard(rc)
		Duel.SetOperationInfo(0,CATEGORY_DESTROY,rc,1,0,0)
		Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,1-tp,600)
	end)
	e2:SetOperation(function(e,tp)
		local tc=Duel.GetFirstTarget()
		if tc and tc:IsRelateToEffect(e) and Duel.Destroy(tc,REASON_EFFECT)>0 then Duel.Damage(1-tp,600,REASON_EFFECT) end
	end)
	c:RegisterEffect(e2)
end
s.listed_names={97590747,511009005}
function s.lamp(c)
	return c:IsCode(table.unpack(LAMPS))
end
