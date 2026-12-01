import Toybox.Activity;
import Toybox.Application;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.WatchUi;

// Costa Neon: cidade praiana ao por do sol com HUD de jogo de mundo aberto.
// Fundo: resources/drawables/costa_bg.png (390x390, trocavel).
class CostaView extends WatchUi.WatchFace {

    private const INK = 0x1A0730;
    private const PINK = 0xFF3D9A;
    private const DIAS = ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SAB"];
    private const MESES = ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"];
    // Cena: 0 Costa, 1 terror (sexta 13 / Halloween), 2 Natal, 3 Reveillon, 4 niver masc., 5 niver fem.
    // DEBUG_SCENE >= 0 forca uma cena (so para testar no simulador).
    private const DEBUG_SCENE = -1;
    // Paletas das datas especiais, na ordem Natal, Reveillon, niver masc., niver fem.
    private const FX_ACC = [0x2EE86A, 0xFFD23F, 0x4CC3FF, 0xFF3D9A];
    private const FX_MAP = [0x06180C, 0x0C0A04, 0x04101E, 0x14061E];
    private const FX_TAPE = [0x0B3A1E, 0x1A1404, 0x1A4A8A, 0xFF3D9A];
    private const FX_LINE = [0xFFD23F, 0xFFD23F, 0xFFD23F, 0xFFD6EA];
    private const FX_TXT = [0xFFFFFF, 0xFFF3CF, 0xFFFFFF, 0xFFFFFF];
    private const FX_INK = [0x1A0508, 0x1E1400, 0x06123A, 0x2A0620];
    private const FX_BB = [0x2EE86A, 0xFFD23F, 0x7DFFB0, 0x7DFFB0];
    private const FX_BAT = [0xFFD23F, 0xFFFFFF, 0xFFD23F, 0x4CC3FF];
    private const FX_HEART = [0xFF3B3B, 0xFF4FA3, 0xFF4A4A, 0xFF3D9A];

    private var _bg as WatchUi.BitmapResource?;
    private var _time as Array<WatchUi.BitmapResource> = [];
    private var _cash as Array<WatchUi.BitmapResource> = [];
    private var _banner as WatchUi.BitmapResource?;
    private var _fLabel as WatchUi.FontResource?;
    private var _fTape as WatchUi.FontResource?;
    private var _fSmall as WatchUi.FontResource?;
    private var _anim as WatchUi.AnimationLayer?;
    private var _hud as WatchUi.Layer?;
    private var _tapeBmp as Graphics.BufferedBitmap?;
    private var _sleeping as Boolean = false;
    private var _awakeTicks as Number = 0;
    private var _f13 as Boolean = false;
    private var _hal as Array<WatchUi.BitmapResource> = [];
    private var _halc as Array<WatchUi.BitmapResource> = [];
    private var _theme as Boolean = false;
    private var _scene as Number = 0;
    private var _fxd as Array<WatchUi.BitmapResource> = [];
    private var _fxc as Array<WatchUi.BitmapResource> = [];

    function initialize() {
        WatchFace.initialize();
        // Cena animada (10 fps, loop de 10 s) atrás; HUD numa camada por cima.
        if (WatchUi has :AnimationLayer) {
            _scene = pickScene();
            _f13 = _scene == 1;
            _anim = newScene();
            _hud = new WatchUi.Layer({:locX => 0, :locY => 0, :width => 390, :height => 390});
        }
    }

    private function prop(key as String, def as Number) as Number {
        var v = Application.Properties.getValue(key);
        return v instanceof Number ? v : def;
    }

    // Escolhe a cena do dia. Prioridade: aniversario, Natal, Reveillon, terror.
    private function pickScene() as Number {
        if (DEBUG_SCENE >= 0) {
            return DEBUG_SCENE;
        }
        var i = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var d = i.day as Number;
        var m = i.month as Number;
        var on = Application.Properties.getValue("SpecialDates");
        if (!(on instanceof Boolean) || on) {
            if (d == prop("BirthDay", 2) && m == prop("BirthMonth", 7)) {
                return isFemale() ? 5 : 4;
            }
            if (m == 12 && (d == 24 || d == 25)) {
                return 2;
            }
            if ((m == 12 && d == 31) || (m == 1 && d == 1)) {
                return 3;
            }
        }
        // Sexta-feira 13 ou Halloween (31/10)
        if ((d == 13 && (i.day_of_week as Number) == 6) || (d == 31 && m == 10)) {
            return 1;
        }
        return 0;
    }

    // Sexo do perfil Garmin escolhe a cor do aniversario (padrao: masculino).
    private function isFemale() as Boolean {
        var p = UserProfile.getProfile();
        return p != null && p.gender != null && p.gender == UserProfile.GENDER_FEMALE;
    }

    // Idade a partir do ano de nascimento do perfil Garmin (0 se nao houver).
    private function age() as Number {
        var p = UserProfile.getProfile();
        if (p == null || p.birthYear == null) {
            return 0;
        }
        var y = (Gregorian.info(Time.now(), Time.FORMAT_SHORT).year as Number) - (p.birthYear as Number);
        return y > 0 && y < 120 ? y : 0;
    }

    private function newScene() as WatchUi.AnimationLayer {
        var ids = [Rez.Drawables.costaloop, Rez.Drawables.f13loop, Rez.Drawables.natalloop,
                   Rez.Drawables.revloop, Rez.Drawables.nivmloop, Rez.Drawables.nivfloop];
        return new WatchUi.AnimationLayer(ids[_scene], null);
    }

    // Chamado quando as configuracoes mudam no celular.
    function onSettings() as Void {
        syncScene();
        playLoop();
        WatchUi.requestUpdate();
    }

    // Troca a cena quando o dia vira (uma data especial entra ou sai).
    private function syncScene() as Void {
        var sc = pickScene();
        if (sc == _scene) {
            return;
        }
        _scene = sc;
        _f13 = sc == 1;
        _hal = [];
        _halc = [];
        _fxd = [];
        _fxc = [];
        var old = _anim;
        if (old != null) {
            old.stop();
            removeLayer(old);
            var a = newScene();
            _anim = a;
            insertLayer(a, 0);
        }
    }

    function playLoop() as Void {
        var a = _anim;
        if (a != null && !_sleeping) {
            a.setVisible(true);
            a.play({:delegate => new CostaAnimDelegate(self)});
        }
    }

    function onShow() as Void {
        playLoop();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        var a = _anim;
        var h = _hud;
        if (a != null && h != null) {
            addLayer(a);
            addLayer(h);
        } else {
            _bg = WatchUi.loadResource(Rez.Drawables.CostaBg) as WatchUi.BitmapResource;
        }
        if (Graphics has :createBufferedBitmap) {
            _tapeBmp = Graphics.createBufferedBitmap({:width => 196, :height => 42}).get() as Graphics.BufferedBitmap;
        }
        var t = [Rez.Drawables.Time0, Rez.Drawables.Time1, Rez.Drawables.Time2, Rez.Drawables.Time3, Rez.Drawables.Time4,
                 Rez.Drawables.Time5, Rez.Drawables.Time6, Rez.Drawables.Time7, Rez.Drawables.Time8, Rez.Drawables.Time9,
                 Rez.Drawables.TimeColon];
        for (var i = 0; i < t.size(); i++) {
            _time.add(WatchUi.loadResource(t[i]) as WatchUi.BitmapResource);
        }
        var c = [Rez.Drawables.Cash0, Rez.Drawables.Cash1, Rez.Drawables.Cash2, Rez.Drawables.Cash3, Rez.Drawables.Cash4,
                 Rez.Drawables.Cash5, Rez.Drawables.Cash6, Rez.Drawables.Cash7, Rez.Drawables.Cash8, Rez.Drawables.Cash9,
                 Rez.Drawables.CashDollar, Rez.Drawables.CashDot];
        for (var i = 0; i < c.size(); i++) {
            _cash.add(WatchUi.loadResource(c[i]) as WatchUi.BitmapResource);
        }
        _banner = WatchUi.loadResource(Rez.Drawables.GoalBanner) as WatchUi.BitmapResource;
        _fLabel = WatchUi.loadResource(Rez.Fonts.Label) as WatchUi.FontResource;
        _fTape = WatchUi.loadResource(Rez.Fonts.Tape) as WatchUi.FontResource;
        _fSmall = WatchUi.loadResource(Rez.Fonts.Small) as WatchUi.FontResource;
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        var a = _anim;
        if (a != null) {
            a.setVisible(false);
        }
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        _awakeTicks = 0;
        syncScene();
        playLoop();
        WatchUi.requestUpdate();
    }

    function onUpdate(viewDc as Graphics.Dc) as Void {
        var h = _hud;
        var animated = _anim != null && h != null;
        var dc = viewDc;
        if (h != null) {
            var ld = h.getDc();
            if (ld != null) {
                dc = ld;
            }
        }
        var clock = System.getClockTime();
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var hh = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hh = hh % 12;
            if (hh == 0) { hh = 12; }
        }
        var timeStr = hh.format("%02d") + ":" + clock.min.format("%02d");
        var leet = clock.hour == 13 && clock.min == 37;
        var dDay = info.day as Number;
        var dDow = info.day_of_week as Number;
        var dMon = info.month as Number;
        var friday13 = animated ? _f13 : (dDay == 13 && dDow == 6) || (dDay == 31 && dMon == 10) || DEBUG_SCENE == 1;

        if (_sleeping || !animated) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        } else {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        }
        dc.clear();

        if (_sleeping) {
            drawAod(dc, clock, timeStr);
            return;
        }
        _awakeTicks++;

        var bg = _bg;
        if (bg != null) {
            dc.drawBitmap(0, 0, bg);
        }

        var am = ActivityMonitor.getInfo();
        var steps = am.steps != null ? am.steps as Number : 0;
        var goal = am.stepGoal != null ? am.stepGoal as Number : 10000;
        var stress = am has :stressScore && am.stressScore != null ? am.stressScore as Number : 0;

        if (!animated) {
            drawAmbient(dc, clock.sec);
        }

        _theme = friday13;

        // Dinheiro = passos
        if (steps >= goal && goal > 0 && _awakeTicks <= 6) {
            var b = _banner;
            if (b != null) {
                dc.drawBitmap(195 - b.getWidth() / 2, 40, b);
            }
        } else {
            var cashEnd = drawCash(dc, steps, 180, 58);
            drawCaption(dc, cashEnd + 6, 62, "Passos", pc(0x8DFF9E, 0xFFC27A, FX_ACC));
        }

        drawStars(dc, stress, clock.sec);
        drawCaption(dc, 245, 88, "Estresse", _scene >= 2 ? 0xE4E4EE : tc(0xE9DDF5, 0xFFC27A));

        if (leet) {
            dc.setColor(0x39FF88, Graphics.COLOR_TRANSPARENT);
            dc.drawText(195, 162, Graphics.FONT_NUMBER_HOT, "13:37", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            drawTime(dc, timeStr, 195, 162, _theme ? halDigits() : (_scene >= 2 ? fxDigits() : _time));
        }

        // Faixa de data
        var tape = DIAS[dDow - 1] + " " + dDay.toString() + " " + MESES[dMon - 1];
        var hr = Activity.getActivityInfo();
        var hrVal = hr != null && hr.currentHeartRate != null ? (hr.currentHeartRate as Number).toString() : "--";
        drawTape(dc, tape + "  ·  " + getTemp());

        if (!animated) {
            drawRadar(dc, 114, 314, 35, clock.sec);
        } else {
            drawSeconds(dc, 126, 314, clock.sec);
        }
        drawPanel(dc, 162, stress, hrVal, am, clock.sec);
        if (_scene >= 4 && animated) {
            drawAge(dc, clock.sec);
        }

    }

    // Ponteiro de segundos no minimapa + arco que enche na borda ao longo do minuto.
    private function drawSeconds(dc as Graphics.Dc, cx as Number, cy as Number, sec as Number) as Void {
        var col = pc(0x8DFF9E, 0xFF9A2E, FX_ACC);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        if (sec > 0) {
            var end = 90 - sec * 6;
            if (end < 0) { end += 360; }
            dc.setPenWidth(4);
            dc.drawArc(cx, cy, 26, Graphics.ARC_CLOCKWISE, 90, end);
            dc.setPenWidth(1);
        }
        dc.setColor(pc(0x0A1820, 0x0E0602, FX_MAP), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 13);
        var fl = _fLabel;
        if (fl != null) {
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy, fl, sec.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawSkull(dc as Graphics.Dc, cx as Number, cy as Number, lit as Boolean) as Void {
        dc.setColor(lit ? 0xF4E8D8 : 0x4A2E1E, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy - 2, 8);
        dc.fillRoundedRectangle(cx - 5, cy + 2, 10, 7, 2);
        dc.setColor(lit ? 0x1A0800 : 0x1A0A04, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx - 3, cy - 1, 2);
        dc.fillCircle(cx + 3, cy - 1, 2);
        dc.fillPolygon([[cx, cy + 2], [cx - 1, cy + 4], [cx + 1, cy + 4]]);
        dc.drawLine(cx - 2, cy + 6, cx - 2, cy + 9);
        dc.drawLine(cx + 1, cy + 6, cx + 1, cy + 9);
    }

    private function tc(normal as Number, hal as Number) as Number {
        return _theme ? hal : normal;
    }

    // Cor por cena: normal, terror ou a paleta da data especial.
    private function pc(normal as Number, hal as Number, fx as Array<Number>) as Number {
        if (_scene >= 2) {
            return fx[_scene - 2];
        }
        return _theme ? hal : normal;
    }

    private function fxSet(big as Boolean) as Array<WatchUi.BitmapResource> {
        var k = _scene - 2;
        var ids;
        if (big) {
            ids = [
                [Rez.Drawables.Xn0, Rez.Drawables.Xn1, Rez.Drawables.Xn2, Rez.Drawables.Xn3, Rez.Drawables.Xn4, Rez.Drawables.Xn5, Rez.Drawables.Xn6, Rez.Drawables.Xn7, Rez.Drawables.Xn8, Rez.Drawables.Xn9, Rez.Drawables.XnColon],
                [Rez.Drawables.Xr0, Rez.Drawables.Xr1, Rez.Drawables.Xr2, Rez.Drawables.Xr3, Rez.Drawables.Xr4, Rez.Drawables.Xr5, Rez.Drawables.Xr6, Rez.Drawables.Xr7, Rez.Drawables.Xr8, Rez.Drawables.Xr9, Rez.Drawables.XrColon],
                [Rez.Drawables.Xm0, Rez.Drawables.Xm1, Rez.Drawables.Xm2, Rez.Drawables.Xm3, Rez.Drawables.Xm4, Rez.Drawables.Xm5, Rez.Drawables.Xm6, Rez.Drawables.Xm7, Rez.Drawables.Xm8, Rez.Drawables.Xm9, Rez.Drawables.XmColon],
                [Rez.Drawables.Xf0, Rez.Drawables.Xf1, Rez.Drawables.Xf2, Rez.Drawables.Xf3, Rez.Drawables.Xf4, Rez.Drawables.Xf5, Rez.Drawables.Xf6, Rez.Drawables.Xf7, Rez.Drawables.Xf8, Rez.Drawables.Xf9, Rez.Drawables.XfColon]
            ][k];
        } else {
            ids = [
                [Rez.Drawables.Xnc0, Rez.Drawables.Xnc1, Rez.Drawables.Xnc2, Rez.Drawables.Xnc3, Rez.Drawables.Xnc4, Rez.Drawables.Xnc5, Rez.Drawables.Xnc6, Rez.Drawables.Xnc7, Rez.Drawables.Xnc8, Rez.Drawables.Xnc9, Rez.Drawables.XncDollar, Rez.Drawables.XncDot],
                [Rez.Drawables.Xrc0, Rez.Drawables.Xrc1, Rez.Drawables.Xrc2, Rez.Drawables.Xrc3, Rez.Drawables.Xrc4, Rez.Drawables.Xrc5, Rez.Drawables.Xrc6, Rez.Drawables.Xrc7, Rez.Drawables.Xrc8, Rez.Drawables.Xrc9, Rez.Drawables.XrcDollar, Rez.Drawables.XrcDot],
                [Rez.Drawables.Xmc0, Rez.Drawables.Xmc1, Rez.Drawables.Xmc2, Rez.Drawables.Xmc3, Rez.Drawables.Xmc4, Rez.Drawables.Xmc5, Rez.Drawables.Xmc6, Rez.Drawables.Xmc7, Rez.Drawables.Xmc8, Rez.Drawables.Xmc9, Rez.Drawables.XmcDollar, Rez.Drawables.XmcDot],
                [Rez.Drawables.Xfc0, Rez.Drawables.Xfc1, Rez.Drawables.Xfc2, Rez.Drawables.Xfc3, Rez.Drawables.Xfc4, Rez.Drawables.Xfc5, Rez.Drawables.Xfc6, Rez.Drawables.Xfc7, Rez.Drawables.Xfc8, Rez.Drawables.Xfc9, Rez.Drawables.XfcDollar, Rez.Drawables.XfcDot]
            ][k];
        }
        var out = [] as Array<WatchUi.BitmapResource>;
        for (var i = 0; i < ids.size(); i++) {
            out.add(WatchUi.loadResource(ids[i]) as WatchUi.BitmapResource);
        }
        return out;
    }

    private function fxDigits() as Array<WatchUi.BitmapResource> {
        if (_fxd.size() == 0) {
            _fxd = fxSet(true);
        }
        return _fxd;
    }

    private function fxCash() as Array<WatchUi.BitmapResource> {
        if (_fxc.size() == 0) {
            _fxc = fxSet(false);
        }
        return _fxc;
    }

    // Icone de estresse da data: bola de Natal, brilho dourado ou estrela de confete.
    private function drawFxIcon(dc as Graphics.Dc, x as Number, y as Number, on as Boolean) as Void {
        var off = 0x34344C;
        if (_scene == 2) {
            dc.setColor(on ? 0xFF3B3B : 0x3A2A2A, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + 1, 7);
            dc.setColor(on ? 0xFFD23F : 0x4A4030, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 2, y - 8, 5, 3);
            if (on) {
                dc.setColor(0xFFB0B0, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x - 2, y - 1, 2);
            }
            return;
        }
        var pts = [] as Array<[Numeric, Numeric]>;
        var n = _scene == 3 ? 8 : 8;
        for (var i = 0; i < n; i++) {
            var a = i * Math.PI / 4;
            var r = i % 2 == 1 ? (_scene == 3 ? 2.5 : 2.2) : 8;
            pts.add([x + r * Math.cos(a), y + r * Math.sin(a)]);
        }
        dc.setColor(on ? 0xFFD23F : off, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
        if (on && _scene >= 4) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, 1);
        }
    }

    // Icone antes dos passos nas datas: botas na neve, pegadas na areia ou estourador de confete.
    private function drawFxSteps(dc as Graphics.Dc, x as Number, y as Number) as Void {
        if (_scene >= 4) {
            var cx = x + 9;
            var cy = y + 2;
            var acc = FX_ACC[_scene - 2];
            dc.setColor(0xFFD23F, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[cx - 9, cy + 3], [cx + 2, cy - 7], [cx + 5, cy + 7]]);
            dc.setColor(0xFF5FA8, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[cx - 5, cy + 1], [cx + 1, cy - 4], [cx + 3, cy - 1], [cx - 3, cy + 4]]);
            dc.setColor(acc, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx + 6, cy - 10, 3, 3);
            dc.setColor(0xFF5FA8, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx + 11, cy - 4, 3, 3);
            dc.setColor(0x5BE38A, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx + 4, cy - 14, 3, 3);
            dc.setColor(0xFFD23F, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx + 13, cy - 11, 2, 2);
            return;
        }
        if (_scene == 2) {
            // botas na neve
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(x + 4, y + 1, 4, 6);
            dc.fillRectangle(x + 1, y + 8, 7, 5);
            dc.fillEllipse(x + 15, y - 5, 4, 6);
            dc.fillRectangle(x + 12, y + 2, 7, 5);
            dc.setColor(0x9AC8FF, Graphics.COLOR_TRANSPARENT);
            for (var k = 0; k < 3; k++) {
                dc.fillRectangle(x + 1, y - 2 + k * 3, 6, 1);
                dc.fillRectangle(x + 12, y - 8 + k * 3, 6, 1);
            }
            return;
        }
        // taca de champanhe com bolhas
        var cx = x + 10;
        dc.setColor(0xFFE9A8, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx - 6, y - 11], [cx + 6, y - 11], [cx + 4, y + 1], [cx - 4, y + 1]]);
        dc.setColor(0xFFC23A, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx - 5, y - 6], [cx + 5, y - 6], [cx + 4, y + 1], [cx - 4, y + 1]]);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx - 1, y + 1, 2, 8);
        dc.fillRoundedRectangle(cx - 5, y + 9, 10, 2, 1);
        dc.fillCircle(cx - 2, y - 3, 1);
        dc.fillCircle(cx + 1, y - 8, 1);
        dc.setColor(0xFFD23F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx + 7, y - 15, 1);
        dc.fillCircle(cx + 3, y - 17, 1);
        dc.fillCircle(cx + 9, y - 10, 1);
    }

    // Baloes metalizados dourados em forma de numero com a idade (ano de nascimento do perfil).
    private function drawAge(dc as Graphics.Dc, sec as Number) as Void {
        var a = age();
        if (a <= 0) {
            return;
        }
        var ids = [Rez.Drawables.Age0, Rez.Drawables.Age1, Rez.Drawables.Age2, Rez.Drawables.Age3, Rez.Drawables.Age4,
                   Rez.Drawables.Age5, Rez.Drawables.Age6, Rez.Drawables.Age7, Rez.Drawables.Age8, Rez.Drawables.Age9];
        var s = a.toString();
        var pos = [[318, 262], [348, 254]];
        var bob = sec % 2 == 0 ? 0 : 2;
        for (var i = 0; i < s.length() && i < 2; i++) {
            var x = pos[i][0];
            var y = pos[i][1] + (i == 0 ? bob : 2 - bob);
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x, y + 24, x - 4, y + 36);
            dc.drawLine(x - 4, y + 36, x + 1, y + 46);
            var bmp = WatchUi.loadResource(ids[s.toCharArray()[i].toNumber() - 48]) as WatchUi.BitmapResource;
            dc.drawBitmap(x - 25, y - 31, bmp);
        }
    }

    private function halCash() as Array<WatchUi.BitmapResource> {
        if (_halc.size() == 0) {
            var h = [Rez.Drawables.Halc0, Rez.Drawables.Halc1, Rez.Drawables.Halc2, Rez.Drawables.Halc3, Rez.Drawables.Halc4,
                     Rez.Drawables.Halc5, Rez.Drawables.Halc6, Rez.Drawables.Halc7, Rez.Drawables.Halc8, Rez.Drawables.Halc9,
                     Rez.Drawables.HalcDollar, Rez.Drawables.HalcDot];
            for (var i = 0; i < h.size(); i++) {
                _halc.add(WatchUi.loadResource(h[i]) as WatchUi.BitmapResource);
            }
        }
        return _halc;
    }

    private function halDigits() as Array<WatchUi.BitmapResource> {
        if (_hal.size() == 0) {
            var h = [Rez.Drawables.Hal0, Rez.Drawables.Hal1, Rez.Drawables.Hal2, Rez.Drawables.Hal3, Rez.Drawables.Hal4,
                     Rez.Drawables.Hal5, Rez.Drawables.Hal6, Rez.Drawables.Hal7, Rez.Drawables.Hal8, Rez.Drawables.Hal9,
                     Rez.Drawables.HalColon];
            for (var i = 0; i < h.size(); i++) {
                _hal.add(WatchUi.loadResource(h[i]) as WatchUi.BitmapResource);
            }
        }
        return _hal;
    }

    // ---------- Partes ----------

    // Faixa rosa levemente torta (-3,4 graus), como no conceito.
    private function drawTape(dc as Graphics.Dc, text as String) as Void {
        var bmp = _tapeBmp;
        var ft = _fTape;
        if (ft == null) {
            return;
        }
        if (bmp == null || !(Graphics has :AffineTransform)) {
            dc.setColor(pc(PINK, 0x1E0C02, FX_TAPE), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(103, 220, 184, 30);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(195, 235, ft, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        var tb = bmp as Graphics.BufferedBitmap;
        var bd = tb.getDc();
        bd.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        bd.clear();
        // sombra
        bd.setColor(tc(INK, 0x000000), Graphics.COLOR_TRANSPARENT);
        bd.fillRectangle(8, 8, 184, 32);
        // borda escura + faixa rosa + filete branco interno
        bd.fillRectangle(4, 3, 186, 33);
        bd.setColor(pc(PINK, 0x1E0C02, FX_TAPE), Graphics.COLOR_TRANSPARENT);
        bd.fillRectangle(7, 6, 180, 27);
        bd.setColor(pc(0xFFD6EA, 0xFF7A10, FX_LINE), Graphics.COLOR_TRANSPARENT);
        bd.setPenWidth(1);
        bd.drawRectangle(9, 8, 176, 23);
        bd.setColor(pc(Graphics.COLOR_WHITE, 0xFFB347, FX_TXT), Graphics.COLOR_TRANSPARENT);
        bd.drawText(97, 19, ft, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var xf = new Graphics.AffineTransform();
        xf.rotate(-0.06);
        xf.translate(-98.0, -21.0);
        dc.drawBitmap2(195, 234, tb, {:transform => xf, :filterMode => Graphics.FILTER_MODE_BILINEAR});
    }

    private function drawTime(dc as Graphics.Dc, s as String, cx as Number, cy as Number,
                              digits as Array<WatchUi.BitmapResource>) as Void {
        var chars = s.toCharArray();
        var w = 0;
        var bmps = [] as Array<WatchUi.BitmapResource>;
        for (var i = 0; i < chars.size(); i++) {
            var ch = chars[i];
            var idx = ch == ':' ? 10 : ch.toNumber() - 48;
            var bmp = digits[idx];
            bmps.add(bmp);
            w += bmp.getWidth() - 8;
        }
        var x = cx - w / 2;
        for (var i = 0; i < bmps.size(); i++) {
            dc.drawBitmap(x, cy - bmps[i].getHeight() / 2, bmps[i]);
            x += bmps[i].getWidth() - 8;
        }
    }

    // Pegadas de sangue no lugar do "$" (tema de terror): o numero e de passos.
    // Pegadas de sangue (pes descalcos) no lugar do "$" no tema de terror: o numero e de passos.
    private function drawFoot(dc as Graphics.Dc, x as Number, y as Number, left as Boolean) as Void {
        var d = left ? -1 : 1;
        dc.fillEllipse(x, y, 4, 6);
        dc.fillEllipse(x - d, y + 8, 3, 3);
        dc.fillCircle(x + 3 * d, y - 8, 2);
        dc.fillCircle(x + d, y - 9, 1);
        dc.fillCircle(x - d, y - 9, 1);
        dc.fillCircle(x - 3 * d, y - 8, 1);
    }

    private function drawFootprints(dc as Graphics.Dc, x as Number, y as Number) as Void {
        dc.setColor(0xC8141E, Graphics.COLOR_TRANSPARENT);
        drawFoot(dc, x + 4, y + 3, true);
        drawFoot(dc, x + 15, y - 3, false);
    }

    private function drawCash(dc as Graphics.Dc, value as Number, cx as Number, cy as Number) as Number {
        var bare = _scene != 0;
        var s = (bare ? "" : "$") + formatThousands(value);
        if (_scene == 1) {
            drawFootprints(dc, cx - formatThousands(value).length() * 9 - 26, cy);
        } else if (bare) {
            drawFxSteps(dc, cx - formatThousands(value).length() * 9 - 26, cy);
        }
        var chars = s.toCharArray();
        var bmps = [] as Array<WatchUi.BitmapResource>;
        var w = 0;
        var set = _theme ? halCash() : (_scene >= 2 ? fxCash() : _cash);
        for (var i = 0; i < chars.size(); i++) {
            var ch = chars[i];
            var idx = ch == '$' ? 10 : (ch == '.' ? 11 : ch.toNumber() - 48);
            bmps.add(set[idx]);
            w += set[idx].getWidth() - 3;
        }
        var x = cx - w / 2;
        for (var i = 0; i < bmps.size(); i++) {
            dc.drawBitmap(x, cy - bmps[i].getHeight() / 2, bmps[i]);
            x += bmps[i].getWidth() - 3;
        }
        return x;
    }

    private function drawCaption(dc as Graphics.Dc, x as Number, y as Number, text as String, color as Number) as Void {
        var fl = _fLabel;
        if (fl != null) {
            dc.setColor(INK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + 1, y + 1, fl, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, fl, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawStars(dc as Graphics.Dc, stress as Number, sec as Number) as Void {
        var lit = 1 + stress / 25;
        if (lit > 5) { lit = 5; }
        var blink = stress >= 75 && sec % 2 == 0;
        for (var i = 0; i < 5; i++) {
            var on = i < lit && !blink;
            if (_theme) {
                drawSkull(dc, 128 + i * 24, 87, on);
            } else if (_scene >= 2) {
                drawFxIcon(dc, 128 + i * 24, 87, on);
            } else {
                drawStar(dc, 128 + i * 24, 87, 9, on);
            }
        }
    }

    private function drawStar(dc as Graphics.Dc, cx as Number, cy as Number, r as Number, filled as Boolean) as Void {
        var pts = [] as Array<[Numeric, Numeric]>;
        for (var i = 0; i < 10; i++) {
            var a = -Math.PI / 2 + i * Math.PI / 5;
            var rr = i % 2 == 1 ? r * 0.45 : r;
            pts.add([cx + rr * Math.cos(a), cy + rr * Math.sin(a)]);
        }
        if (filled) {
            dc.setColor(tc(Graphics.COLOR_WHITE, 0xFF9A2E), Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(pts);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        } else {
            dc.setColor(tc(0x9A88AA, 0x6A4A30), Graphics.COLOR_TRANSPARENT);
        }
        dc.setPenWidth(2);
        for (var i = 0; i < 10; i++) {
            var p = pts[i];
            var q = pts[(i + 1) % 10];
            dc.drawLine(p[0], p[1], q[0], q[1]);
        }
        dc.setPenWidth(1);
    }

    // Movimento a cada segundo: antena piscando e letreiro falhando de vez em quando.
    private function drawAmbient(dc as Graphics.Dc, sec as Number) as Void {
        if (sec % 3 == 0) {
            dc.setColor(0xFF3B3B, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(79, 110, 4, 4);
        }
    }

    private function drawRadar(dc as Graphics.Dc, cx as Number, cy as Number, r as Number, sec as Number) as Void {
        dc.setColor(0x0A1820, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r);
        // agua
        dc.setColor(0x1D5F86, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx - 40, cy + 12], [cx - 12, cy + 20], [cx - 2, cy + 40], [cx - 30, cy + 30]]);
        // ruas
        dc.setColor(0x3A4A55, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawLine(cx - r + 4, cy - 12, cx + r - 4, cy - 20);
        dc.drawLine(cx + 8, cy - r + 4, cx - 4, cy + r - 4);
        dc.drawLine(cx - r + 6, cy + 26, cx + r - 6, cy + 6);
        // varredura (gira 6 graus por segundo)
        var a = Math.toRadians(sec * 6 - 90);
        dc.setColor(0x8DFF9E, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(cx, cy, cx + (r - 3) * Math.cos(a), cy + (r - 3) * Math.sin(a));
        // rota
        dc.setColor(PINK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawLine(cx, cy, cx + 5, cy - 17);
        dc.drawLine(cx + 5, cy - 17, cx + 26, cy - 19);
        // destino pulsando
        dc.setColor(0xFFCF3F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx + 26, cy - 19, sec % 2 == 0 ? 5 : 4);
        if (sec % 2 == 0) {
            dc.setPenWidth(1);
            dc.drawCircle(cx + 26, cy - 19, 9);
        }
        // jogador
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx, cy - 8], [cx + 6, cy + 6], [cx, cy + 3], [cx - 6, cy + 6]]);
        // borda
        dc.setPenWidth(3);
        dc.drawCircle(cx, cy, r);
        dc.setPenWidth(1);
    }

    // Painel da direita: icones + barras + valores, alinhado ao centro do radar (y 314).
    private function drawPanel(dc as Graphics.Dc, x as Number, stress as Number, hrVal as String,
                               am as ActivityMonitor.Info, sec as Number) as Void {
        var bb = getBodyBattery();
        var bat = System.getSystemStats().battery.toNumber();
        // Body Battery: raio
        if (_theme) {
            dc.setColor(0xFF9A2E, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x, 296], [x + 3, 298], [x + 4, 295], [x + 6, 297], [x + 8, 295], [x + 9, 298],
                            [x + 12, 296], [x + 11, 301], [x + 9, 300], [x + 6, 304], [x + 3, 300], [x + 1, 301]]);
        } else {
            dc.setColor(0x55E06E, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x + 7, 291], [x + 2, 299], [x + 6, 299], [x + 4, 305], [x + 10, 296], [x + 6, 296], [x + 8, 291]]);
        }
        drawBar(dc, x + 18, 293, bb, stress >= 75 ? 0xFF3B30 : pc(0x55E06E, 0xFF9A2E, FX_BB), bb.toString());
        // Bateria do relogio
        if (_theme) {
            dc.setColor(0x6A3A18, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x + 4, 307], [x + 8, 307], [x + 10, 310], [x + 8, 319], [x + 4, 319], [x + 2, 310]]);
            dc.setColor(0xFFD27A, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x + 5, 309, 2, 7);
            dc.fillRectangle(x + 4, 311, 4, 1);
        } else {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            dc.drawRectangle(x, 309, 11, 7);
            dc.fillRectangle(x + 11, 311, 2, 3);
            dc.setColor(0x4CC3FF, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x + 2, 311, 7 * bat / 100 + 1, 3);
        }
        drawBar(dc, x + 18, 307, bat, pc(0x4CC3FF, 0xFFD27A, FX_BAT), bat.toString() + "%");
        // Linha de baixo: BPM, calorias, notificacoes
        var y = 327;
        var fl = _fLabel;
        if (fl == null) {
            return;
        }
        var r = (sec % 2 == 0) ? 3 : 2;
        var hx = x + 6;
        dc.setColor(pc(PINK, 0xFF4A1A, FX_HEART), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(hx - r + 1, y - 2, r);
        dc.fillCircle(hx + r - 1, y - 2, r);
        dc.fillPolygon([[hx - 2 * r + 1, y], [hx + 2 * r - 1, y], [hx, y + 2 * r + 1]]);
        if (_theme) {
            var drip = sec % 3;
            dc.fillRectangle(hx, y + 2 * r, 1, 1 + drip * 2);
            dc.fillCircle(hx, y + 2 * r + 2 + drip * 2, 1);
        }
        drawValue(dc, x + 16, y, hrVal);

        var kcal = am.calories != null ? am.calories as Number : 0;
        var fx = x + 36;
        dc.setColor(0xFF9A3C, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[fx, y - 6], [fx + 4, y - 1], [fx + 4, y - 4], [fx + 6, y + 1], [fx + 6, y + 4], [fx, y + 6], [fx - 5, y + 4], [fx - 5, y - 1], [fx - 3, y + 1]]);
        dc.setColor(0xFFE07A, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(fx + 1, y + 3, 2);
        drawValue(dc, fx + 11, y, formatThousands(kcal));

        var notes = System.getDeviceSettings().notificationCount;
        var nx = x + 70;
        if (_theme) {
            dc.setColor(notes > 0 ? 0xF4E8D8 : 0x6A4A30, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(nx, y - 2, 4);
            dc.fillPolygon([[nx - 4, y - 2], [nx + 4, y - 2], [nx + 4, y + 5], [nx + 2, y + 3], [nx, y + 5], [nx - 2, y + 3], [nx - 4, y + 5]]);
            dc.setColor(0x1A0800, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(nx - 2, y - 3, 1, 2);
            dc.fillRectangle(nx + 1, y - 3, 1, 2);
        } else {
            dc.setColor(notes > 0 ? 0xFFCF3F : 0x9A88AA, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(nx - 4, y - 6, 8, 13, 2);
            dc.setColor(INK, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(nx - 2, y - 4, 4, 7);
        }
        drawValue(dc, nx + 9, y, notes.toString());
    }

    private function drawValue(dc as Graphics.Dc, x as Number, y as Number, text as String) as Void {
        var fh = _fSmall;
        if (fh != null) {
            dc.setColor(INK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + 1, y + 1, fh, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, fh, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawBar(dc as Graphics.Dc, x as Number, y as Number, pct as Number, color as Number, label as String) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y + 2, 58, 6);
        var w = 54 * (pct < 0 ? 0 : (pct > 100 ? 100 : pct)) / 100;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + 2, y + 4, w, 3);
        drawValue(dc, x + 62, y + 5, label);
    }

    private function drawFriday13(dc as Graphics.Dc) as Void {
        dc.setColor(0xFF2A2A, Graphics.COLOR_TRANSPARENT);
        var fl = _fTape;
        if (fl != null) {
            dc.drawText(195, 362, fl, "SEXTA-FEIRA 13", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Always-on: so contorno discreto da hora, deslocado contra burn-in.
    private function drawAod(dc as Graphics.Dc, clock as System.ClockTime, timeStr as String) as Void {
        var shift = (clock.min % 5) * 2 - 4;
        dc.setColor(0x7A2A5C, Graphics.COLOR_TRANSPARENT);
        dc.drawText(195 + shift, 180 + shift, Graphics.FONT_NUMBER_MEDIUM, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(0x3A1A30, Graphics.COLOR_TRANSPARENT);
        drawStar(dc, 183 + shift, 104, 8, false);
        drawStar(dc, 207 + shift, 104, 8, false);
    }

    // ---------- Dados ----------

    private function getBodyBattery() as Number {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            var it = SensorHistory.getBodyBatteryHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST});
            var s = it.next();
            if (s != null) {
                var v = s.data;
                if (v != null) {
                    return v.toNumber();
                }
            }
        }
        return 0;
    }

    private function getTemp() as String {
        if (Toybox has :Weather) {
            var cond = Toybox.Weather.getCurrentConditions();
            if (cond != null) {
                var t = cond.temperature;
                if (t != null) {
                    return t.toNumber().toString() + "°";
                }
            }
        }
        return "--°";
    }

    private function formatThousands(n as Number) as String {
        var s = n.toString();
        var out = "";
        var len = s.length();
        for (var i = 0; i < len; i++) {
            if (i > 0 && (len - i) % 3 == 0) {
                out += ".";
            }
            out += s.substring(i, i + 1);
        }
        return out;
    }
}

class CostaAnimDelegate extends WatchUi.AnimationDelegate {
    private var _view as WeakReference;

    function initialize(view as CostaView) {
        WatchUi.AnimationDelegate.initialize();
        _view = view.weak();
    }

    function onAnimationEvent(event as WatchUi.AnimationEvent, options as Dictionary) as Void {
        if (event == WatchUi.ANIMATION_EVENT_COMPLETE) {
            var v = _view.get();
            if (v != null) {
                (v as CostaView).playLoop();
            }
        }
    }
}
