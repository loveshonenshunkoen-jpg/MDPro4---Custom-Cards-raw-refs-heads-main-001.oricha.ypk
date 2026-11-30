--Orichalcos Engraged - Divine Serpent Geh
--Scripted for MD3Pro/EDOPro-style engines
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local CARD_MAUSOLEUM=30000013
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
	--Reveal this card in your hand; protect your Orichalcos engine until the end of your opponent's next turn
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_HAND)
	e1:SetCountLimit(1,{id,1})
	e1:SetCondition(s.revcon)
	e1:SetOperation(s.revop)
	c:RegisterEffect(e1)
	--While revealed: negate an opponent's response to your Orichalcos card/effect
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_TOGRAVE+CATEGORY_NEGATE)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_CHAINING)
	e2:SetRange(LOCATION_HAND)
	e2:SetCountLimit(1,{id,2})
	e2:SetCondition(s.negcon)
	e2:SetCost(s.negcost)
	e2:SetTarget(s.negtg)
	e2:SetOperation(s.negop)
	c:RegisterEffect(e2)
	--Original ATK becomes 1000 x the number of face-down banished cards
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_SET_BASE_ATTACK)
	e3:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e3:SetRange(LOCATION_HAND+LOCATION_MZONE)
	e3:SetCondition(s.atkcon)
	e3:SetValue(s.atkval)
	c:RegisterEffect(e3)
end
function s.revcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():GetFlagEffect(id)==0
end
function s.revop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) or not c:IsLocation(LOCATION_HAND) then return end
	Duel.ConfirmCards(1-tp,c)
	local reset=RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END
	--Keep this card revealed through your End Phase and until the end of your opponent's next turn.
	--The second reset count makes the reveal survive the current turn's End Phase and expire at the next End Phase after that.
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetCode(EFFECT_PUBLIC)
	e0:SetReset(reset,2)
	c:RegisterEffect(e0)
	c:RegisterFlagEffect(id,reset,0,2)
	--While it remains revealed in your hand, your opponent cannot respond to your Orichalcos Spell/Trap activations or Mausoleum activations/effects.
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e1:SetCode(EFFECT_CANNOT_ACTIVATE)
	e1:SetTargetRange(0,1)
	e1:SetLabelObject(c)
	e1:SetValue(s.chainlimit)
	e1:SetReset(RESET_PHASE+PHASE_END,2)
	Duel.RegisterEffect(e1,tp)
end
function s.isrevealed(c)
	return c and c:IsLocation(LOCATION_HAND) and c:GetFlagEffect(id)>0
end
function s.enginecard(c)
	return c and (c:IsSetCard(SET_ORICHALCOS) or c:IsCode(CARD_MAUSOLEUM))
end
function s.protectedactivation(c)
	return c and (c:IsCode(CARD_MAUSOLEUM) or (c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_SPELL+TYPE_TRAP)))
end
function s.chainlimit(e,re,tp)
	local c=e:GetLabelObject()
	if not s.isrevealed(c) then return false end
	local ch=Duel.GetCurrentChain()
	if ch==0 then return false end
	local te,p=Duel.GetChainInfo(ch,CHAININFO_TRIGGERING_EFFECT,CHAININFO_TRIGGERING_PLAYER)
	if p~=c:GetControler() or not te then return false end
	local tc=te:GetHandler()
	return s.protectedactivation(tc)
end
function s.prev_orichalcos_chain(tp)
	local ch=Duel.GetCurrentChain()
	if ch<2 then return false end
	local te,p=Duel.GetChainInfo(ch-1,CHAININFO_TRIGGERING_EFFECT,CHAININFO_TRIGGERING_PLAYER)
	if p~=tp or not te then return false end
	local tc=te:GetHandler()
	return s.enginecard(tc)
end
function s.negcon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return s.isrevealed(c) and rp==1-tp and Duel.IsChainNegatable(ev) and s.prev_orichalcos_chain(tp)
end
function s.tgfilter(c)
	return c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_MONSTER) and c:IsAbleToGrave()
end
function s.negcost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.tgfilter,tp,LOCATION_DECK,0,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local g=Duel.SelectMatchingCard(tp,s.tgfilter,tp,LOCATION_DECK,0,1,1,nil)
	if #g>0 then Duel.SendtoGrave(g,REASON_COST) end
end
function s.negtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
end
function s.mausfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.negop(e,tp,eg,ep,ev,re,r,rp)
	if Duel.NegateEffect(ev) then
		local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
		if mc then mc:AddCounter(COUNTER_SOUL,1) end
	end
end
function s.atkcon(e)
	local c=e:GetHandler()
	return c:IsLocation(LOCATION_MZONE) or s.isrevealed(c)
end
function s.fdremfilter(c)
	return c:IsFacedown()
end
function s.atkval(e,c)
	return Duel.GetMatchingGroupCount(s.fdremfilter,c:GetControler(),LOCATION_REMOVED,LOCATION_REMOVED,nil)*1000
end
