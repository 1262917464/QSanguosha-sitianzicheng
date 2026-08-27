#include "shixiaohong.h"
#include "room.h"
#include "roomthread.h"
#include "engine.h"
#include "standard-cards.h"
#include "maneuvering.h"
#include "clientplayer.h"
#include <QDebug>

// ================== 小A 技能 ==================
// 勇略（锁定技）
class NuoQi : public ProhibitSkill
{
public:
    NuoQi() : ProhibitSkill("nuoqi")
    {
        frequency = Compulsory;
    }

    virtual bool isProhibited(const Player *from, const Player *to, const Card *card, const QList<const Player *> &) const
    {
        Q_UNUSED(from);
        if (to && to->hasSkill(objectName())) {
            if (card->isBlack() && (card->isKindOf("TrickCard") || card->isKindOf("DelayedTrick")))
                return true;
        }
        return false;
    }
};

// 血溢
HuashengCard::HuashengCard()
{
    target_fixed = false;
    will_throw = true;
    handling_method = Card::MethodUse;
}

bool HuashengCard::targetFilter(const QList<const Player *> &targets, const Player *to_select, const Player *Self) const
{
    if (!targets.isEmpty())
        return false;
    if (Self->getPhase() == Player::Play) {
        return to_select == Self;
    } else {
        return to_select != nullptr && to_select->isAlive();
    }
}

bool HuashengCard::targetsFeasible(const QList<const Player *> &targets, const Player *Self) const
{
    Q_UNUSED(Self);
    if (targets.length() != 1)
        return false;
    const Player *target = targets.first();
    if (!target->isAlive())
        return false;
    return true;
}

void HuashengCard::use(Room *room, ServerPlayer *source, QList<ServerPlayer *> &targets) const
{
    if (source->getMark("huasheng_count") >= 3) {
        qDebug() << "Huasheng blocked (global limit)";
        return;
    }
    if (source->getMark("huasheng_used_this_round") > 0) {
        qDebug() << "Huasheng blocked (round limit)";
        return;
    }

    if (targets.isEmpty()) return;
    ServerPlayer *target = targets.first();
    if (!target->isAlive()) return;

    if (target->isWounded()) {
        room->recover(target, RecoverStruct("huasheng", source));
    } else {
        LogMessage log;
        log.type = "#NoTarget";
        log.from = target;
        room->sendLog(log);
    }

    int count = source->getMark("huasheng_count");
    source->setMark("huasheng_count", count + 1);
    source->setMark("huasheng_used_this_round", 1);
    qDebug() << "Huasheng used, new count:" << source->getMark("huasheng_count");
}

void HuashengCard::onEffect(CardEffectStruct &effect) const
{
    QList<ServerPlayer *> targets;
    targets << effect.to;
    use(effect.from->getRoom(), effect.from, targets);
}

const Card *HuashengCard::validate(CardUseStruct &card_use) const
{
    Q_UNUSED(card_use);
    const_cast<HuashengCard *>(this)->setUserString("peach");
    return this;
}

class HuashengVS : public OneCardViewAsSkill
{
public:
    HuashengVS() : OneCardViewAsSkill("huasheng")
    {
        filter_pattern = ".|.|.|hand";
    }

    virtual const Card *viewAs(const Card *originalCard) const
    {
        if (Self->getMark("huasheng_count") >= 3) {
            qDebug() << "Huasheng viewAs blocked: global limit";
            return nullptr;
        }
        if (Self->getMark("huasheng_used_this_round") > 0) {
            qDebug() << "Huasheng viewAs blocked: round limit";
            return nullptr;
        }
        HuashengCard *card = new HuashengCard;
        card->addSubcard(originalCard->getId());
        card->setSkillName(objectName());
        return card;
    }

    virtual bool isEnabledAtPlay(const Player *player) const
    {
        if (player->getPhase() != Player::Play)
            return false;
        if (player->getMark("huasheng_count") >= 3)
            return false;
        if (player->getMark("huasheng_used_this_round") > 0)
            return false;
        if (player->isKongcheng())
            return false;
        return true;
    }

    virtual bool isEnabledAtResponse(const Player *player, const QString &pattern) const
    {
        if (player->getMark("huasheng_count") >= 3)
            return false;
        if (player->getMark("huasheng_used_this_round") > 0)
            return false;
        if (pattern.contains("peach")) {
            return !player->isKongcheng();
        }
        return false;
    }
};

class HuashengReset : public TriggerSkill
{
public:
    HuashengReset() : TriggerSkill("#huasheng_reset")
    {
        events << EventPhaseStart;
        frequency = Compulsory;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->getPhase() == Player::Start;
    }

    virtual bool trigger(TriggerEvent, Room *, ServerPlayer *player, QVariant &) const
    {
        player->setMark("huasheng_used_this_round", 0);
        return false;
    }
};

// 决断（限定技）
class AoQi : public TriggerSkill
{
public:
    AoQi() : TriggerSkill("aoqi")
    {
        events << DamageInflicted;
        frequency = Limited;
        limit_mark = "@aoqi";
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName()) && target->getMark(limit_mark) > 0;
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        if (player->askForSkillInvoke(this, data)) {
            room->removePlayerMark(player, limit_mark);
            DamageStruct damage = data.value<DamageStruct>();
            damage.damage = 0;
            data = QVariant::fromValue(damage);
            room->sendCompulsoryTriggerLog(player, objectName());
            room->broadcastSkillInvoke(objectName());
            return true;
        }
        return false;
    }
};

// ================== 小施 技能 ==================
// 怒怨
class NuYuan : public TriggerSkill
{
public:
    NuYuan() : TriggerSkill("nuyuan")
    {
        events << DamageInflicted;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive();
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.from && damage.from->hasSkill(objectName()) && damage.from != player && damage.damage == 0) {
            // 伤害被防止（damage.damage 为 0）
            if (damage.from->askForSkillInvoke(this, QVariant::fromValue(player))) {
                room->broadcastSkillInvoke(objectName());
                // 弃置受伤角色两张牌
                int n = qMin(2, player->getCardCount(true));
                if (n > 0) {
                    QList<int> to_discard;
                    for (int i = 0; i < n; ++i) {
                        int id = room->askForCardChosen(damage.from, player, "he", objectName(), false, Card::MethodDiscard, to_discard);
                        if (id < 0) break;
                        to_discard << id;
                    }
                    if (!to_discard.isEmpty()) {
                        DummyCard dummy(to_discard);
                        room->throwCard(&dummy, player, damage.from);
                    }
                }
                return true;
            }
        }
        return false;
    }
};

// 天聪
class TianCong : public TriggerSkill
{
public:
    TianCong() : TriggerSkill("tiancong")
    {
        events << Damaged << HpLost;
        frequency = Frequent;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName());
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        // 伤害或体力流失量（无论1点还是多点，触发一次）
        if (!player->askForSkillInvoke(this))
            return false;

        room->broadcastSkillInvoke(objectName());

        // 选择至多两名角色
        QList<ServerPlayer *> targets = room->getAlivePlayers();
        targets.removeOne(player); // 通常不包括自己
        if (targets.isEmpty()) return false;

        QList<ServerPlayer *> selected = room->askForPlayersChosen(player, targets, objectName(), 0, 2, "@tiancong-choose");
        if (selected.isEmpty()) return false;

        // 收集所有选中的手牌
        QList<int> all_hand;
        foreach (ServerPlayer *p, selected) {
            all_hand << p->handCards();
        }

        if (all_hand.isEmpty()) return false;

        // 从所有手牌中选择两张获得（如果不足两张则获得全部）
        int want = qMin(2, all_hand.length());
        QList<int> to_get;
        while (to_get.length() < want) {
            // 让玩家选择一张手牌
            room->fillAG(all_hand, player, QList<int>(), player, objectName());
            int id = room->askForAG(player, all_hand, true, objectName());
            room->clearAG(player);
            if (id < 0) break; // 取消
            all_hand.removeOne(id);
            to_get << id;
        }

        if (!to_get.isEmpty()) {
            DummyCard dummy(to_get);
            player->obtainCard(&dummy);
        }

        return false;
    }
};

// 麒麟（延时锦囊无效 & 红色锦囊多目标）
class QiLinProhibit : public ProhibitSkill
{
public:
    QiLinProhibit() : ProhibitSkill("#qilin-prohibit")
    {
        frequency = Compulsory;
    }

    virtual bool isProhibited(const Player *from, const Player *to, const Card *card, const QList<const Player *> &) const
    {
        if (to && to->hasSkill("qilin") && card->isKindOf("DelayedTrick"))
            return true;
        return false;
    }
};

class QiLinTargetMod : public TargetModSkill
{
public:
    QiLinTargetMod() : TargetModSkill("#qilin-target")
    {
        frequency = NotFrequent;
    }

    int getExtraTargetNum(const Player *from, const Card *card) const
    {
        if (from->hasSkill("qilin") && card->isRed() && card->getTypeId() == Card::TypeTrick && !card->isKindOf("DelayedTrick"))
            return 1;
        return 0;
    }
};

// ================== 小红 技能 ==================
// 扩军
class KuoJun : public TriggerSkill
{
public:
    KuoJun() : TriggerSkill("kuojun")
    {
        events << Damaged;
        frequency = Compulsory;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName());
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.damage > 0) {
            int maxHp = player->getMaxHp();
            if (maxHp < 5) {
                room->changeMaxHpForAwakenSkill(player, 1, objectName());
                room->broadcastSkillInvoke(objectName());
                room->sendCompulsoryTriggerLog(player, objectName());
            }
        }
        return false;
    }
};

// 自伤
class ZiShang : public TriggerSkill
{
public:
    ZiShang() : TriggerSkill("zishang")
    {
        events << DamageCaused;
        frequency = NotCompulsory;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName());
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.from != player || damage.to == player || damage.chain || damage.transfer)
            return false;

        if (player->askForSkillInvoke(this, data)) {
            room->broadcastSkillInvoke(objectName());
            // 失去1点体力
            room->loseHp(HpLostStruct(player, 1, objectName(), player));
            // 伤害+1
            damage.damage++;
            data = QVariant::fromValue(damage);
            return true;
        }
        return false;
    }
};

// 管教
class GuanJiao : public TriggerSkill
{
public:
    GuanJiao() : TriggerSkill("guanjiao")
    {
        events << DamageInflicted;
        frequency = NotCompulsory;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive();
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.from && damage.from->hasSkill(objectName()) && damage.from != player && damage.damage == 0) {
            if (damage.from->askForSkillInvoke(this, QVariant::fromValue(player))) {
                room->broadcastSkillInvoke(objectName());
                damage.from->drawCards(2, objectName());
                return true;
            }
        }
        return false;
    }
};

// ================== Package ==================
ShixiaohongPackage::ShixiaohongPackage()
    : Package("shixiaohong")
{
    qDebug() << "Shixiaohong package loaded!";

    // ---- 小A ----
    General *xiao_a = new General(this, "xiao_a", "wu", 3, true);
    xiao_a->addSkill(new NuoQi);
    xiao_a->addSkill(new HuashengVS);
    xiao_a->addSkill(new HuashengReset);
    xiao_a->addSkill(new AoQi);
    addMetaObject<HuashengCard>();

    // ---- 小施 ----
    General *xiao_shi = new General(this, "xiao_shi", "wei", 4);
    xiao_shi->addSkill(new NuYuan);
    xiao_shi->addSkill(new TianCong);
    xiao_shi->addSkill(new QiLinProhibit);
    xiao_shi->addSkill(new QiLinTargetMod);
    // 关联麒麟的两个子技能
    related_skills.insert("qilin", "#qilin-prohibit");
    related_skills.insert("qilin", "#qilin-target");

    // ---- 小红 ----
    General *xiao_hong = new General(this, "xiao_hong", "shu", 3, false);
    xiao_hong->addSkill(new KuoJun);
    xiao_hong->addSkill(new ZiShang);
    xiao_hong->addSkill(new GuanJiao);
}

ADD_PACKAGE(Shixiaohong)
