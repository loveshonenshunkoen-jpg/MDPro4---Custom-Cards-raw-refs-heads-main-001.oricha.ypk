--Orichalcos Aristeros
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
local CARD_GIGAS=30000002
local CARD_SHUNOROS=30000003
local CARD_KYUTORA=30000001
local CARD_ARISTEROS=30000017
function s.initial_effect(c)
	c:EnableReviveLimit()
	aux.AddLinkProcedure(c,s.matfilter,1,1)
	--If Link Summoned: search Mausoleum, or if you already control Mausoleum, search an Orichalcos Spell/Trap
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCountLimit(1,{id,1})
	e1:SetCondition(s.thcon)
	e1:SetTarget(s.thtg)
	e1:SetOperation(s.thop)
	c:RegisterEffect(e1)
	--If Link Summoned: banish 1 material from the GY as a soul
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_REMOVE)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_SPSUMMON_SUCCESS)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetCountLimit(1,{id,2})
	e2:SetCondition(s.matbancon)
	e2:SetTarget(s.matbantg)
	e2:SetOperation(s.matbanop)
	c:RegisterEffect(e2)
	--Send 1 Orichalcos monster from Deck to GY, then Special Summon Gigas from hand/GY
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,2))
	e3:SetCategory(CATEGORY_TOGRAVE+CATEGORY_SPECIAL_SUMMON)
	e3:SetType(EFFECT_TYPE_IGNITION)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCountLimit(1,{id,3})
	e3:SetTarget(s.exttg)
	e3:SetOperation(s.extop)
	c:RegisterEffect(e3)
	--If banished from GY by an Orichalcos card/effect: add Shunoros
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,3))
	e4:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
	e4:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e4:SetCode(EVENT_REMOVE)
	e4:SetProperty(EFFECT_FLAG_DELAY)
	e4:SetCountLimit(1,{id,4})
	e4:SetCondition(s.rmcon)
	e4:SetTarget(s.rmtg)
	e4:SetOperation(s.rmop)
	c:RegisterEffect(e4)
end
function s.matfilter(c,lc,sumtype,tp)
	return c:IsSetCard(SET_ORICHALCOS)
end
function s.thcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():IsSummonType(SUMMON_TYPE_LINK)
end
function s.mausface(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.thfilter1(c)
	return c:IsCode(CARD_MAUSOLEUM) and c:IsAbleToHand()
end
function s.thfilter2(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_SPELL+TYPE_TRAP) and not c:IsCode(CARD_MAUSOLEUM) and c:IsAbleToHand()
end
function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
	local hasm=Duel.IsExistingMatchingCard(s.mausface,tp,LOCATION_ONFIELD,0,1,nil)
	if chk==0 then
		if hasm then return Duel.IsExistingMatchingCard(s.thfilter2,tp,LOCATION_DECK,0,1,nil) end
		return Duel.IsExistingMatchingCard(s.thfilter1,tp,LOCATION_DECK+LOCATION_GRAVE,0,1,nil)
	end
	Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK+LOCATION_GRAVE)
end
function s.thop(e,tp,eg,ep,ev,re,r,rp)
	local g=nil
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
	if Duel.IsExistingMatchingCard(s.mausface,tp,LOCATION_ONFIELD,0,1,nil) then
		g=Duel.SelectMatchingCard(tp,s.thfilter2,tp,LOCATION_DECK,0,1,1,nil)
	else
		g=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.thfilter1),tp,LOCATION_DECK+LOCATION_GRAVE,0,1,1,nil)
	end
	if g and #g>0 then
		Duel.SendtoHand(g,nil,REASON_EFFECT)
		Duel.ConfirmCards(1-tp,g)
	end
end
function s.matbancon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():IsSummonType(SUMMON_TYPE_LINK) and Duel.IsExistingMatchingCard(s.mausface,tp,LOCATION_ONFIELD,0,1,nil)
end
function s.matbanfilter(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_MONSTER) and c:IsLocation(LOCATION_GRAVE) and c:IsAbleToRemove()
end
function s.matbantg(e,tp,eg,ep,ev,re,r,rp,chk)
	local mg=e:GetHandler():GetMaterial()
	if chk==0 then return mg and mg:IsExists(s.matbanfilter,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,nil,1,tp,LOCATION_GRAVE)
end
function s.matbanop(e,tp,eg,ep,ev,re,r,rp)
	local mg=e:GetHandler():GetMaterial()
	local mc=Duel.GetFirstMatchingCard(s.mausface,tp,LOCATION_ONFIELD,0,nil)
	if not (mg and mc) then return end
	local g=mg:Filter(s.matbanfilter,nil)
	if #g<=0 then return end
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
			mc:AddCounter(COUNTER_SOUL,1)
			s.orich_banish_reward(tc,tp,e,tcode,towner)
		end
	end
end
function s.sendfilter(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_MONSTER) and c:IsAbleToGrave()
end
function s.gigasfilter(c,e,tp)
	return c:IsCode(CARD_GIGAS) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.exttg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then
		return Duel.IsExistingMatchingCard(s.sendfilter,tp,LOCATION_DECK,0,1,nil)
			and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsExistingMatchingCard(s.gigasfilter,tp,LOCATION_HAND+LOCATION_GRAVE,0,1,nil,e,tp)
	end
	Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,nil,1,tp,LOCATION_DECK)
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND+LOCATION_GRAVE)
end
function s.exlimit(e,c,sump,sumtype,sumpos,targetp,se)
	return c:IsLocation(LOCATION_EXTRA) and not (c:IsAttribute(ATTRIBUTE_DARK) or c:IsSetCard(SET_ORICHALCOS))
end
function s.extop(e,tp,eg,ep,ev,re,r,rp)
	if not Duel.IsExistingMatchingCard(s.sendfilter,tp,LOCATION_DECK,0,1,nil) then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local g=Duel.SelectMatchingCard(tp,s.sendfilter,tp,LOCATION_DECK,0,1,1,nil)
	if #g>0 and Duel.SendtoGrave(g,REASON_EFFECT)>0 and Duel.GetLocationCount(tp,LOCATION_MZONE)>0 then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		local sg=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.gigasfilter),tp,LOCATION_HAND+LOCATION_GRAVE,0,1,1,nil,e,tp)
		if #sg>0 and Duel.SpecialSummon(sg,0,tp,tp,false,false,POS_FACEUP)>0 then
			local e1=Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_FIELD)
			e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_OATH)
			e1:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
			e1:SetTargetRange(1,0)
			e1:SetTarget(s.exlimit)
			e1:SetReset(RESET_PHASE+PHASE_END)
			Duel.RegisterEffect(e1,tp)
		end
	end
end
function s.rmcon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return c:IsPreviousLocation(LOCATION_GRAVE) and re and re:GetHandler():IsSetCard(SET_ORICHALCOS)
		and ((r&REASON_EFFECT)~=0 or (r&REASON_COST)~=0)
end
function s.shunfilter(c)
	return c:IsCode(CARD_SHUNOROS) and c:IsAbleToHand()
end
function s.rmtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.shunfilter,tp,LOCATION_DECK,0,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end
function s.rmop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
	local g=Duel.SelectMatchingCard(tp,s.shunfilter,tp,LOCATION_DECK,0,1,1,nil)
	if #g>0 then
		Duel.SendtoHand(g,nil,REASON_EFFECT)
		Duel.ConfirmCards(1-tp,g)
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
