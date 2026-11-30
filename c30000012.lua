--Martyr's Curse
local s,id=GetID()
local COUNTER_SOUL=0x107a
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
local CARD_KYUTORA=30000001
local CARD_ARISTEROS=30000017
local CARD_SHUNOROS=30000003
function s.initial_effect(c)
	--Can be activated from hand if Mausoleum has 5+ Soul Counters
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetCode(EFFECT_TRAP_ACT_IN_HAND)
	e0:SetCondition(s.handcon)
	c:RegisterEffect(e0)
	--Negate and banish face-down
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_NEGATE+CATEGORY_REMOVE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_CHAINING)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetCondition(s.condition)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
end
function s.mausfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.maus5(c)
	return s.mausfilter(c) and c:GetCounter(COUNTER_SOUL)>=5
end
function s.handcon(e)
	local tp=e:GetHandlerPlayer()
	return Duel.IsExistingMatchingCard(s.maus5,tp,LOCATION_ONFIELD,0,1,nil)
end
function s.condition(e,tp,eg,ep,ev,re,r,rp)
	return rp==1-tp and Duel.IsChainNegatable(ev) and Duel.IsExistingMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,1,nil)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
	local rc=re:GetHandler()
	if rc and rc:IsRelateToEffect(re) then
		Duel.SetOperationInfo(0,CATEGORY_REMOVE,rc,1,0,0)
	end
end
function s.gyfilter(c)
	return c:IsType(TYPE_MONSTER) and c:IsAbleToRemove()
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local rc=re:GetHandler()
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	if Duel.NegateActivation(ev) and rc and rc:IsRelateToEffect(re) then
		local wasmonster=rc:IsType(TYPE_MONSTER)
		if Duel.Remove(rc,POS_FACEDOWN,REASON_EFFECT)>0 and rc:IsLocation(LOCATION_REMOVED) then
			if wasmonster and mc then
				rc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
				mc:AddCounter(COUNTER_SOUL,1)
			end
		end
	end
	if mc and Duel.IsExistingMatchingCard(s.gyfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,nil) and Duel.SelectYesNo(tp,aux.Stringid(id,1)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
		local g=Duel.SelectMatchingCard(tp,s.gyfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,1,nil)
		local tc=g:GetFirst()
		if tc then
			local tcode=tc:GetCode()
			local towner=tc:GetOwner()
			local tpos=s.orich_banish_position(tc,tp)
			if Duel.Remove(tc,tpos,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_REMOVED) then
				tc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
				Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
				Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
				mc:AddCounter(COUNTER_SOUL,1)
				s.orich_banish_reward(tc,tp,e,tcode,towner)
			end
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
