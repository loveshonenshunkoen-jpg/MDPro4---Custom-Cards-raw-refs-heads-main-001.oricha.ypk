--Soldier Possessed by Orichalcos
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
local CARD_KYUTORA=30000001
local CARD_ARISTEROS=30000017
local CARD_SHUNOROS=30000003
function s.initial_effect(c)
	--If sent to the GY by a card effect: send 1 Orichalcos monster from Deck to GY, then optionally convert a GY monster into a Soul Counter
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOGRAVE+CATEGORY_REMOVE)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_TO_GRAVE)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCountLimit(1,{id,1})
	e1:SetCondition(s.tgcon)
	e1:SetTarget(s.tgtg)
	e1:SetOperation(s.tgop)
	c:RegisterEffect(e1)
	--GY protection negate for targeted Orichalcos cards
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,2))
	e2:SetCategory(CATEGORY_REMOVE+CATEGORY_NEGATE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_CHAINING)
	e2:SetRange(LOCATION_GRAVE)
	e2:SetCountLimit(1,{id,2})
	e2:SetCondition(s.negcon)
	e2:SetCost(s.negcost)
	e2:SetTarget(s.negtg)
	e2:SetOperation(s.negop)
	c:RegisterEffect(e2)
end
function s.tgcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():IsReason(REASON_EFFECT)
end
function s.deckfilter(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_MONSTER) and not c:IsCode(id) and c:IsAbleToGrave()
end
function s.gyfilter(c)
	return c:IsType(TYPE_MONSTER) and c:IsAbleToRemove()
end
function s.facemaus(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.tgtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.deckfilter,tp,LOCATION_DECK,0,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,nil,1,tp,LOCATION_DECK)
end
function s.tgop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local g=Duel.SelectMatchingCard(tp,s.deckfilter,tp,LOCATION_DECK,0,1,1,nil)
	local tc=g:GetFirst()
	if tc and Duel.SendtoGrave(tc,REASON_EFFECT)>0 then
		local mc=Duel.GetFirstMatchingCard(s.facemaus,tp,LOCATION_ONFIELD,0,nil)
		if mc and Duel.IsExistingMatchingCard(s.gyfilter,tp,LOCATION_GRAVE,0,1,nil) and Duel.SelectYesNo(tp,aux.Stringid(id,1)) then
			Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
			local rg=Duel.SelectMatchingCard(tp,s.gyfilter,tp,LOCATION_GRAVE,0,1,1,nil)
			local rc=rg:GetFirst()
			if rc then
				local rcode=rc:GetCode()
				local rowner=rc:GetOwner()
				local rpos=s.orich_banish_position(rc,tp)
				if Duel.Remove(rc,rpos,REASON_EFFECT)>0 and rc:IsLocation(LOCATION_REMOVED) then
					rc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
					Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
					Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
					mc:AddCounter(COUNTER_SOUL,1)
					s.orich_banish_reward(rc,tp,e,rcode,rowner)
				end
			end
		end
	end
end
function s.targetedfilter(c,tp)
	return c:IsControler(tp) and (c:IsSetCard(SET_ORICHALCOS) or c:IsCode(CARD_MAUSOLEUM)) and c:IsOnField()
end
function s.negcon(e,tp,eg,ep,ev,re,r,rp)
	if rp~=1-tp or not Duel.IsChainNegatable(ev) then return false end
	local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
	return g and g:IsExists(s.targetedfilter,1,nil,tp)
end
function s.negcost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:IsAbleToRemove() end
	if Duel.Remove(c,POS_FACEDOWN,REASON_COST)>0 and c:IsLocation(LOCATION_REMOVED) then
		c:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
		Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
		Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
	end
end
function s.negtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
end
function s.negop(e,tp,eg,ep,ev,re,r,rp)
	local mc=Duel.GetFirstMatchingCard(s.facemaus,tp,LOCATION_ONFIELD,0,nil)
	if Duel.NegateEffect(ev) and mc then
		mc:AddCounter(COUNTER_SOUL,1)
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
