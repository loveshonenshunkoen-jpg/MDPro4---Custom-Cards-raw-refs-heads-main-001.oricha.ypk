--Orichalcos Malevolence / Melevolence
local s,id=GetID()
local SET_ORICHALCOS=0xeac
local COUNTER_SOUL=0x107a
local FLAG_SOUL=30000013
local FLAG_GIGAS_GAIN=30000002
local CARD_MAUSOLEUM=30000013
function s.initial_effect(c)
	--Special Summon itself
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_SPSUMMON_PROC)
	e1:SetProperty(EFFECT_FLAG_UNCOPYABLE)
	e1:SetRange(LOCATION_HAND)
	e1:SetCondition(s.spcon)
	c:RegisterEffect(e1)
	--On Summon: add Mausoleum or an Orichalcos Field Spell
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_SUMMON_SUCCESS)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetCountLimit(1,{id,1})
	e2:SetTarget(s.thtg)
	e2:SetOperation(s.thop)
	c:RegisterEffect(e2)
	local e3=e2:Clone()
	e3:SetCode(EVENT_SPSUMMON_SUCCESS)
	c:RegisterEffect(e3)
	--Curse/absorb 1 opponent's monster
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,1))
	e4:SetCategory(CATEGORY_DISABLE+CATEGORY_REMOVE)
	e4:SetType(EFFECT_TYPE_IGNITION)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCountLimit(1,{id,2})
	e4:SetTarget(s.abstg)
	e4:SetOperation(s.absop)
	c:RegisterEffect(e4)
	--If sent from field to GY: become a soul
	local e5=Effect.CreateEffect(c)
	e5:SetDescription(aux.Stringid(id,2))
	e5:SetCategory(CATEGORY_REMOVE)
	e5:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e5:SetCode(EVENT_TO_GRAVE)
	e5:SetProperty(EFFECT_FLAG_DELAY)
	e5:SetCountLimit(1,{id,3})
	e5:SetCondition(s.selfsoulcon)
	e5:SetTarget(s.selfsoultg)
	e5:SetOperation(s.selfsoulop)
	c:RegisterEffect(e5)
end
function s.mausfilter(c)
	return c:IsFaceup() and c:IsCode(CARD_MAUSOLEUM)
end
function s.orichfield(c)
	return c:IsFaceup() and c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_FIELD)
end
function s.anymonster(c)
	return c:IsType(TYPE_MONSTER)
end
function s.spcon(e,c)
	if c==nil then return true end
	local tp=c:GetControler()
	return Duel.GetLocationCount(tp,LOCATION_MZONE)>0 and (not Duel.IsExistingMatchingCard(s.anymonster,tp,LOCATION_MZONE,0,1,nil) or Duel.IsExistingMatchingCard(s.orichfield,tp,LOCATION_FZONE,0,1,nil))
end
function s.thfilter(c)
	return (c:IsCode(CARD_MAUSOLEUM) or (c:IsSetCard(SET_ORICHALCOS) and c:IsType(TYPE_FIELD))) and c:IsAbleToHand()
end
function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK,0,1,nil) end
	Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end
function s.thop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
	local g=Duel.SelectMatchingCard(tp,s.thfilter,tp,LOCATION_DECK,0,1,1,nil)
	if #g>0 then
		Duel.SendtoHand(g,nil,REASON_EFFECT)
		Duel.ConfirmCards(1-tp,g)
	end
end
function s.absfilter(c)
	return c:IsFaceup() and c:IsType(TYPE_MONSTER) and not c:IsDisabled() and c:IsAbleToRemove()
end
function s.abstg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsControler(1-tp) and chkc:IsLocation(LOCATION_MZONE) and s.absfilter(chkc) end
	if chk==0 then return Duel.IsExistingTarget(s.absfilter,tp,0,LOCATION_MZONE,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local g=Duel.SelectTarget(tp,s.absfilter,tp,0,LOCATION_MZONE,1,1,nil)
	Duel.SetOperationInfo(0,CATEGORY_DISABLE,g,1,0,0)
	Duel.SetOperationInfo(0,CATEGORY_REMOVE,g,1,0,0)
end
function s.absop(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	local mc=Duel.GetFirstMatchingCard(s.mausfilter,tp,LOCATION_ONFIELD,0,nil)
	if not (tc and tc:IsRelateToEffect(e)) then return end
	Duel.NegateRelatedChain(tc,RESET_TURN_SET)
	local e1=Effect.CreateEffect(e:GetHandler())
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_DISABLE)
	e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
	tc:RegisterEffect(e1)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_DISABLE_EFFECT)
	tc:RegisterEffect(e2)
	if mc and Duel.Remove(tc,POS_FACEDOWN,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_REMOVED) then
		tc:RegisterFlagEffect(FLAG_SOUL,RESET_EVENT+RESETS_STANDARD,0,1)
			Duel.RegisterFlagEffect(0,FLAG_GIGAS_GAIN,0,0,1)
			Duel.RegisterFlagEffect(1,FLAG_GIGAS_GAIN,0,0,1)
		mc:AddCounter(COUNTER_SOUL,1)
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
