import Toybox.Application;
import Toybox.WatchUi;
import Toybox.Lang;

//! IronFistApp
//! Entry point for Iron Fist Watch Face
class IronFistApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new IronFistView()];
    }

    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}

function getApp() as IronFistApp {
    return Application.getApp() as IronFistApp;
}
