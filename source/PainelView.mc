import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

// Mostrador "Painel do Dia".
// Layout: anel de passos na borda, data em cima, hora grande no centro,
// tres dados configuraveis (cima, esquerda, direita) e modo always-on.
class PainelView extends WatchUi.WatchFace {

    // Cores de destaque disponiveis nas configuracoes (mesma ordem do settings.xml).
    private const ACCENTS = [0xFF6A00, 0x00A2FF, 0x3CE05A, 0xFF2D7A, 0xFFC400];

    private const LABELS = ["PASSOS", "FC", "BATERIA", "BODY BAT", "TEMP", "KCAL"];

    private var _sleeping as Boolean = false;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
    }

    // A tela entra em modo de baixo consumo (always-on).
    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    // O usuario levantou o pulso.
    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var clock = System.getClockTime();
        var timeStr = formatTime(clock);

        if (_sleeping) {
            drawAlwaysOn(dc, cx, cy, clock, timeStr);
            return;
        }

        var accent = getAccent();

        drawStepsRing(dc, cx, cy, (w < h ? w : h) / 2 - 8, accent);

        // Data (ex.: "Ter 1")
        var now = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$ $2$", [now.day_of_week, now.day]);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 105, Graphics.FONT_SMALL, dateStr.toUpper(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Hora
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 10, Graphics.FONT_NUMBER_THAI_HOT, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (getBool("ShowSeconds")) {
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy + 50, Graphics.FONT_TINY, clock.sec.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        // Dados configuraveis
        drawField(dc, cx, cy - 150, getNumber("TopField", 2), accent);
        drawField(dc, cx - 80, cy + 95, getNumber("LeftField", 0), accent);
        drawField(dc, cx + 80, cy + 95, getNumber("RightField", 1), accent);
    }

    // ---------- Desenho ----------

    // Always-on: so a hora em cinza, deslocada alguns pixels a cada minuto contra burn-in.
    private function drawAlwaysOn(dc as Graphics.Dc, cx as Number, cy as Number, clock as System.ClockTime, timeStr as String) as Void {
        var shift = (clock.min % 5) * 3 - 6;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + shift, cy + shift, Graphics.FONT_NUMBER_MEDIUM, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawStepsRing(dc as Graphics.Dc, cx as Number, cy as Number, r as Number, accent as Number) as Void {
        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;

        dc.setPenWidth(8);
        dc.setColor(0x222222, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r);

        if (steps == null || goal == null || goal <= 0 || steps <= 0) {
            return;
        }
        var pct = steps.toFloat() / goal.toFloat();
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        if (pct >= 1.0) {
            dc.drawCircle(cx, cy, r);
        } else {
            var end = 90 - (360 * pct).toNumber();
            if (end != 90) {
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, end);
            }
        }
        dc.setPenWidth(1);
    }

    private function drawField(dc as Graphics.Dc, x as Number, y as Number, field as Number, accent as Number) as Void {
        if (field < 0 || field >= LABELS.size()) {
            return;
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 18, Graphics.FONT_XTINY, LABELS[field], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 10, Graphics.FONT_SMALL, getFieldValue(field), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ---------- Dados ----------

    private function getFieldValue(field as Number) as String {
        switch (field) {
            case 0: {
                var steps = ActivityMonitor.getInfo().steps;
                return steps != null ? steps.toString() : "--";
            }
            case 1: {
                var hr = Activity.getActivityInfo().currentHeartRate;
                return hr != null ? hr.toString() : "--";
            }
            case 2: {
                return System.getSystemStats().battery.toNumber().toString() + "%";
            }
            case 3: {
                return getBodyBattery();
            }
            case 4: {
                var cond = Weather.getCurrentConditions();
                if (cond != null) {
                    var temp = cond.temperature;
                    if (temp != null) {
                        return temp.toString() + "°";
                    }
                }
                return "--";
            }
            case 5: {
                var cal = ActivityMonitor.getInfo().calories;
                return cal != null ? cal.toString() : "--";
            }
        }
        return "--";
    }

    private function getBodyBattery() as String {
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getBodyBatteryHistory)) {
            return "--";
        }
        var it = SensorHistory.getBodyBatteryHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST});
        var sample = it.next();
        if (sample != null) {
            var value = sample.data;
            if (value != null) {
                return value.toNumber().toString();
            }
        }
        return "--";
    }

    // ---------- Configuracoes ----------

    private function getAccent() as Number {
        var idx = getNumber("AccentColor", 0);
        if (idx < 0 || idx >= ACCENTS.size()) {
            idx = 0;
        }
        return ACCENTS[idx] as Number;
    }

    private function getNumber(key as String, fallback as Number) as Number {
        var v = Application.Properties.getValue(key);
        return v instanceof Number ? v : fallback;
    }

    private function getBool(key as String) as Boolean {
        var v = Application.Properties.getValue(key);
        return v instanceof Boolean ? v : false;
    }

    private function formatTime(clock as System.ClockTime) as String {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return Lang.format("$1$:$2$", [hour.format("%02d"), clock.min.format("%02d")]);
    }
}
