--The Great Leviathan
local s,id=GetID()
local COUNTER_SOUL=0x107a
local CARD_MAUSOLEUM=30000013
function s.initial_effect(c)
	--Fusion monster procedure is intentionally omitted; it is summoned by Mausoleum of Souls.
	c:EnableReviveLimit()
	--Must be Special Summoned by Mausoleum of Souls
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(s.splimit)
	c:RegisterEffect(e0)
	--Special Summon cannot be negated
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_CANNOT_DISABLE_SPSUMMON)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	c:RegisterEffect(e1)
	--ATK equals total printed ATK of all materials
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_SET_ATTACK_FINAL)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetValue(s.atkval)
	c:RegisterEffect(e2)
	--DEF equals total printed DEF of all materials
	local e3=e2:Clone()
	e3:SetCode(EFFECT_SET_DEFENSE_FINAL)
	e3:SetValue(s.defval)
	c:RegisterEffect(e3)
	--Unaffected by opponent's activated effects while it has 7+ materials
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_SINGLE)
	e4:SetCode(EFFECT_IMMUNE_EFFECT)
	e4:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e4:SetRange(LOCATION_MZONE)
	e4:SetValue(s.efilter)
	c:RegisterEffect(e4)
	--Detach 3 materials; send all opponent's cards to the GY
	local e5=Effect.CreateEffect(c)
	e5:SetDescription(aux.Stringid(id,0))
	e5:SetCategory(CATEGORY_TOGRAVE)
	e5:SetType(EFFECT_TYPE_QUICK_O)
	e5:SetCode(EVENT_FREE_CHAIN)
	e5:SetRange(LOCATION_MZONE)
	e5:SetHintTiming(0,TIMINGS_CHECK_MONSTER+TIMING_MAIN_END)
	e5:SetCountLimit(1,{id,1})
	e5:SetCost(s.wipecost)
	e5:SetTarget(s.wipetg)
	e5:SetOperation(s.wipeop)
	c:RegisterEffect(e5)
	--Absorb destroyed monster as material
	local e6=Effect.CreateEffect(c)
	e6:SetDescription(aux.Stringid(id,1))
	e6:SetCategory(CATEGORY_LEAVE_GRAVE)
	e6:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
	e6:SetCode(EVENT_BATTLE_DESTROYING)
	e6:SetCondition(s.abscon)
	e6:SetOperation(s.absop)
	c:RegisterEffect(e6)
	--Instant win check at the start of your Battle Phase with 10+ materials
	--Continuous effect: does not activate/start a Chain, so it cannot be activation-negated and cannot loop.
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e7:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e7:SetCode(EVENT_PHASE+PHASE_BATTLE_START)
	e7:SetRange(LOCATION_MZONE)
	e7:SetCondition(s.wincon)
	e7:SetOperation(s.winop)
	c:RegisterEffect(e7)
end
function s.splimit(e,se,sp,st)
	return se and se:GetHandler():IsCode(CARD_MAUSOLEUM)
end
function s.matstat(c,atk)
	local val=atk and c:GetTextAttack() or c:GetTextDefense()
	if val<0 then val=0 end
	return val
end
function s.atkval(e,c)
	local g=c:GetOverlayGroup()
	local sum=0
	for tc in aux.Next(g) do
		sum=sum+s.matstat(tc,true)
	end
	return sum
end
function s.defval(e,c)
	local g=c:GetOverlayGroup()
	local sum=0
	for tc in aux.Next(g) do
		sum=sum+s.matstat(tc,false)
	end
	return sum
end
function s.efilter(e,te)
	local c=e:GetHandler()
	return c:GetOverlayCount()>=7 and te:IsActivated() and te:GetOwnerPlayer()~=c:GetControler()
end
function s.wipecost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return e:GetHandler():CheckRemoveOverlayCard(tp,3,REASON_COST) end
	e:GetHandler():RemoveOverlayCard(tp,3,3,REASON_COST)
end
function s.wipetg(e,tp,eg,ep,ev,re,r,rp,chk)
	local g=Duel.GetMatchingGroup(Card.IsAbleToGrave,tp,0,LOCATION_ONFIELD,nil)
	if chk==0 then return #g>0 end
	Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,g,#g,0,0)
end
function s.wipeop(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetMatchingGroup(Card.IsAbleToGrave,tp,0,LOCATION_ONFIELD,nil)
	if #g>0 then Duel.SendtoGrave(g,REASON_EFFECT) end
end
function s.abscon(e,tp,eg,ep,ev,re,r,rp)
	local bc=e:GetHandler():GetBattleTarget()
	return bc and bc:IsLocation(LOCATION_GRAVE) and bc:IsType(TYPE_MONSTER)
end
function s.absop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local bc=c:GetBattleTarget()
	if c:IsRelateToEffect(e) and bc and bc:IsLocation(LOCATION_GRAVE) then
		Duel.Overlay(c,Group.FromCards(bc))
	end
end
function s.wincon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.GetTurnPlayer()==tp and e:GetHandler():GetOverlayCount()>=10
end
function s.winop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Win(tp,WIN_REASON_EXODIA)
end
