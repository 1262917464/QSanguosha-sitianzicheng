import QtQuick 2.4
//import QtQuick.Controls 1.3
//import QtGraphicalEffects 1.0

Item {
    id: animationRoot
    // 全局关闭函数 - 所有子QML都可以调用
    function closeEffect() {
        if (typeof qmlLoader !== 'undefined') {
            qmlLoader.closeFromQml();
        } else {
            animationRoot.animationCompleted();
        }
    }
    // 特效完成信号
    signal animationCompleted()/*

    // 安全兜底：若子QML因任何原因(加载失败/脚本报错)未能主动关闭，超时后强制关闭，
    // 避免透明覆盖层一直挡在最上层导致界面无法交互。
    Timer {
        id: safetyTimer
        interval: 4444
        running: true
        onTriggered: closeEffect()
    }*/

    // 主加载器容器
    Loader {
        id: mainLoader
        anchors.fill: parent
        focus: true
		onLoaded: {
			item.focus = true
			item.enabled = false
			item.forceActiveFocus()
			// 将关闭函数传递给子QML
			item.parentCloseEffect = closeEffect;
		}
        source: {
            if (!hero) return "";
            const parts = hero.split(":");
            return parts.length === 1 ? "Default.qml" : parts[0] + ".qml";
        }
    }
}