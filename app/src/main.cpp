#include <bb/cascades/Application>
#include <bb/cascades/QmlDocument>
#include <bb/cascades/AbstractPane>
#include <QDeclarativeContext>

#include "AddonSetup.h"
#include "VolteSettings.h"

using namespace bb::cascades;

Q_DECL_EXPORT int main(int argc, char **argv)
{
    Application app(argc, argv);

    VolteSettings settings;
    AddonSetup setup;
    QmlDocument *qml = QmlDocument::create("asset:///main.qml").parent(&app);
    qml->setContextProperty("settings", &settings);
    qml->setContextProperty("setup", &setup);

    AbstractPane *root = qml->createRootObject<AbstractPane>();
    app.setScene(root);

    return app.exec();
}
