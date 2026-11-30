--Mirror Knights of Orichalcos
--Scripted for MD3Pro/EDOPro-style engines
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local COUNTER_SHIELD=0x107b
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
local FLAG_MIRROR_BATTLE=id+100
local FLAG_MIRROR_REGISTERED=id+101
local FLAG_MIRROR_GLOBAL=id+102
local CARD_KYUTORA=30000001
local CARD_ARISTEROS=30000017
local CARD_SHUNOROS=30000003
function s.initial_effect(c)
	--Hand/field defensive Quick Effect: place Shield Counters on your current face-up monsters
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(0)
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetRange(LOCATION_HAND+LOCATION_MZONE)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetCondition(s.shcon)
	e1:SetCost(s.shcost)
	e1:SetTarget(s.shtg)
	e1:SetOperation(s.shop)
	c:RegisterEffect(e1)
	--GY protection negate
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,2))
	e2:SetCategory(CATEGORY_NEGATE+CATEGORY_REMOVE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_CHAINING)
	e2:SetRange(LOCATION_GRAVE)
	e2:SetCountLimit(1,{id,1})
	e2:SetCondition(s.negcon)
	e2:SetCost(aux.bfgcost)
	e2:SetTarget(s.negtg)
	e2:SetOperation(s.negop)
	c:RegisterEffect(e2)
end
function s.mausfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.faceupmonster(c)
	return c:IsFaceup() and c:IsType(TYPE_MONSTER)
end
function s.shielded(c)
	return c:IsFaceup() and c:IsType(TYPE_MONSTER) and c:GetCounter(COUNTER_SHIELD)>0
end
function s.shcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsMainPhase() or Duel.IsBattlePhase()
end
function s.shcost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return e:GetHandler():IsAbleToGraveAsCost() end
	Duel.SendtoGrave(e:GetHandler(),REASON_COST)
end
function s.shtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.faceupmonster,tp,LOCATION_MZONE,0,1,nil) end
end
function s.shop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(s.faceupmonster,tp,LOCATION_MZONE,0,nil)
	if #g==0 then return end
	s.register_global(c,tp)
	for tc in aux.Next(g) do
		s.addshield(tc,c,tp)
	end
end
function s.addshield(tc,source,tp)
	if not (tc and tc:IsFaceup() and tc:IsLocation(LOCATION_MZONE)) then return end
	--Permit Shield Counters on this monster, then add 1.
	local pe=Effect.CreateEffect(source)
	pe:SetType(EFFECT_TYPE_SINGLE)
	pe:SetCode(EFFECT_COUNTER_PERMIT+COUNTER_SHIELD)
	pe:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	pe:SetReset(RESET_EVENT+RESETS_STANDARD)
	tc:RegisterEffect(pe,true)
	tc:AddCounter(COUNTER_SHIELD,1)
	--Only register the battle package once per monster.
	if tc:GetFlagEffect(FLAG_MIRROR_REGISTERED)>0 then return end
	tc:RegisterFlagEffect(FLAG_MIRROR_REGISTERED,RESET_EVENT+RESETS_STANDARD,0,1)
	--When a shielded monster battles, its ATK becomes equal to the opposing monster's current ATK.
	local e1=Effect.CreateEffect(source)
	e1:SetDescription(aux.Stringid(id,1))
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_PRE_DAMAGE_CALCULATE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(s.atkcon)
	e1:SetOperation(s.atkop)
	e1:SetReset(RESET_EVENT+RESETS_STANDARD)
	tc:RegisterEffect(e1,true)
end
function s.atkcon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return c:IsFaceup() and c:GetCounter(COUNTER_SHIELD)>0 and c:GetBattleTarget()~=nil
end
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local bc=c:GetBattleTarget()
	if not (c:IsRelateToBattle() and bc and bc:IsRelateToBattle()) then return end
	--Mark both monsters until the End Phase. If either is destroyed by this battle and sent to the GY,
	--the global Mirror Knights effect will banish it face-down and feed Mausoleum.
	c:RegisterFlagEffect(FLAG_MIRROR_BATTLE,RESET_PHASE+PHASE_END,0,1)
	bc:RegisterFlagEffect(FLAG_MIRROR_BATTLE,RESET_PHASE+PHASE_END,0,1)
	local val=bc:GetAttack()
	if val<0 then val=0 end
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_SET_ATTACK_FINAL)
	e1:SetValue(val)
	e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_DAMAGE_CAL)
	c:RegisterEffect(e1)
end
function s.register_global(c,tp)
	if Duel.GetFlagEffect(tp,FLAG_MIRROR_GLOBAL)>0 then return end
	Duel.RegisterFlagEffect(tp,FLAG_MIRROR_GLOBAL,0,0,1)
	local ge=Effect.CreateEffect(c)
	ge:SetDescription(aux.Stringid(id,3))
	ge:SetCategory(CATEGORY_REMOVE)
	ge:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	ge:SetCode(EVENT_TO_GRAVE)
	ge:SetProperty(EFFECT_FLAG_DELAY)
	ge:SetLabel(tp)
	ge:SetCondition(s.soulcon)
	ge:SetTarget(s.soultg)
	ge:SetOperation(s.soulop)
	Duel.RegisterEffect(ge,tp)
end
function s.mirrorgravefilter(c)
	return c:IsType(TYPE_MONSTER) and c:IsLocation(LOCATION_GRAVE) and c:GetFlagEffect(FLAG_MIRROR_BATTLE)>0 and c:IsAbleToRemove()
end
function s.soulcon(e,tp,eg,ep,ev,re,r,rp)
	local p=e:GetLabel()
	return Duel.IsExistingMatchingCard(s.mausfilter,p,LOCATION_ONFIELD,0,1,nil) and eg:IsExists(s.mirrorgravefilter,1,nil)
end
function s.soultg(e,tp,eg,ep,ev,re,r,rp,chk)
	local g=eg:Filter(s.mirrorgravefilter,nil)
	if chk==0 then return #g>0 end
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,g,#g,0,0)
end
function s.soulop(e,tp,eg,ep,ev,re,r,rp)
	local p=e:GetLabel()
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,p,LOCATION_ONFIELD,0,nil)
	if not mc then return end
	local g=eg:Filter(s.mirrorgravefilter,nil)
	if #g==0 then return end
	local ct=0
	for tc in aux.Next(g) do
		local tcode=tc:GetCode()
		local towner=tc:GetOwner()
		local tpos=s.orich_banish_position(tc,p)
		if Duel.Remove(tc,tpos,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_REMOVED) and tc:IsType(TYPE_MONSTER) then
			tc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			ct=ct+1
			s.orich_banish_reward(tc,p,e,tcode,towner)
		end
	end
	if ct>0 then
		for i=1,ct do
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
		end
		mc:AddCounter(COUNTER_SOUL,ct)
	end
end
function s.negcon(e,tp,eg,ep,ev,re,r,rp)
	return rp==1-tp and Duel.IsChainNegatable(ev)
		and (Duel.IsExistingMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,1,nil)
			or Duel.IsExistingMatchingCard(s.shielded,tp,LOCATION_MZONE,0,1,nil))
end
function s.negtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
	local rc=re:GetHandler()
	if rc and rc:IsRelateToEffect(re) then
		Duel.SetOperationInfo(0,CATEGORY_REMOVE,rc,1,0,0)
	end
end
function s.negop(e,tp,eg,ep,ev,re,r,rp)
	local rc=re:GetHandler()
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	local wasmonster=rc and rc:IsType(TYPE_MONSTER)
	if Duel.NegateActivation(ev) and rc and rc:IsRelateToEffect(re) then
		if Duel.Remove(rc,POS_FACEDOWN,REASON_EFFECT)>0 and rc:IsLocation(LOCATION_REMOVED) then
			if wasmonster and mc then
				rc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
				Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
				Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
				mc:AddCounter(COUNTER_SOUL,1)
			end
		end
	end
	if Duel.IsExistingMatchingCard(s.faceupmonster,tp,LOCATION_MZONE,0,1,nil) and Duel.SelectYesNo(tp,aux.Stringid(id,4)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
		local g=Duel.SelectMatchingCard(tp,s.faceupmonster,tp,LOCATION_MZONE,0,1,1,nil)
		local tc=g:GetFirst()
		if tc then
			s.register_global(e:GetHandler(),tp)
			s.addshield(tc,e:GetHandler(),tp)
		end
	end
end


function s.orich_shunfilter(c)
	return c:IsCode(CARD_SHUNOROS) and c:IsAbleToHand()
end
function s.orich_banish_position(tc,tp)
	--MD3Pro usually cannot identify/summon a face-down banished card.
	--Kyutora must be banished face-up so the immediate fallback reward can Special Summon it.
	if tc and tc:GetOwner()==tp and tc:IsCode(CARD_KYUTORA) then
		return POS_FACEUP
	end
	return POS_FACEDOWN
end
function s.orich_reward_candidate_by_code(code,owner,tp)
	return owner==tp and (code==CARD_KYUTORA or code==CARD_ARISTEROS)
end
function s.orich_reward_candidate(c,tp)
	return c and s.orich_reward_candidate_by_code(c:GetCode(),c:GetOwner(),tp)
end
function s.orich_banish_reward(tc,tp,e,code,owner)
	code=code or (tc and tc:GetCode()) or 0
	owner=owner or (tc and tc:GetOwner()) or -1
	if not s.orich_reward_candidate_by_code(code,owner,tp) or not tc or not tc:IsLocation(LOCATION_REMOVED) then return end
	if code==CARD_KYUTORA then
		if Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and tc:IsCanBeSpecialSummoned(e,0,tp,false,false)
			and Duel.SelectYesNo(tp,aux.Stringid(CARD_KYUTORA,3)) then
			Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)
		end
	elseif code==CARD_ARISTEROS then
		if Duel.IsExistingMatchingCard(s.orich_shunfilter,tp,LOCATION_DECK,0,1,nil)
			and Duel.SelectYesNo(tp,aux.Stringid(CARD_ARISTEROS,3)) then
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
			local g=Duel.SelectMatchingCard(tp,s.orich_shunfilter,tp,LOCATION_DECK,0,1,1,nil)
			if #g>0 then
				Duel.SendtoHand(g,nil,REASON_EFFECT)
				Duel.ConfirmCards(1-tp,g)
			end
		end
	end
end
