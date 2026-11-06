#include "skilldialogregistry.h"
#include "skill.h"

#include "skilldialogs.h"

#include <QDialog>
#include <QHash>

QDialog *SkillDialogRegistry::dialogFor(const Skill *skill)
{
    if (skill == nullptr)
        return nullptr;

    const SkillDialogInfo &info = skill->dialogInfo();
    if (info.type.isEmpty())
        return nullptr;

    const QString name = skill->objectName();

    if (info.type == "guhuo")
        return GuhuoDialog::getInstance(name, info.param.contains("l"), info.param.contains("r"),
            info.param.contains("s"), info.param.contains("d"), info.param.contains("u"));
    if (info.type == "juguan")
        return JuguanDialog::getInstance(name, info.param);
    if (info.type == "tiansuan")
        return TiansuanDialog::getInstance(name, info.param);
    if (info.type == "youlong")
        return YoulongDialog::getInstance(name);
    if (info.type == "shefu")
        return ShefuDialog::getInstance(name);
    if (info.type == "caozhao")
        return CaozhaoDialog::getInstance(name);
    if (info.type == "taoluan")
        return TaoluanDialog::getInstance(name);
    if (info.type == "mobilejianying")
        return MobileJianyingDialog::getInstance(name);
    if (info.type == "huomo")
        return HuomoDialog::getInstance();
    if (info.type == "weidi")
        return WeidiDialog::getInstance();
    if (info.type == "pingjian")
        return PingjianDialog::getInstance();
    if (info.type == "huashen") {
        // HuashenDialog 不按 objectName 索引(getInstance 无参形态);
        // 但原代码两个技能(huashen / olhuashen)各有独立的 static 实例,
        // 为保持「主 exe 行为零变化」,这里按 objectName 各缓存一个。
        static QHash<QString, QDialog *> cache;
        if (!cache.contains(name))
            cache.insert(name, new HuashenDialog);
        return cache.value(name);
    }

    qWarning("SkillDialogRegistry: unknown dialog type '%s' for skill '%s'", qPrintable(info.type), qPrintable(name));
    return nullptr;
}

