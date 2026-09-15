#include "shixiaohong.h"
#include "room.h"
#include "roomthread.h"
#include "engine.h"
#include "standard-cards.h"
#include "maneuvering.h"
#include "clientplayer.h"
#include "structs.h"
#include <QDebug>

// ================== 小A 技能 ==================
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

// ⚠️ 关键修复：加上 hasSkill 检查，避免双将模式下对所有玩家的 Start 阶段误触发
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
        return target && target->isAlive()
            && target->hasSkill(objectName())
            && target->getPhase() == Player::Start;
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
class NuYuan : public TriggerSkill
{
public:
    NuYuan() : TriggerSkill("nuyuan")
    {
        events << DamageDone;
        frequency = Frequent;
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.from != player || damage.to == player || damage.damage == 0 || !damage.prevented)
            return false;

        if (player->askForSkillInvoke(this, QVariant::fromValue(damage.to))) {
            room->broadcastSkillInvoke(objectName());
            ServerPlayer *target = damage.to;
            int maxCards = qMin(2, target->getCardCount(true));
            if (maxCards > 0) {
                QList<int> to_discard;
                for (int i = 0; i < maxCards; ++i) {
                    int id = room->askForCardChosen(player, target, "he", objectName(), false, Card::MethodDiscard, to_discard);
                    if (id < 0) break;
                    to_discard << id;
                }
                if (!to_discard.isEmpty()) {
                    DummyCard dummy(to_discard);
                    room->throwCard(&dummy, target, player);
                }
            }
            return true;
        }
        return false;
    }
};

// 天聪：只监听受伤事件
class TianCong : public TriggerSkill
{
public:
    TianCong() : TriggerSkill("tiancong")
    {
        events << Damaged;
        frequency = Frequent;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName());
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        int times = damage.damage;

        for (int i = 0; i < times; ++i) {
            if (player->isDead()) break;
            if (!player->askForSkillInvoke(this))
                continue;

            room->broadcastSkillInvoke(objectName());

            QList<ServerPlayer *> targets = room->getOtherPlayers(player);
            QList<ServerPlayer *> selected = room->askForPlayersChosen(player, targets, objectName(), 0, 2, "@tiancong-choose");
            if (selected.isEmpty()) continue;

            QList<int> all_hand;
            foreach (ServerPlayer *p, selected)
                all_hand << p->handCards();

            if (all_hand.isEmpty()) continue;

            int want = qMin(2, all_hand.length());
            QList<int> to_get;
            room->fillAG(all_hand, player, QList<int>(), player, objectName());
            for (int j = 0; j < want; ++j) {
                int id = room->askForAG(player, all_hand, (j > 0), objectName());
                if (id == -1) break;
                all_hand.removeOne(id);
                to_get << id;
            }
            room->clearAG(player);

            if (!to_get.isEmpty()) {
                DummyCard dummy(to_get);
                player->obtainCard(&dummy);
            }
        }
        return false;
    }
};

// 麒麟
class QiLinProhibit : public ProhibitSkill
{
public:
    QiLinProhibit() : ProhibitSkill("#qilin-prohibit")
    {
        frequency = Compulsory;
    }

    virtual bool isProhibited(const Player *from, const Player *to, const Card *card, const QList<const Player *> &) const
    {
        Q_UNUSED(from);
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

    virtual int getExtraTargetNum(const Player *from, const Card *card) const
    {
        if (from->hasSkill("qilin") && card->isRed() && card->getTypeId() == Card::TypeTrick && !card->isKindOf("DelayedTrick"))
            return 1;
        return 0;
    }
};

// ================== 小红 技能 ==================

// 扩军：仅增加体力上限，不回复体力
class KuoJun : public TriggerSkill
{
public:
    KuoJun() : TriggerSkill("kuojun")
    {
        events << Damaged;
        frequency = Compulsory;
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.damage > 0) {
            int maxHp = player->getMaxHp();
            if (maxHp < 5) {
                room->sendCompulsoryTriggerLog(player, objectName());
                room->broadcastSkillInvoke(objectName());
                room->setPlayerProperty(player, "maxhp", maxHp + 1);
                // 不回复体力
            }
        }
        return false;
    }
};

// 自伤（回合开始时触发，可弃置任意判定牌）
class ZiShang : public TriggerSkill
{
public:
    ZiShang() : TriggerSkill("zishang")
    {
        events << EventPhaseStart;
        frequency = Frequent;
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName()) && target->getPhase() == Player::Start;
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &) const
    {
        if (player->getMaxHp() <= 1)
            return false;

        // ---------- 收集所有存活角色的判定牌 ----------
        QList<int> allJudgeCards;
        QMap<int, ServerPlayer *> cardOwner; // 牌ID -> 所属角色
        foreach (ServerPlayer *p, room->getAlivePlayers()) {
            foreach (int id, p->getJudgingAreaID()) {
                allJudgeCards << id;
                cardOwner[id] = p;
            }
        }

        if (allJudgeCards.isEmpty())
            return false;

        // ---------- 询问是否发动 ----------
        bool invoked = false;
        // 使用 getState()=="online" 判断真人玩家（比 isOnline() 更通用、更安全）
        if (player->getState() == "online") {
            QString choice = room->askForChoice(player, "zishang", "yes+no", QVariant());
            invoked = (choice == "yes");
        } else {
            invoked = player->askForSkillInvoke(this);
        }

        if (!invoked)
            return false;

        // ---------- 发动技能 ----------
        room->broadcastSkillInvoke(objectName());
        room->setPlayerProperty(player, "maxhp", player->getMaxHp() - 1);

        // ---------- 弃置一张判定牌 ----------
        room->fillAG(allJudgeCards, player, QList<int>(), player, "zishang");
        int cardId = room->askForAG(player, allJudgeCards, true, "zishang");
        room->clearAG(player);

        if (cardId != -1 && cardOwner.contains(cardId)) {
            ServerPlayer *owner = cardOwner[cardId];
            room->throwCard(cardId, owner, player);
        }

        return true;
    }
};

// 管教：限定技
class GuanJiao : public TriggerSkill
{
public:
    GuanJiao() : TriggerSkill("guanjiao")
    {
        events << DamageDone;
        frequency = Limited;
        limit_mark = "@guanjiao";
    }

    virtual bool triggerable(const ServerPlayer *target) const
    {
        return target && target->isAlive() && target->hasSkill(objectName()) && target->getMark(limit_mark) > 0;
    }

    virtual bool trigger(TriggerEvent, Room *room, ServerPlayer *player, QVariant &data) const
    {
        DamageStruct damage = data.value<DamageStruct>();
        if (damage.from != player || !damage.prevented || damage.damage == 0)
            return false;

        if (player->askForSkillInvoke(this, data)) {
            room->broadcastSkillInvoke(objectName());
            room->removePlayerMark(player, limit_mark);
            player->drawCards(2, objectName());
            room->sendCompulsoryTriggerLog(player, objectName());
            return true;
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
    // ⚠️ 关键修复：注册隐藏技能关联，确保双将/多将模式下 #huasheng_reset 能被正确触发
    related_skills.insert("huasheng", "#huasheng_reset");

    // ---- 小施 ----
    General *xiao_shi = new General(this, "xiao_shi", "wei", 4);
    xiao_shi->addSkill(new NuYuan);
    xiao_shi->addSkill(new TianCong);
    xiao_shi->addSkill(new QiLinProhibit);
    xiao_shi->addSkill(new QiLinTargetMod);
    related_skills.insert("qilin", "#qilin-prohibit");
    related_skills.insert("qilin", "#qilin-target");

    // ---- 小红 ----
    // 修正性别：小红为女性（true）
    General *xiao_hong = new General(this, "xiao_hong", "shu", 3, true);
    xiao_hong->addSkill(new KuoJun);
    xiao_hong->addSkill(new ZiShang);
    xiao_hong->addSkill(new GuanJiao);
}

ADD_PACKAGE(Shixiaohong)