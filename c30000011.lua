--Impact Revive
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
	--Activate: revive/return an Orichalcos monster and feed Mausoleum
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_REMOVE)
	e1:SetType(EFFECT_TYPE_ACTIVATE)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetTarget(s.target)
	e1:SetOperation(s.activate)
	c:RegisterEffect(e1)
	--GY effect: banish itself to feed Mausoleum
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_REMOVE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_GRAVE)
	e2:SetHintTiming(0,TIMINGS_CHECK_MONSTER+TIMING_MAIN_END)
	e2:SetCountLimit(1,{id,1})
	e2:SetCondition(s.gycon)
	e2:SetCost(aux.bfgcost)
	e2:SetTarget(s.gytg)
	e2:SetOperation(s.gyop)
	c:RegisterEffect(e2)
end
function s.spfilter(c,e,tp)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_MONSTER) and (not c:IsLocation(LOCATION_REMOVED) or c:IsFaceup()) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.target(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsControler(tp) and chkc:IsLocation(LOCATION_GRAVE+LOCATION_REMOVED) and s.spfilter(chkc,e,tp) end
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and Duel.IsExistingTarget(s.spfilter,tp,LOCATION_GRAVE+LOCATION_REMOVED,0,1,nil,e,tp) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local g=Duel.SelectTarget(tp,s.spfilter,tp,LOCATION_GRAVE+LOCATION_REMOVED,0,1,1,nil,e,tp)
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,g,1,0,0)
end
function s.mausfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.soulfilter(c)
	return c:IsType(TYPE_MONSTER) and c:IsAbleToRemove()
end
function s.exlimit(e,c,sump,sumtype,sumpos,targetp,se)
	return c:IsLocation(LOCATION_EXTRA) and not (c:IsAttribute(ATTRIBUTE_DARK) or c:IsSetCard(SET_ORICHALCOS))
end
function s.activate(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if tc and tc:IsRelateToEffect(e) and Duel.GetLocationCount(tp,LOCATION_MZONE)>0 then
		Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)
	end
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	if mc and Duel.IsExistingMatchingCard(s.soulfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,nil) and Duel.SelectYesNo(tp,aux.Stringid(id,2)) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
		local g=Duel.SelectMatchingCard(tp,s.soulfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,1,nil)
		local sc=g:GetFirst()
		if sc then
			local scode=sc:GetCode()
			local sowner=sc:GetOwner()
			local spos=s.orich_banish_position(sc,tp)
			if Duel.Remove(sc,spos,REASON_EFFECT)>0 and sc:IsLocation(LOCATION_REMOVED) then
				sc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
				Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
				Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
				mc:AddCounter(COUNTER_SOUL,1)
				s.orich_banish_reward(sc,tp,e,scode,sowner)
			end
		end
	end
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_OATH)
	e1:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
	e1:SetTargetRange(1,0)
	e1:SetTarget(s.exlimit)
	e1:SetReset(RESET_PHASE+PHASE_END)
	Duel.RegisterEffect(e1,tp)
end
function s.gycon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.GetTurnCount()~=e:GetHandler():GetTurnID()
end
function s.gytg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,1,nil) and Duel.IsExistingMatchingCard(s.soulfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,nil,1,PLAYER_ALL,LOCATION_GRAVE)
end
function s.gyop(e,tp,eg,ep,ev,re,r,rp)
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	if not mc then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
	local g=Duel.SelectMatchingCard(tp,s.soulfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,1,nil)
	local sc=g:GetFirst()
	if sc then
		local scode=sc:GetCode()
		local sowner=sc:GetOwner()
		local spos=s.orich_banish_position(sc,tp)
		if Duel.Remove(sc,spos,REASON_EFFECT)>0 and sc:IsLocation(LOCATION_REMOVED) then
			sc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
			mc:AddCounter(COUNTER_SOUL,1)
			s.orich_banish_reward(sc,tp,e,scode,sowner)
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
