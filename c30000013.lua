--Mausoleum of Souls
--Scripted for MD3Pro/EDOPro-style engines
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
local CARD_LEVIATHAN_1=30000008
local CARD_LEVIATHAN_2=30000009
local CARD_LEVIATHAN_3=30000010
local CARD_KYUTORA=30000001
local CARD_ARISTEROS=30000017
local CARD_SHUNOROS=30000003
function s.initial_effect(c)
	-- Only 1 face-up "Mausoleum of Souls" can be controlled at a time.
	-- SetUniqueOnField prevents duplicate face-up copies in normal play,
	-- and the activation condition below stops activating a second copy over an existing one.
	c:SetUniqueOnField(1,0,id)
	c:EnableCounterPermit(COUNTER_SOUL)
	--Activate: search 1 "Orichalcos" monster
	local e1=Effect.CreateEffect(c)
	e1:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetCondition(s.actcon)
	e1:SetTarget(s.acttg)
	e1:SetOperation(s.actop)
	c:RegisterEffect(e1)
	--Store 1 monster sent from the field to the GY as a Soul Counter
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_REMOVE)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_TO_GRAVE)
	e2:SetRange(LOCATION_SZONE)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetCountLimit(2,{id,1})
	e2:SetCondition(s.soulcon)
	e2:SetTarget(s.soultg)
	e2:SetOperation(s.soulop)
	c:RegisterEffect(e2)
	--Store a monster destroyed by battle by your "Orichalcos" monster
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,2))
	e3:SetCategory(CATEGORY_REMOVE)
	e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e3:SetCode(EVENT_BATTLE_DESTROYING)
	e3:SetRange(LOCATION_SZONE)
	e3:SetCountLimit(1,{id,2})
	e3:SetCondition(s.btsoulcon)
	e3:SetOperation(s.btsoulop)
	c:RegisterEffect(e3)
	--1+ Soul Counter: Orichalcos monsters gain 300 ATK
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD)
	e4:SetCode(EFFECT_UPDATE_ATTACK)
	e4:SetRange(LOCATION_SZONE)
	e4:SetTargetRange(LOCATION_MZONE,0)
	e4:SetTarget(s.atktg)
	e4:SetValue(s.atkval)
	c:RegisterEffect(e4)
	--1+ Soul Counter: Orichalcos monsters gain 300 DEF
	local e5=e4:Clone()
	e5:SetCode(EFFECT_UPDATE_DEFENSE)
	c:RegisterEffect(e5)
	--3+ Soul Counters: replace destruction of your Orichalcos cards
	local e6=Effect.CreateEffect(c)
	e6:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e6:SetCode(EFFECT_DESTROY_REPLACE)
	e6:SetRange(LOCATION_SZONE)
	e6:SetTarget(s.reptg)
	e6:SetValue(s.repval)
	e6:SetOperation(s.repop)
	c:RegisterEffect(e6)
	--5+ Soul Counters: absorb 1 opponent's face-up monster
	local e7=Effect.CreateEffect(c)
	e7:SetDescription(aux.Stringid(id,3))
	e7:SetCategory(CATEGORY_REMOVE)
	e7:SetType(EFFECT_TYPE_IGNITION)
	e7:SetRange(LOCATION_SZONE)
	e7:SetCountLimit(1,{id,3})
	e7:SetCondition(s.abscon)
	e7:SetTarget(s.abstg)
	e7:SetOperation(s.absop)
	c:RegisterEffect(e7)
	--7+ Soul Counters: release Leviathan
	local e8=Effect.CreateEffect(c)
	e8:SetDescription(aux.Stringid(id,4))
	e8:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e8:SetType(EFFECT_TYPE_IGNITION)
	e8:SetRange(LOCATION_SZONE)
	e8:SetCountLimit(1,{id,4})
	e8:SetCondition(s.levcon)
	e8:SetTarget(s.levtg)
	e8:SetOperation(s.levop)
	c:RegisterEffect(e8)
end
function s.orichmonster(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_MONSTER) and c:IsAbleToHand()
end

function s.facemaus(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.actcon(e,tp,eg,ep,ev,re,r,rp)
	-- Do not allow activating a new face-up copy while another face-up copy is already controlled.
	return not Duel.IsExistingMatchingCard(s.facemaus,tp,LOCATION_ONFIELD,0,1,e:GetHandler())
end
function s.acttg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.orichmonster,tp,LOCATION_DECK,0,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end
function s.actop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
	local g=Duel.SelectMatchingCard(tp,s.orichmonster,tp,LOCATION_DECK,0,1,1,nil)
	if #g>0 then
		Duel.SendtoHand(g,nil,REASON_EFFECT)
		Duel.ConfirmCards(1-tp,g)
	end
end
function s.soulfilter(c)
	return c:IsType(TYPE_MONSTER) and c:IsPreviousLocation(LOCATION_ONFIELD) and c:IsAbleToRemove()
end
function s.soulcon(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(s.soulfilter,1,nil)
end
function s.soultg(e,tp,eg,ep,ev,re,r,rp,chk)
	local g=eg:Filter(s.soulfilter,nil)
	if chk==0 then return #g>0 end
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,g,1,0,0)
end
function s.soulop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) then return end
	local g=eg:Filter(s.soulfilter,nil)
	if #g==0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	local sg=g:Select(tp,1,1,nil)
	local tc=sg:GetFirst()
	if tc then
		local tcode=tc:GetCode()
		local towner=tc:GetOwner()
		local tpos=s.orich_banish_position(tc,tp)
		if Duel.Remove(tc,tpos,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_REMOVED) then
			tc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
			c:AddCounter(COUNTER_SOUL,1)
			s.orich_banish_reward(tc,tp,e,tcode,towner)
		end
	end
end
function s.btsoulcon(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	local bc=a and a:GetBattleTarget()
	return a and a:IsControler(tp) and a:IsSetCard(SET_ORICHALCOS) and bc and bc:IsPreviousControler(1-tp) and bc:IsLocation(LOCATION_GRAVE) and bc:IsType(TYPE_MONSTER) and bc:IsAbleToRemove()
end
function s.btsoulop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local a=Duel.GetAttacker()
	local bc=a and a:GetBattleTarget()
	if c:IsRelateToEffect(e) and bc and bc:IsLocation(LOCATION_GRAVE) and bc:IsAbleToRemove() then
		if Duel.Remove(bc,POS_FACEDOWN,REASON_EFFECT)>0 and bc:IsLocation(LOCATION_REMOVED) then
			bc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
			c:AddCounter(COUNTER_SOUL,1)
		end
	end
end
function s.atktg(e,c)
	return c:IsSetCard(SET_ORICHALCOS) and e:GetHandler():GetCounter(COUNTER_SOUL)>=1
end
function s.atkval(e,c)
	return 300
end
function s.repfilter(c,tp)
	return c:IsControler(tp) and (c:IsSetCard(SET_ORICHALCOS) or c:IsCode(CARD_MAUSOLEUM)) and c:IsOnField()
		and c:IsReason(REASON_BATTLE+REASON_EFFECT) and not c:IsReason(REASON_REPLACE)
end
function s.repval(e,c)
	return s.repfilter(c,e:GetHandlerPlayer())
end
function s.reptg(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:GetCounter(COUNTER_SOUL)>=3 and eg:IsExists(s.repfilter,1,nil,tp) and c:IsCanRemoveCounter(tp,COUNTER_SOUL,1,REASON_EFFECT) end
	if Duel.SelectEffectYesNo(tp,c,96) then
		c:RemoveCounter(tp,COUNTER_SOUL,1,REASON_EFFECT)
		return true
	end
	return false
end
function s.repop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_CARD,0,id)
end
function s.abscon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():GetCounter(COUNTER_SOUL)>=5
end
function s.absfilter(c)
	return c:IsFaceup() and c:IsType(TYPE_MONSTER) and c:IsAbleToRemove()
end
function s.abstg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsControler(1-tp) and chkc:IsLocation(LOCATION_MZONE) and s.absfilter(chkc) end
	if chk==0 then return Duel.IsExistingTarget(s.absfilter,tp,0,LOCATION_MZONE,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	local g=Duel.SelectTarget(tp,s.absfilter,tp,0,LOCATION_MZONE,1,1,nil)
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,g,1,0,0)
end
function s.absop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if c:IsRelateToEffect(e) and tc and tc:IsRelateToEffect(e) and Duel.Remove(tc,POS_FACEDOWN,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_REMOVED) then
		tc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
		c:AddCounter(COUNTER_SOUL,1)
	end
end
function s.levfilter(c,e,tp)
	return c:IsCode(CARD_LEVIATHAN_1,CARD_LEVIATHAN_2,CARD_LEVIATHAN_3) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_SPECIAL,tp,true,false)
end
function s.levcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():GetCounter(COUNTER_SOUL)>=7
end
function s.levtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.GetLocationCountFromEx(tp,tp,nil,nil)>0 and Duel.IsExistingMatchingCard(s.levfilter,tp,LOCATION_EXTRA,0,1,nil,e,tp) end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end
function s.soulmatfilter(c)
	return c:IsType(TYPE_MONSTER) and c:GetFlagEffect(FLAG_SOUL)>0
end
function s.levop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) or c:GetCounter(COUNTER_SOUL)<7 then return end
	if Duel.GetLocationCountFromEx(tp,tp,nil,nil)<=0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local g=Duel.SelectMatchingCard(tp,s.levfilter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp)
	local tc=g:GetFirst()
	if not tc then return end
	if Duel.GetLocationCountFromEx(tp,tp,nil,tc)<=0 then return end
	local souls=Duel.GetMatchingGroup(s.soulmatfilter,tp,LOCATION_REMOVED,LOCATION_REMOVED,nil)
	if Duel.SendtoGrave(c,REASON_EFFECT)>0 and tc and Duel.SpecialSummon(tc,SUMMON_TYPE_SPECIAL,tp,tp,true,false,POS_FACEUP)>0 then
		tc:CompleteProcedure()
		if #souls>0 then
			Duel.Overlay(tc,souls)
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
