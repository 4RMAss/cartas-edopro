--Cloudian - Nimbusman (Anime)
--Script: 4RMAss · Anime Server by 4RMAss
--Basado en los scripts oficiales de Project Ignis (EDOPro), con licencia AGPL-3.0.
local s,id=GetID()
function s.initial_effect(c)
	--Cannot be destroyed by battle
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e1:SetValue(1)
	c:RegisterEffect(e1)
	--Tribute any number of WATER monsters for its Tribute Summon
	aux.AddNormalSummonProcedure(c,true,true,1,99,SUMMON_TYPE_TRIBUTE,aux.Stringid(id,0),s.cfilter)
	--Count the WATER monsters Tributed
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_MATERIAL_CHECK)
	e2:SetValue(s.valcheck)
	c:RegisterEffect(e2)
	--Tribute Summoned: +500 ATK per WATER Tributed; opponent's face-up non-WATER monsters lose 500 ATK per WATER Tributed
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,1))
	e3:SetCategory(CATEGORY_ATKCHANGE)
	e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e3:SetCode(EVENT_SUMMON_SUCCESS)
	e3:SetCondition(s.atkcon)
	e3:SetOperation(s.atkop)
	e3:SetLabelObject(e2)
	c:RegisterEffect(e3)
end
function s.cfilter(c)
	return c:IsAttribute(ATTRIBUTE_WATER)
end
function s.valcheck(e,c)
	e:SetLabel(c:GetMaterial():FilterCount(Card.IsAttribute,nil,ATTRIBUTE_WATER))
end
function s.atkcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():IsTributeSummoned() and e:GetLabelObject():GetLabel()>0
end
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local v=e:GetLabelObject():GetLabel()*500
	if c:IsRelateToEffect(e) and c:IsFaceup() then
		c:UpdateAttack(v,RESET_EVENT|RESETS_STANDARD_DISABLE)
	end
	for tc in Duel.GetMatchingGroup(aux.FaceupFilter(aux.NOT(Card.IsAttribute),ATTRIBUTE_WATER),tp,0,LOCATION_MZONE,nil):Iter() do
		tc:UpdateAttack(-v,RESET_EVENT|RESETS_STANDARD,c)
	end
end
