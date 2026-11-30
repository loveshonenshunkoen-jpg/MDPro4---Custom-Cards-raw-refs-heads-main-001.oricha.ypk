--Orichalcos Shunoros
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
local CARD_ARISTEROS=30000017
function s.initial_effect(c)
	--Cannot be Normal Summoned/Set
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetCode(EFFECT_CANNOT_SUMMON)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	c:RegisterEffect(e0)
	local e0b=e0:Clone()
	e0b:SetCode(EFFECT_CANNOT_MSET)
	c:RegisterEffect(e0b)
	--Special Summon itself if Mausoleum has 3+ Soul Counters
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_HAND+LOCATION_DECK+LOCATION_GRAVE)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetCondition(s.spcon)
	e1:SetTarget(s.sptg)
	e1:SetOperation(s.spop)
	c:RegisterEffect(e1)
	--ATK/DEF from Mausoleum counters
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_SET_ATTACK_FINAL)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetValue(s.statval)
	c:RegisterEffect(e2)
	local e3=e2:Clone()
	e3:SetCode(EFFECT_SET_DEFENSE_FINAL)
	c:RegisterEffect(e3)
	--Detach/consume up to 2 souls to destroy cards
	--Normal mode: Ignition Effect.
	--If Orichalcos Aristeros is in your GY, this becomes a Quick Effect instead.
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,1))
	e4:SetCategory(CATEGORY_DESTROY)
	e4:SetType(EFFECT_TYPE_IGNITION)
	e4:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCountLimit(1,{id,1})
	e4:SetCondition(s.designcon)
	e4:SetCost(s.descost)
	e4:SetTarget(s.destg)
	e4:SetOperation(s.desop)
	c:RegisterEffect(e4)
	local e4q=e4:Clone()
	e4q:SetType(EFFECT_TYPE_QUICK_O)
	e4q:SetCode(EVENT_FREE_CHAIN)
	e4q:SetHintTiming(0,TIMING_MAIN_END+TIMING_BATTLE_START+TIMING_BATTLE_END)
	e4q:SetCondition(s.desquickcon)
	c:RegisterEffect(e4q)
	--If sent from field to GY: become a soul
	local e5=Effect.CreateEffect(c)
	e5:SetDescription(aux.Stringid(id,2))
	e5:SetCategory(CATEGORY_REMOVE)
	e5:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e5:SetCode(EVENT_TO_GRAVE)
	e5:SetProperty(EFFECT_FLAG_DELAY)
	e5:SetCountLimit(1,{id,2})
	e5:SetCondition(s.selfsoulcon)
	e5:SetTarget(s.selfsoultg)
	e5:SetOperation(s.selfsoulop)
	c:RegisterEffect(e5)
	--Shuffle from hand to search an Orichalcos Field Spell; protect Field Spell activations this turn
	local e6=Effect.CreateEffect(c)
	e6:SetDescription(aux.Stringid(id,3))
	e6:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH)
	e6:SetType(EFFECT_TYPE_IGNITION)
	e6:SetRange(LOCATION_HAND)
	e6:SetCountLimit(1,{id,3})
	e6:SetCost(s.fscost)
	e6:SetTarget(s.fstg)
	e6:SetOperation(s.fsop)
	c:RegisterEffect(e6)
end

function s.aristerosgy(c)
	return c:IsCode(CARD_ARISTEROS)
end
function s.aristerosbanfilter(c)
	return c:IsCode(CARD_ARISTEROS) and c:IsAbleToRemove()
end
function s.hasaristerosgy(tp)
	return Duel.IsExistingMatchingCard(s.aristerosgy,tp,LOCATION_GRAVE,0,1,nil)
end
function s.designcon(e,tp,eg,ep,ev,re,r,rp)
	--When Aristeros is in the GY, the destroy effect is provided as a Quick Effect instead,
	--so this Ignition version is hidden to avoid duplicate prompts during your Main Phase.
	return not s.hasaristerosgy(tp)
end
function s.desquickcon(e,tp,eg,ep,ev,re,r,rp)
	return s.hasaristerosgy(tp)
end

function s.mausfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.maus3(c)
	return s.mausfilter(c) and c:GetCounter(COUNTER_SOUL)>=3
end
function s.spcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsExistingMatchingCard(s.maus3,tp,LOCATION_ONFIELD,0,1,nil)
end
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and c:IsCanBeSpecialSummoned(e,0,tp,true,false) end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
end
function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:IsRelateToEffect(e) then
		Duel.SpecialSummon(c,0,tp,tp,true,false,POS_FACEUP)
	end
end
function s.statval(e,c)
	local tp=c:GetControler()
	local g=Duel.GetMatchingGroup(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	local maxc=0
	local tc=g:GetFirst()
	while tc do
		maxc=math.max(maxc,tc:GetCounter(COUNTER_SOUL))
		tc=g:GetNext()
	end
	return maxc*700
end
function s.desfilter(c)
	return c:IsDestructable()
end
function s.mauswithcounter(c,tp)
	return s.mausfilter(c) and c:GetCounter(COUNTER_SOUL)>0
end
function s.descost(e,tp,eg,ep,ev,re,r,rp,chk)
	local oppct=Duel.GetMatchingGroupCount(s.desfilter,tp,0,LOCATION_ONFIELD,nil)
	if chk==0 then return oppct>0 and Duel.IsExistingMatchingCard(s.mauswithcounter,tp,LOCATION_ONFIELD,0,1,nil,tp) end
	local mc=Duel.GetFirstMatchingCard(s.mauswithcounter,tp,LOCATION_ONFIELD,0,nil,tp)
	local maxct=math.min(2,mc:GetCounter(COUNTER_SOUL),oppct)
	local n=1
	if maxct>1 then
		if Duel.AnnounceNumber then
			n=Duel.AnnounceNumber(tp,1,2)
			if n>maxct then n=maxct end
		else
			n=maxct
		end
	end
	mc:RemoveCounter(tp,COUNTER_SOUL,n,REASON_COST)
	e:SetLabel(n)
end
function s.destg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local ct=e:GetLabel()
	if ct<1 then ct=1 end
	if chkc then return chkc:IsControler(1-tp) and chkc:IsLocation(LOCATION_ONFIELD) and s.desfilter(chkc) end
	if chk==0 then return Duel.IsExistingTarget(s.desfilter,tp,0,LOCATION_ONFIELD,1,nil) end
	local maxct=math.min(ct,Duel.GetMatchingGroupCount(s.desfilter,tp,0,LOCATION_ONFIELD,nil))
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
	local g=Duel.SelectTarget(tp,s.desfilter,tp,0,LOCATION_ONFIELD,maxct,maxct,nil)
	Duel.SetOperationInfo(0,CATEGORY_DESTROY,g,#g,0,0)
end
function s.desop(e,tp,eg,ep,ev,re,r,rp)
	local tg=Duel.GetChainInfo(0,CHAININFO_TARGET_CARDS)
	if tg then
		local g=tg:Filter(Card.IsRelateToEffect,nil,e)
		if g:GetCount()>0 then
			Duel.Destroy(g,REASON_EFFECT)
		end
	end
	--If Aristeros enabled this as a Quick Effect and it resolved during the opponent's turn,
	--banish 1 Aristeros from your GY. Banish it face-down so it does not create its own
	--banish-reward/search trigger and does not double-dip as soul fuel.
	if Duel.GetTurnPlayer()~=tp and Duel.IsExistingMatchingCard(s.aristerosbanfilter,tp,LOCATION_GRAVE,0,1,nil) then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_REMOVE)
		local rg=Duel.SelectMatchingCard(tp,s.aristerosbanfilter,tp,LOCATION_GRAVE,0,1,1,nil)
		if #rg>0 then
			Duel.Remove(rg,POS_FACEDOWN,REASON_EFFECT)
		end
	end
end
function s.selfsoulcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():IsPreviousLocation(LOCATION_ONFIELD) and Duel.IsExistingMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,1,nil)
end
function s.selfsoultg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return e:GetHandler():IsAbleToRemove() end
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,e:GetHandler(),1,0,0)
end
function s.selfsoulop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	if c:IsRelateToEffect(e) and mc and Duel.Remove(c,POS_FACEDOWN,REASON_EFFECT)>0 and c:IsLocation(LOCATION_REMOVED) then
		c:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
		mc:AddCounter(COUNTER_SOUL,1)
	end
end

function s.fsfilter(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_FIELD) and c:IsAbleToHand()
end
function s.fscost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:IsAbleToDeck() end
	Duel.SendtoDeck(c,nil,SEQ_DECKSHUFFLE,REASON_COST)
end
function s.fstg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.fsfilter,tp,LOCATION_DECK,0,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end
function s.fsop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
	local g=Duel.SelectMatchingCard(tp,s.fsfilter,tp,LOCATION_DECK,0,1,1,nil)
	if g:GetCount()>0 and Duel.SendtoHand(g,nil,REASON_EFFECT)>0 then
		Duel.ConfirmCards(1-tp,g)
		--Until the end of this turn, your opponent cannot respond to your Orichalcos Field Spell activations.
		local e1=Effect.CreateEffect(e:GetHandler())
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e1:SetCode(EFFECT_CANNOT_ACTIVATE)
		e1:SetTargetRange(0,1)
		e1:SetLabel(tp)
		e1:SetValue(s.fslimit)
		e1:SetReset(RESET_PHASE+PHASE_END)
		Duel.RegisterEffect(e1,tp)
	end
end
function s.fslimit(e,re,tp)
	local ch=Duel.GetCurrentChain()
	if ch==0 then return false end
	local te,p=Duel.GetChainInfo(ch,CHAININFO_TRIGGERING_EFFECT,CHAININFO_TRIGGERING_PLAYER)
	if p~=e:GetLabel() or not te then return false end
	local tc=te:GetHandler()
	return tc and te:IsHasType(EFFECT_TYPE_ACTIVATE) and tc:IsSetCard(SET_ORICHALCOS) and tc:IsType(TYPE_FIELD)
end
