#include <gtest/gtest.h>

#include <QPointer>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>
#include <memory>
#include <vector>

#include "control/controlobject.h"
#include "test/mixxxtest.h"

namespace {

class QmlLoopTest : public MixxxTest {
  protected:
    const QString m_group = QStringLiteral("[LoopLayoutTest]");
    std::vector<std::unique_ptr<ControlObject>> m_controls;

    ControlObject* addControl(const QString& key, double value = 0.0) {
        auto& control = m_controls.emplace_back(
                std::make_unique<ControlObject>(ConfigKey(m_group, key)));
        control->set(value);
        return control.get();
    }

    static QList<QQuickItem*> buttons(QQuickItem* pParent) {
        QList<QQuickItem*> result;
        for (auto* pItem : pParent->childItems()) {
            if (pItem->property("currentSize").isValid()) {
                result.append(pItem);
            } else {
                result.append(buttons(pItem));
            }
        }
        return result;
    }
};

TEST_F(QmlLoopTest, ResizeAndRetunePreserveLoopButtons) {
    for (const auto* key : {"beatloop_activate", "loop_halve", "loop_double", "loop_in", "loop_out", "reloop_toggle"}) {
        addControl(QString::fromLatin1(key));
    }
    addControl(QStringLiteral("track_loaded"), 1.0);
    auto* pEnabled = addControl(QStringLiteral("loop_enabled"));
    auto* pSize = addControl(QStringLiteral("beatloop_size"), 4.0);
    for (double size = 1.0 / 32; size <= 512; size *= 2) {
        addControl(QStringLiteral("beatloop_%1_activate").arg(size));
    }
    auto* pActivate = ControlObject::getControl(m_group, QStringLiteral("beatloop_8_activate"));
    ASSERT_TRUE(pActivate);
    QSignalSpy activation(pActivate, &ControlObject::valueChanged);
    ASSERT_TRUE(activation.isValid());
    QQmlEngine engine;
    QQuickWindow window;
    engine.addImportPath(QStringLiteral(":/mixxx.org/imports"));
    QQmlComponent component(&engine,
            QUrl::fromLocalFile(QStringLiteral(RESOURCE_FOLDER "/qml/Deck/Loop.qml")));
    ASSERT_TRUE(component.isReady()) << qPrintable(component.errorString());
    std::unique_ptr<QObject> root(component.createWithInitialProperties(
            {{QStringLiteral("group"), m_group},
                    {QStringLiteral("width"), 185},
                    {QStringLiteral("height"), 92}}));
    auto* pLoop = qobject_cast<QQuickItem*>(root.get());
    ASSERT_TRUE(pLoop) << qPrintable(component.errorString());

    pLoop->setParentItem(window.contentItem());
    window.resize(220, 92);
    window.show();
    ASSERT_TRUE(QTest::qWaitForWindowExposed(&window));
    const auto click = [&window](QQuickItem* pButton) {
        const auto center = pButton->mapToScene(pButton->boundingRect().center()).toPoint();
        ASSERT_TRUE(pButton->isVisible());
        ASSERT_TRUE(pButton->isEnabled());
        ASSERT_TRUE(QRect(QPoint(), window.size()).contains(center));
        QTest::mouseClick(&window, Qt::LeftButton, Qt::NoModifier, center);
    };
    auto labels = [pLoop]() {
        QStringList result;
        const auto items = buttons(pLoop);
        for (auto* pButton : items) {
            if (pButton->isVisible()) {
                result.append(pButton->property("text").toString());
            }
        }
        return result.join(QLatin1Char(' '));
    };
    ASSERT_QSTRING_EQ(QStringLiteral("2 4 8"), labels());
    const auto initial = buttons(pLoop);
    QPointer<QQuickItem> first = initial.front();
    for (int i = 0; i < 3; ++i) {
        pLoop->setWidth(120);
        EXPECT_QSTRING_EQ(QStringLiteral("4"), labels());
        pLoop->setWidth(151);
        EXPECT_QSTRING_EQ(QStringLiteral("2 4"), labels());
        pLoop->setWidth(220);
        EXPECT_QSTRING_EQ(QStringLiteral("1 2 4 8"), labels());
        pLoop->setWidth(185);
        EXPECT_QSTRING_EQ(QStringLiteral("2 4 8"), labels());
        application()->processEvents();
        ASSERT_TRUE(first && buttons(pLoop) == initial) << "loop-delegates-retained";
    }
    EXPECT_TRUE(activation.isEmpty());
    pEnabled->set(1);
    pSize->set(1.0 / 32);
    application()->processEvents();
    EXPECT_QSTRING_EQ(QStringLiteral("1/32 1/16 1/8"), labels());
    pSize->set(512);
    EXPECT_QSTRING_EQ(QStringLiteral("128 256 512"), labels());
    pSize->set(16);
    EXPECT_QSTRING_EQ(QStringLiteral("8 16 32"), labels());
    ASSERT_TRUE(first && buttons(pLoop) == initial);
    EXPECT_DOUBLE_EQ(first->property("currentSize").toDouble(), 8.0);
    click(first);
    EXPECT_DOUBLE_EQ(pSize->get(), 8.0);
    EXPECT_TRUE(activation.isEmpty());
    pEnabled->set(0);
    const auto current = buttons(pLoop);
    ASSERT_GE(current.size(), 2);
    EXPECT_QSTRING_EQ(QStringLiteral("4 8 16"), labels());
    click(current[1]);
    ASSERT_EQ(activation.size(), 2);
    EXPECT_DOUBLE_EQ(activation[0][0].toDouble(), 1);
    EXPECT_DOUBLE_EQ(activation[1][0].toDouble(), 0);
}

} // namespace
