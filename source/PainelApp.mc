import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Ponto de entrada do mostrador.
class PainelApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    private var _view as CostaView?;

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var v = new CostaView();
        _view = v;
        return [v];
    }

    // Chamado quando voce muda as configuracoes no app Connect IQ do celular.
    function onSettingsChanged() as Void {
        var v = _view;
        if (v != null) {
            v.onSettings();
        }
        WatchUi.requestUpdate();
    }
}
