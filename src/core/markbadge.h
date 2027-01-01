#ifndef MARKBADGE_H
#define MARKBADGE_H

#include <QString>
#include <QPixmap>
#include <QPainter>
#include <QFont>
#include <QFontMetrics>
#include <QBuffer>
#include <QByteArray>
#include <QPainterPath>
#include <QGuiApplication>


// 限定技等 mark 图标:免去制作 image/mark/*.png。
// 这里用 QPainter 现画一个「圆点 + 文字」的小徽标,编码成 PNG data URI,
// 直接嵌进富文本 <img>,从而去掉对外部图片文件的依赖。
// 调用方自行决定:若 image/mark/<key>.png 真实存在,可继续用原文件;
// 缺失时再回退到本函数生成的徽标(达到类似效果即可)。
inline QString generateMarkBadgeDataUri(const QString &label)
{
    // 无头模式(QCoreApplication:selftest / -server)没有平台窗口,
    // QFontMetrics/字体加载会走 qFatal 直接杀进程;此时退回纯文本徽标。
    // 注意:Qt6 的 qGuiApp 只是 QCoreApplication::instance() 的强制转换,
    // selftest/-server 下同样非空,不能用它判断有没有 GUI;必须用
    // qobject_cast 识别真实 QGuiApplication(修复 0xC0000602 fail-fast)。
    if (qobject_cast<QGuiApplication *>(QCoreApplication::instance()) == nullptr)
        return QString("【%1】").arg(label);

    const int h = 15;
    const int dot = 9;
    const int gap = 2;
    const int frameInset = 1;

    QFont font;
    font.setPointSize(9);
    font.setBold(true);
    QFontMetrics fm(font);
#if QT_VERSION >= QT_VERSION_CHECK(5, 11, 0)
    const int tw = fm.horizontalAdvance(label);
#else
    const int tw = fm.width(label);
#endif
    const int w = dot + gap + tw;

    QPixmap pix(w, h);
    pix.fill(Qt::transparent);

    QPainter p(&pix);
    p.setRenderHint(QPainter::Antialiasing, true);

    // 外框:圆角矩形描边,框住文字与圆点
    QPen framePen(QColor(192, 57, 43), 1.5);
    framePen.setJoinStyle(Qt::RoundJoin);
    p.setPen(framePen);
    p.setBrush(Qt::NoBrush);
    p.drawRoundedRect(QRectF(frameInset, frameInset, w - 2 * frameInset, h - 2 * frameInset), 4, 4);

    // 文字:红色填充 + 白色描边,保证深浅背景都清晰
    QPainterPath tp;
    tp.addText(w/2-tw/2, (h + fm.ascent() - fm.descent()) / 2, font, label);
    p.setPen(QPen(Qt::white, 0.5, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p.setBrush(QColor(200, 30, 20));
    p.drawPath(tp);

    QByteArray ba;
    QBuffer buf(&ba);
    buf.open(QIODevice::WriteOnly);
    pix.save(&buf, "PNG");
    buf.close();

    return QStringLiteral("<img src=\"data:image/png;base64,%1\">")
        .arg(QString::fromLatin1(ba.toBase64()));
}

#endif // MARKBADGE_H