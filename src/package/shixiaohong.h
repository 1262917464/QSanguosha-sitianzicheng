#ifndef SHIXIAOHONG_H
#define SHIXIAOHONG_H

#include "package.h"
#include "card.h"
#include "standard.h"

class HuashengCard : public SkillCard
{
    Q_OBJECT

public:
    Q_INVOKABLE HuashengCard();
    virtual bool targetFilter(const QList<const Player *> &targets, const Player *to_select, const Player *Self) const;
    virtual bool targetsFeasible(const QList<const Player *> &targets, const Player *Self) const;
    virtual void onEffect(CardEffectStruct &effect) const;
    virtual const Card *validate(CardUseStruct &card_use) const;
    virtual void use(Room *room, ServerPlayer *source, QList<ServerPlayer *> &targets) const;
};

class ShixiaohongPackage : public Package
{
    Q_OBJECT

public:
    ShixiaohongPackage();
};

#endif // SHIXIAOHONG_H
