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
    private const DEBUG_KEY = false; // so para previas: HUD sobre fundo magenta
    // DEBUG_EVENT: 0 normal, 1 forca Varredura Vice (horas iguais), 2 forca Deslize+Sonar (troca de hora).
    private const DEBUG_EVENT = 0;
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
    private var _sec as WatchUi.Layer?;
    private var _hudKey as String = "";
    private var _hrL as WatchUi.Layer?;
    private var _fxL as WatchUi.Layer?;
    private var _fxKey as String = "";
    private var _blood as WatchUi.BitmapResource?;
    private var _bloodSt as Number = -1;
    private var _hot as Boolean = false;
    private var _sirR as WatchUi.BitmapResource?;
    private var _sirB as WatchUi.BitmapResource?;
    private var _starL as WatchUi.Layer?;
    private var _ageL as WatchUi.Layer?;
    private var _evtDrw as WatchUi.Drawable?;
    private var _evtMode as Number = 0; // 0 inativo, 1 Combo Horas Iguais, 2 Deslize+Sonar (troca de hora)
    private var _evtMark as String = "";
    private var _evtLastT as Number = -1;
    private var _evtStartMs as Number = 0;
    private var _evtSlideDone as Boolean = false;
    private var _evtWish as Boolean = false;
    private var _evtStarMask as Number = 0;
    private var _evtGold as Array<WatchUi.BitmapResource> = [];
    private var _evtNewTime as String = "";
    private var _evtOldTime as String = "";
    private var _prevHour as Number = -1;
    private var _prevTimeStr as String = "";
    private var _lastSec as Number = -1;
    private var _hrKey as String = "";
    private var _starKey as String = "";
    private var _ageKey as String = "";
    private var _dataKey as String = "";
    private var _ageBmp as Array<WatchUi.BitmapResource> = [];
    private var _tapeBmp as Graphics.BufferedBitmap?;
    private var _tapeRot as Graphics.BufferedBitmap?;
    private var _map as WatchUi.BitmapResource?;
    private var _mapScene as Number = -1;
    private var _fHr as WatchUi.FontResource?;
    private var _fAod as WatchUi.FontResource?;
    private var _tapeKey as String = "";
    private var _cMin as Number = -1;
    private var _cTemp as String = "--\u00b0";
    private var _cBB as Number = 0;
    private var _sleeping as Boolean = false;
    // Telas maiores (Fenix 8: 416/454): a HUD de 390 fica centrada; a cena ocupa a tela toda.
    private var _ox as Number = 0;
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
        _ox = (System.getDeviceSettings().screenWidth - 390) / 2;
        if (_ox < 0) { _ox = 0; }
        var o = _ox;
        if (WatchUi has :AnimationLayer) {
            _scene = pickScene();
            _f13 = _scene == 1;
            _anim = newScene();
            _hud = new WatchUi.Layer({:locX => o, :locY => o, :width => 390, :height => 390});
            // Segundos numa camada pequena: so ela e redesenhada a cada segundo.
            _sec = new WatchUi.Layer({:locX => 150 + o, :locY => 278 + o, :width => 90, :height => 90});
            // Outras partes que mudam toda hora tambem ganham camadas pequenas.
            // Easter egg do estresse alto: detalhe discreto do tema, atras da HUD.
            _fxL = new WatchUi.Layer({:locX => 35 + o, :locY => o, :width => 320, :height => 150});
            _hrL = new WatchUi.Layer({:locX => 74 + o, :locY => 276 + o, :width => 90, :height => 34});
            _starL = new WatchUi.Layer({:locX => 110 + o, :locY => 69 + o, :width => 134, :height => 36});
            _ageL = new WatchUi.Layer({:locX => 288 + o, :locY => 218 + o, :width => 92, :height => 96});
            // Reutilizamos _fxL (320x150), _starL e _sec nos ~2 s de evento de hora (0 kB extras no pool grafico).
            _evtDrw = new WatchUi.Drawable({:locX => 0, :locY => 0});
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
        var pv = prop("PreviewScene", -1);
        if (pv >= 0 && pv <= 5) {
            return pv;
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
        stopEventAnim();
        resetKeys();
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
        stopEventAnim();
        _scene = sc;
        _f13 = sc == 1;
        _tapeKey = "";
        _hal = [];
        _halc = [];
        _fxd = [];
        _fxc = [];
        _ageBmp = [];
        resetKeys();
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
        _sleeping = false;
        _awakeTicks = 0;
        _lastSec = -1;
        stopEventAnim();
        resetKeys();
        showSmall(true);
        syncScene();
        playLoop();
        WatchUi.requestUpdate();
    }

    function onHide() as Void {
        stopEventAnim();
        var a = _anim;
        if (a != null) {
            a.stop();
        }
        resetKeys();
        _lastSec = -1;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        if (_time.size() > 0) {
            resetKeys();
            _lastSec = -1;
            return;
        }
        var a = _anim;
        var h = _hud;
        if (a != null && h != null) {
            if (!DEBUG_KEY) {
                addLayer(a);
            }
            var fl = _fxL;
            if (fl != null) {
                addLayer(fl);
            }
            addLayer(h);
            var ls = smallLayers();
            for (var i = 0; i < ls.size(); i++) {
                addLayer(ls[i]);
            }
        } else {
            _bg = WatchUi.loadResource(Rez.Drawables.CostaBg) as WatchUi.BitmapResource;
        }
        if (Graphics has :createBufferedBitmap) {
            _tapeBmp = Graphics.createBufferedBitmap({:width => 196, :height => 42}).get() as Graphics.BufferedBitmap;
            _tapeRot = Graphics.createBufferedBitmap({:width => 220, :height => 60}).get() as Graphics.BufferedBitmap;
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
        _fHr = WatchUi.loadResource(Rez.Fonts.Hr) as WatchUi.FontResource;
        _fAod = WatchUi.loadResource(Rez.Fonts.AodTime) as WatchUi.FontResource;
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        stopEventAnim();
        var a = _anim;
        if (a != null) {
            a.setVisible(false);
        }
        showSmall(false);
        resetKeys();
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        _awakeTicks = 0;
        _lastSec = -1;
        resetKeys();
        showSmall(true);
        syncScene();
        playLoop();
        WatchUi.requestUpdate();
    }

    function onUpdate(viewDc as Graphics.Dc) as Void {
        if (DEBUG_KEY) {
            viewDc.setColor(0xFF00FF, 0xFF00FF);
            viewDc.clear();
        }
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
        var dDay = info.day as Number;
        var dDow = info.day_of_week as Number;
        var dMon = info.month as Number;
        var friday13 = animated ? _f13 : (dDay == 13 && dDow == 6) || (dDay == 31 && dMon == 10) || DEBUG_SCENE == 1;

        // Com animacao: a camada grande so e redesenhada quando algum dado muda,
        // para nao roubar tempo dos quadros da animacao a cada segundo.
        if (animated && !_sleeping) {
            _theme = friday13;
            _hot = stressNow(ActivityMonitor.getInfo()) >= 75;
            maybeStartTimeEvent(clock, hh, timeStr);
            if (clock.sec != _lastSec) {
                _lastSec = clock.sec;
                drawSecLayer(clock.sec);
                drawSmallLayers(clock.sec);
                drawFxLayer(clock.sec);
                _awakeTicks++;
            }
            if (_evtMode != 0) {
                if (System.getTimer() - _evtStartMs > 4500) {
                    onEvtDone();
                } else {
                    drawEventFrame(clock.sec);
                }
            }
            _prevHour = clock.hour;
            _prevTimeStr = timeStr;
            var k = hudKey(timeStr);
            if (k.equals(_hudKey)) {
                return;
            }
            _hudKey = k;
        }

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
        var stress = stressNow(am);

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

        if (!animated) {
            drawStars(dc, stress, clock.sec);
        }
        drawCaption(dc, 245, 88, "Estresse", _scene >= 2 ? 0xE4E4EE : tc(0xE9DDF5, 0xFFC27A));

        if (!(_evtMode != 0 && animated)) {
            drawTime(dc, timeStr, 195, 162, _theme ? halDigits() : (_scene >= 2 ? fxDigits() : _time));
        }

        // Faixa de data
        var tape = DIAS[dDow - 1] + " " + dDay.toString() + " " + MESES[dMon - 1];
        var hr = Activity.getActivityInfo();
        var hrVal = hr != null && hr.currentHeartRate != null ? (hr.currentHeartRate as Number).toString() : "--";
        if (clock.min != _cMin) {
            _cMin = clock.min;
            _cTemp = getTemp();
            _cBB = getBodyBattery();
        }
        drawTape(dc, tape + "  ·  " + _cTemp);

        if (!animated) {
            drawRadar(dc, 114, 314, 35, clock.sec);
            drawPanel(dc, 162, stress, hrVal, am, clock.sec);
        } else {
            var kcal = am.calories != null ? am.calories as Number : 0;
            var bat = System.getSystemStats().battery.toNumber();
            if (prop("HudStyle", 0) == 1) {
                drawHudSpeedo(dc, clock.sec, stress, hrVal, kcal, bat);
            } else {
                drawHudBars(dc, clock.sec, stress, hrVal, kcal, bat);
            }
        }

    }

    // ---------- HUD novo: mapa central (H2 = barras curvas, F2 = velocimetro) ----------


    private function mapBmp() as WatchUi.BitmapResource? {
        var h = System.getClockTime().hour;
        var k = (_scene == 0 && (h < 6 || h >= 18)) ? 6 : _scene;
        if (_mapScene != k) {
            var ids = [Rez.Drawables.Map0, Rez.Drawables.Map1, Rez.Drawables.Map2, Rez.Drawables.Map3,
                       Rez.Drawables.Map4, Rez.Drawables.Map5, Rez.Drawables.Map6];
            _map = WatchUi.loadResource(ids[k]) as WatchUi.BitmapResource;
            _mapScene = k;
        }
        return _map;
    }

    // Texto com contorno escuro, como os numeros do jogo.
    private function outText(dc as Graphics.Dc, x as Number, y as Number, f as WatchUi.FontResource?,
                             text as String, color as Number, just as Number) as Void {
        if (f == null) {
            return;
        }
        var j = just | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x - 1, y, f, text, j);
        dc.drawText(x + 1, y, f, text, j);
        dc.drawText(x, y - 1, f, text, j);
        dc.drawText(x + 1, y + 2, f, text, j);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, text, j);
    }

    private function icoHeart(dc as Graphics.Dc, x as Number, y as Number, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 4, y - 2, 5);
        dc.fillCircle(x + 4, y - 2, 5);
        dc.fillPolygon([[x - 9, y], [x + 9, y], [x, y + 10]]);
    }

    private function icoBolt(dc as Graphics.Dc, x as Number, y as Number, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[x + 3, y - 10], [x - 5, y + 2], [x, y + 2], [x - 3, y + 10], [x + 6, y - 2], [x + 1, y - 2]]);
    }

    private function icoFlame(dc as Graphics.Dc, x as Number, y as Number) as Void {
        dc.setColor(0xFF8A1E, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[x, y - 10], [x + 6, y - 2], [x + 6, y + 5], [x + 3, y + 8], [x - 3, y + 8], [x - 6, y + 5], [x - 6, y - 2]]);
        dc.setColor(0xFFE07A, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y + 4, 3);
    }

    private function icoBat(dc as Graphics.Dc, x as Number, y as Number, col as Number) as Void {
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y - 4, 13, 8);
        dc.fillRectangle(x + 13, y - 2, 2, 4);
    }

    // Minimapa 3D redondo (dia/noite), seta do jogador e distancia do dia.
    private function drawMap(dc as Graphics.Dc, cx as Number, cy as Number, sec as Number, stress as Number) as Void {
        var r = 29;
        var m = mapBmp();
        if (m != null) {
            dc.drawBitmap(cx - r, cy - r, m);
        }
        var py = cy + 1;
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx, py - 9], [cx + 8, py + 7], [cx, py + 3], [cx - 8, py + 7]]);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx, py - 6], [cx + 5, py + 5], [cx, py + 2], [cx - 5, py + 5]]);
        dc.setPenWidth(4);
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r + 1);
        dc.setPenWidth(1);
        // distancia de hoje (km), medida pelo relogio
        var am = ActivityMonitor.getInfo();
        var cm = am.distance != null ? am.distance as Number : 0;
        var dm = cm / 10000;
        var km = (dm / 10).toString() + "," + (dm % 10).toString() + " km";
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - 19, cy - r + 5, 38, 14, 4);
        var fs = _fSmall;
        if (fs != null) {
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy - r + 12, fs, km, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Arco e pilula dos segundos, na camada pequena por cima do mapa.
    private function drawSecLayer(sec as Number) as Void {
        var l = _sec;
        if (l == null) {
            return;
        }
        var dc = l.getDc();
        if (dc == null) {
            return;
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.clear();
        var acc = pc(0x8DFF9E, 0xFF9A2E, FX_ACC);
        var cx = 45;
        var cy = 42;
        if (sec > 0) {
            dc.setColor(acc, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawArc(cx, cy, 35, Graphics.ARC_CLOCKWISE, 90, 90 - sec * 6);
            dc.setPenWidth(1);
        }
        secPill(dc, cx, cy + 35, sec, acc);
        if (_hot) {
            var a = Math.toRadians((sec % 8) * 45);
            mapItem(dc, cx + (15 * Math.cos(a)).toNumber(), cy + 6 + (8 * Math.sin(a)).toNumber(), sec);
        }
        if (_evtMode == 2) {
            var drw = _evtDrw;
            if (drw != null) {
                drawSonarRing(dc, cx, cy, drw.locX.toNumber());
            }
        }
    }

    // Estresse: Configuracao "Simular estresse alto" forca 90 para testar.
    private function stressNow(am as ActivityMonitor.Info) as Number {
        var f = Application.Properties.getValue("ForceStress");
        if (f instanceof Boolean && f) {
            return 90;
        }
        return am has :stressScore && am.stressScore != null ? am.stressScore as Number : 0;
    }

    // Item do tema rondando o jogador no minimapa (estresse alto).
    private function mapItem(dc as Graphics.Dc, x as Number, y as Number, sec as Number) as Void {
        var on = sec % 2 == 0;
        if (_scene == 0) {
            dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 7, y - 4, 15, 9);
            dc.setColor(0xF5F5FA, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 6, y - 3, 13, 7);
            dc.setColor(0x141828, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 2, y - 3, 5, 7);
            dc.setColor(on ? 0xFF2832 : 0x5A0A14, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 1, y - 3, 3, 3);
            dc.setColor(on ? 0x0A1E5A : 0x286EFF, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 1, y + 1, 3, 3);
        } else if (_scene == 1) {
            dc.setColor(0xF0F0EB, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y - 2, 5);
            dc.fillRectangle(x - 5, y - 2, 11, 7);
            dc.setColor(0x1E0000, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 3, y - 3, 2, 2);
            dc.fillRectangle(x + 1, y - 3, 2, 2);
        } else if (_scene == 2) {
            dc.setColor(0xD21923, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x - 8, y], [x + 2, y], [x + 4, y - 4], [x + 4, y + 2], [x - 7, y + 3]]);
            dc.setColor(0xF0C850, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x - 9, y + 5, x + 6, y + 5);
            dc.setColor(0x78461E, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + 9, y, 3);
            dc.setColor(0xFF3232, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + 12, y, 1);
        } else if (_scene == 3) {
            dc.setColor(0xFFD764, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x - 4, y - 6], [x + 4, y - 6], [x + 1, y], [x - 1, y]]);
            dc.setColor(0xF0F0F0, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x, y, x, y + 5);
            dc.drawLine(x - 3, y + 5, x + 4, y + 5);
        } else {
            dc.setColor(0xE63C96, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 5, y - 3, 11, 9);
            dc.setColor(0xFFD75A, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 1, y - 3, 3, 9);
            dc.fillRectangle(x - 5, y, 11, 2);
            dc.drawCircle(x - 2, y - 5, 2);
            dc.drawCircle(x + 2, y - 5, 2);
        }
    }

    private function rimY(x as Number) as Number {
        var d = x - 195;
        return 195 - Math.sqrt(195 * 195 - d * d).toNumber();
    }

    // Detalhe discreto do tema com estresse alto (camada atras da HUD).
    private function drawFxLayer(sec as Number) as Void {
        if (_evtMode != 0) {
            return; // _fxL esta emprestada pelos ~1,5 s do evento de hora
        }
        var l = _fxL;
        if (l == null) {
            return;
        }
        var phase = _scene == 1 ? (sec % 12) / 4 : (_scene == 0 ? (sec / 2) % 2 : sec);
        var k = _hot ? _scene.toString() + "|" + phase : "off";
        if (k.equals(_fxKey)) {
            return;
        }
        _fxKey = k;
        var dc = layerDc(l);
        if (dc == null || !_hot) {
            return;
        }
        if (_scene == 0) {
            // luzinha de sirene atras do predio, alternando suavemente a cada 2 s
            l.setLocation(20 + _ox, 225 + _ox);
            if (_sirR == null) {
                _sirR = WatchUi.loadResource(Rez.Drawables.SirenR) as WatchUi.BitmapResource;
                _sirB = WatchUi.loadResource(Rez.Drawables.SirenB) as WatchUi.BitmapResource;
            }
            var b = (sec / 2) % 2 == 0 ? _sirR : _sirB;
            if (b != null) {
                dc.drawBitmap(0, 0, b);
            }
        } else if (_scene == 3) {
            // bolhinhas de champanhe subindo
            l.setLocation(35 + _ox, 225 + _ox);
            dc.setColor(0xFFE28C, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            var bx = [120, 160, 205, 240, 270];
            var sp = [14, 10, 12, 9, 13];
            var br = [3, 2, 3, 2, 2];
            for (var i = 0; i < 5; i++) {
                var y = 145 - ((sec + i * 3) * sp[i]) % 150;
                dc.drawCircle(bx[i] - 35, y, br[i]);
            }
            dc.setPenWidth(1);
        } else if (_scene == 2) {
            // flocos de gelo se formando nos cantos de cima
            l.setLocation(35 + _ox, 0 + _ox);
            var px = [70, 320, 52, 338, 92, 298, 80, 310];
            var py = [58, 58, 80, 80, 44, 44, 74, 74];
            var pr = [7, 7, 5, 5, 5, 5, 4, 4];
            var n = sec % 14;
            if (n > 8) { n = 8; }
            dc.setColor(0xDCEEFF, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < n; i++) {
                for (var j = 0; j < 6; j++) {
                    var a = j * Math.PI / 3;
                    dc.drawLine(px[i] - 35, py[i], px[i] - 35 + (pr[i] * Math.cos(a)).toNumber(), py[i] + (pr[i] * Math.sin(a)).toNumber());
                }
            }
        } else if (_scene == 1) {
            // respingos de sangue no topo; troca de imagem a cada 4 s (escorrendo)
            l.setLocation(35 + _ox, 0 + _ox);
            var st = (sec % 12) / 4;
            // so uma imagem na memoria por vez
            if (_blood == null || _bloodSt != st) {
                _blood = null;
                _blood = WatchUi.loadResource(st == 0 ? Rez.Drawables.Blood0 : st == 1 ? Rez.Drawables.Blood1 : Rez.Drawables.Blood2) as WatchUi.BitmapResource;
                _bloodSt = st;
            }
            dc.drawBitmap(0, 0, _blood as WatchUi.BitmapResource);
        } else {
            // filetes escorrendo da borda de cima: cera de vela (aniversario)
            l.setLocation(35 + _ox, 0 + _ox);
            var dx = [132, 178, 226, 262];
            var dw = [5, 4, 5, 4];
            var dp = [0, 4, 2, 6];
            var wc = [0xFF96C8, 0xFFE178, 0x96D2FF, 0xFF96C8];
            for (var i = 0; i < 4; i++) {
                var x = dx[i] - 35;
                var y0 = rimY(dx[i]) - 2;
                var w = dw[i];
                var c = (sec + dp[i]) % 12;
                var len = (c > 8 ? 8 : c) * 4;
                dc.setColor(wc[i], Graphics.COLOR_TRANSPARENT);
                dc.fillEllipse(x, y0 + 1, w * 2, w + 1);
                if (len > 0) {
                    dc.fillPolygon([[x - w * 0.6, y0], [x + w * 0.6, y0], [x + w * 0.4, y0 + len], [x - w * 0.4, y0 + len]]);
                    dc.fillCircle(x, y0 + len, w * 0.8 + 1);
                }
            }
        }
    }

    // ---------- Eventos de hora: Varredura Vice (horas iguais) e Deslize+Sonar (troca de hora) ----------
    // Roda apenas em camadas pequenas via WatchUi.animate() em high-power (~0 KB extras, zero redraw da _hud).

    private function maybeStartTimeEvent(clock as System.ClockTime, hh as Number, timeStr as String) as Void {
        if (_evtMode != 0 || _sleeping) {
            return;
        }
        var drw = _evtDrw;
        if (drw == null) {
            return;
        }
        var mode = 0;
        var mark = timeStr;
        if (DEBUG_EVENT > 0 && !_evtMark.equals("dbg")) {
            mode = DEBUG_EVENT;
            mark = "dbg";
        } else if (!_evtMark.equals(mark)) {
            var rolledHour = (_prevHour >= 0 && clock.hour != _prevHour);
            var freshTopHour = (clock.min == 0 && clock.sec <= 15);
            if (rolledHour || freshTopHour) {
                mode = 2; // Troca de hora cheia: Deslize Mecanico + Sonar
            } else if ((hh == clock.min && clock.min > 0) || (clock.hour == 13 && clock.min == 37)) {
                mode = 1; // Horas iguais (01:01, 10:10, 11:11...) + 13:37: Varredura Vice
            }
        }
        if (mode == 0) {
            return;
        }
        _evtMode = mode;
        _evtMark = mark;
        _evtLastT = -1;
        _evtStartMs = System.getTimer();
        _evtSlideDone = false;
        _evtWish = false;
        _evtStarMask = 0;
        _evtGold = [];
        _evtNewTime = timeStr;
        if (mode == 2) {
            if (_prevTimeStr.length() == 5 && !_prevTimeStr.equals(timeStr)) {
                _evtOldTime = _prevTimeStr;
            } else {
                var ph = hh - 1;
                if (!System.getDeviceSettings().is24Hour) {
                    if (ph <= 0) { ph = 12; }
                } else if (ph < 0) {
                    ph = 23;
                }
                _evtOldTime = ph.format("%02d") + ":59";
            }
        } else {
            _evtOldTime = "";
            loadEvtGold(timeStr);
        }
        var fl = _fxL;
        if (fl != null) {
            fl.setLocation(35 + _ox, 92 + _ox);
            fl.setVisible(true);
            layerDc(fl);
        }
        drw.locX = 0;
        var animType = mode == 1 ? WatchUi.ANIM_TYPE_LINEAR : WatchUi.ANIM_TYPE_EASE_OUT;
        WatchUi.animate(drw, :locX, animType, 0, 100, mode == 1 ? 2.8 : 1.5, method(:onEvtDone));
    }

    // Carrega so os 2-3 bitmaps distintos necessarios para a varredura dourada (0 KB extras no .iq).
    private function loadEvtGold(timeStr as String) as Void {
        var chars = timeStr.toCharArray();
        var ids = [Rez.Drawables.Xr0, Rez.Drawables.Xr1, Rez.Drawables.Xr2, Rez.Drawables.Xr3, Rez.Drawables.Xr4,
                   Rez.Drawables.Xr5, Rez.Drawables.Xr6, Rez.Drawables.Xr7, Rez.Drawables.Xr8, Rez.Drawables.Xr9,
                   Rez.Drawables.XrColon];
        var cache = {} as Dictionary<Number, WatchUi.BitmapResource>;
        for (var i = 0; i < chars.size(); i++) {
            var ch = chars[i];
            var idx = ch == ':' ? 10 : ch.toNumber() - 48;
            if (_scene == 3) {
                // Reveillon ja tem digitos dourados: usa os digitos rosa/branco da Costa para contraste!
                _evtGold.add(_time[idx]);
            } else {
                var cached = cache.get(idx);
                if (cached == null) {
                    cached = WatchUi.loadResource(ids[idx]) as WatchUi.BitmapResource;
                    cache.put(idx, cached);
                }
                _evtGold.add(cached);
            }
        }
    }

    function onEvtDone() as Void {
        var wasEvt = (_evtMode != 0);
        _evtMode = 0;
        _evtLastT = -1;
        _evtWish = false;
        _evtStarMask = 0;
        _evtGold = [];
        var fl = _fxL;
        if (fl != null) {
            layerDc(fl);
        }
        if (wasEvt) {
            // Devolve _fxL, _starL e _sec para o estado normal e redesenha _hud 1 unica vez.
            _fxKey = "";
            _starKey = "";
            _lastSec = -1;
            _hudKey = "";
        }
        WatchUi.requestUpdate();
    }

    private function stopEventAnim() as Void {
        if (_evtMode != 0) {
            if (WatchUi has :cancelAllAnimations) {
                WatchUi.cancelAllAnimations();
            }
            _evtMode = 0;
            _evtLastT = -1;
            _evtWish = false;
            _evtStarMask = 0;
            _evtGold = [];
            _fxKey = "";
            _starKey = "";
            var fl = _fxL;
            if (fl != null) {
                layerDc(fl);
            }
        }
    }

    private function drawEventFrame(sec as Number) as Void {
        var drw = _evtDrw;
        if (drw == null) {
            return;
        }
        var t = drw.locX.toNumber();
        if (t == _evtLastT) {
            return;
        }
        _evtLastT = t;
        if (_evtMode == 1) {
            // Modo Ouro Vice (Exemplo 3):
            // 0..27: pinta digitos em ouro + acende cada estrela no mesmo X
            // 28..67: climax dourado unificado (desenha 1x e segura sem repintar!)
            // 68..96: cortina diagonal devolve digitos, placa e estrelas juntos ao normal
            if (t <= 27) {
                var u = (t * 100) / 27;
                var e = (3 * u * u * 100 - 2 * u * u * u) / 10000;
                var wx = 5 + (320 * e) / 100;
                drawGoldPaint(wx, true);
                drawStarFront(wx, true);
            } else if (t < 68) {
                if (!_evtSlideDone) {
                    drawGoldPaint(360, true);
                    drawStarFront(360, true);
                    _evtSlideDone = true;
                }
            } else {
                _evtSlideDone = false;
                var u2 = ((t - 68) * 100) / 28;
                if (u2 > 100) { u2 = 100; }
                var e2 = (3 * u2 * u2 * 100 - 2 * u2 * u2 * u2) / 10000;
                var wx2 = 5 + (320 * e2) / 100;
                drawGoldPaint(wx2, false);
                drawStarFront(wx2, false);
            }
            var wantWish = (t >= 20 && t < 74);
            if (wantWish != _evtWish) {
                _evtWish = wantWish;
            }
        } else if (_evtMode == 2) {
            if (!_evtSlideDone) {
                drawHourSlide(t);
                if (t >= 56) {
                    _evtSlideDone = true;
                }
            }
            if (t >= 50) {
                // Redesenha apenas a camada pequena _sec (90x90) para o anel de sonar.
                drawSecLayer(sec);
            }
        }
    }

    // Modo Ouro Vice (Exemplo 3): paintIn=true pinta os digitos inteiros de ouro da esq->dir;
    // paintIn=false devolve os digitos ao tema da esq->dir pela mesma cortina diagonal.
    private function drawGoldPaint(wx as Number, paintIn as Boolean) as Void {
        var dc = layerDc(_fxL);
        if (dc == null) {
            return;
        }
        var digits = _theme ? halDigits() : (_scene >= 2 ? fxDigits() : _time);
        var chars = _evtNewTime.toCharArray();
        var w = 0;
        var bmps = [] as Array<WatchUi.BitmapResource>;
        for (var i = 0; i < chars.size(); i++) {
            var ch = chars[i];
            var idx = ch == ':' ? 10 : ch.toNumber() - 48;
            var bmp = digits[idx];
            bmps.add(bmp);
            w += bmp.getWidth() - 8;
        }
        var x0 = 160 - w / 2;
        // Climax 100% dourado (paintIn com wx >= 350): desenha direto _evtGold sem clip!
        if (paintIn && wx >= 350 && _evtGold.size() == bmps.size()) {
            var gx0 = x0;
            for (var i = 0; i < _evtGold.size(); i++) {
                dc.drawBitmap(gx0, 70 - _evtGold[i].getHeight() / 2, _evtGold[i]);
                gx0 += _evtGold[i].getWidth() - 8;
            }
            return;
        }
        // Desenha base normal do tema
        var x = x0;
        for (var i = 0; i < bmps.size(); i++) {
            dc.drawBitmap(x, 70 - bmps[i].getHeight() / 2, bmps[i]);
            x += bmps[i].getWidth() - 8;
        }
        if (_evtGold.size() != bmps.size()) {
            return;
        }
        // 11 fatias diagonais de 10 px pintando (ou despintando) os digitos em ouro
        var y0 = 15;
        for (var bi = 0; bi < 11; bi++) {
            var bx = wx - bi * 3;
            var yy = y0 + bi * 10;
            var cx0 = paintIn ? 0 : bx;
            var cx1 = paintIn ? bx : 320;
            if (cx0 < 0) { cx0 = 0; }
            if (cx1 > 320) { cx1 = 320; }
            var cw = cx1 - cx0;
            if (cw > 0) {
                dc.setClip(cx0, yy, cw, 10);
                var gx = x0;
                for (var i = 0; i < _evtGold.size(); i++) {
                    dc.drawBitmap(gx, 70 - _evtGold[i].getHeight() / 2, _evtGold[i]);
                    gx += _evtGold[i].getWidth() - 8;
                }
            }
        }
        dc.clearClip();
    }

    // Estrelas sincronizadas exatamente na mesma coordenada X (wx) da cortina dourada!
    private function drawStarFront(wx as Number, paintIn as Boolean) as Void {
        var mask = 0;
        // Coordenadas X das 5 estrelas relativas a _fxL (locX = 35): 128-35=93, 152-35=117, 176-35=141, 200-35=165, 224-35=189
        var sxs = [93, 117, 141, 165, 189];
        for (var i = 0; i < 5; i++) {
            var isGold = paintIn ? (wx >= sxs[i]) : (wx < sxs[i]);
            if (isGold) {
                mask = mask | (1 << i);
            }
        }
        if (mask == _evtStarMask) {
            return;
        }
        _evtStarMask = mask;
        var dc = layerDc(_starL);
        if (dc == null) {
            return;
        }
        var am = ActivityMonitor.getInfo();
        var stress = stressNow(am);
        var lit = 1 + stress / 25;
        if (lit > 5) { lit = 5; }
        for (var i = 0; i < 5; i++) {
            var cx = 18 + i * 24;
            var cy = 18;
            if ((mask & (1 << i)) != 0) {
                drawGoldStar(dc, cx, cy, 10);
            } else {
                var on = i < lit;
                if (_theme) {
                    drawSkull(dc, cx, cy, on, false);
                } else if (_scene >= 2) {
                    drawFxIcon(dc, cx, cy, on, false);
                } else {
                    drawStar(dc, cx, cy, 9, on, false);
                }
            }
        }
    }

    private function drawGoldStar(dc as Graphics.Dc, cx as Number, cy as Number, r as Number) as Void {
        var pts = [] as Array<[Numeric, Numeric]>;
        for (var i = 0; i < 10; i++) {
            var a = -Math.PI / 2 + i * Math.PI / 5;
            var rr = i % 2 == 1 ? r * 0.45 : r;
            pts.add([cx + rr * Math.cos(a), cy + rr * Math.sin(a)]);
        }
        dc.setColor(0xFFD746, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = 0; i < 10; i++) {
            var p = pts[i];
            var q = pts[(i + 1) % 10];
            dc.drawLine(p[0], p[1], q[0], q[1]);
        }
        dc.setPenWidth(1);
    }

    private function drawTinyGoldStar(dc as Graphics.Dc, cx as Number, cy as Number, r as Number) as Void {
        var pts = [] as Array<[Numeric, Numeric]>;
        for (var i = 0; i < 10; i++) {
            var a = -Math.PI / 2 + i * Math.PI / 5;
            var rr = i % 2 == 1 ? r * 0.45 : r;
            pts.add([cx + rr * Math.cos(a), cy + rr * Math.sin(a)]);
        }
        dc.setColor(0xFFD746, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
    }

    // Opcao 3 (troca de hora): rolete de odometro real (114 px de curso p/ digitos de 109 px = zero sobreposicao, reutiliza _fxL).
    private function drawHourSlide(t as Number) as Void {
        var dc = layerDc(_fxL);
        if (dc == null) {
            return;
        }
        var digits = _theme ? halDigits() : (_scene >= 2 ? fxDigits() : _time);
        var nChars = _evtNewTime.toCharArray();
        var oChars = _evtOldTime.toCharArray();
        var w = 0;
        var nBmps = [] as Array<WatchUi.BitmapResource>;
        for (var i = 0; i < nChars.size(); i++) {
            var ch = nChars[i];
            var idx = ch == ':' ? 10 : ch.toNumber() - 48;
            var bmp = digits[idx];
            nBmps.add(bmp);
            w += bmp.getWidth() - 8;
        }
        // Centro relativo a _fxL (35, 92): cx = 195 - 35 = 160, cy = 162 - 92 = 70
        var x = 160 - w / 2;
        var delays = [0, 7, 12, 14, 21];
        // Janela de recorte exata para digito de 109 px (y 14..128)
        dc.setClip(0, 14, 320, 114);
        for (var i = 0; i < nBmps.size(); i++) {
            var bmp = nBmps[i];
            var cy = 70 - bmp.getHeight() / 2;
            var changed = (i != 2) && (oChars.size() != nChars.size() || oChars[i] != nChars[i]);
            if (!changed) {
                dc.drawBitmap(x, cy, bmp);
            } else {
                var dt = t - delays[i];
                if (dt <= 0) {
                    if (oChars.size() == nChars.size()) {
                        var och = oChars[i];
                        var oidx = och == ':' ? 10 : och.toNumber() - 48;
                        dc.drawBitmap(x, cy, digits[oidx]);
                    }
                } else if (dt < 34) {
                    // Antigo sobe 114 px saindo inteiro pela borda superior; novo sobe de +114 px ate -3 px e assenta em 0.
                    if (dt < 26 && oChars.size() == nChars.size()) {
                        var och2 = oChars[i];
                        var oidx2 = och2 == ':' ? 10 : och2.toNumber() - 48;
                        var dyOld = -(114 * dt) / 26;
                        dc.drawBitmap(x, cy + dyOld, digits[oidx2]);
                    }
                    var dyNew = dt < 26 ? (114 - (117 * dt) / 26) : (-3 + (3 * (dt - 26)) / 8);
                    dc.drawBitmap(x, cy + dyNew, bmp);
                } else {
                    dc.drawBitmap(x, cy, bmp);
                }
            }
            x += bmp.getWidth() - 8;
        }
        dc.clearClip();
    }

    // Anel duplo de sonar expandindo no minimapa (_sec, 90x90) quando os digitos travam na troca de hora.
    private function drawSonarRing(dc as Graphics.Dc, cx as Number, cy as Number, t as Number) as Void {
        if (t < 52 || t > 98) {
            return;
        }
        var p = (t - 52) * 100 / 46; // 0..100
        var r1 = 16 + (26 * p) / 100;
        var pw1 = p < 55 ? 3 : (p < 82 ? 2 : 1);
        var col1 = pc(0x8DFF9E, 0xFF9A2E, FX_ACC);
        dc.setColor(col1, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pw1);
        dc.drawCircle(cx, cy, r1);
        if (p >= 15 && p <= 92) {
            var p2 = (p - 15) * 100 / 77;
            var r2 = 14 + (24 * p2) / 100;
            var pw2 = p2 < 65 ? 2 : 1;
            var col2 = pc(PINK, 0xFFD27A, FX_LINE);
            dc.setColor(col2, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(pw2);
            dc.drawCircle(cx, cy, r2);
        }
        dc.setPenWidth(1);
    }

    private function nz(v as Number?) as String {
        return v == null ? "-" : v.toString();
    }

    private function resetKeys() as Void {
        _hudKey = "";
        _hrKey = "";
        _starKey = "";
        _ageKey = "";
        _dataKey = "";
        _fxKey = "";
        _tapeKey = "";
    }

    private function smallLayers() as Array<WatchUi.Layer> {
        var out = [] as Array<WatchUi.Layer>;
        var ls = [_sec, _hrL, _starL, _ageL];
        for (var i = 0; i < ls.size(); i++) {
            var l = ls[i];
            if (l != null) {
                out.add(l);
            }
        }
        return out;
    }

    private function showSmall(on as Boolean) as Void {
        var ls = smallLayers();
        for (var i = 0; i < ls.size(); i++) {
            ls[i].setVisible(on);
        }
        var fl = _fxL;
        if (fl != null) {
            fl.setVisible(on);
        }
    }

    // Limpa a camada (transparente) so se o conteudo mudou; devolve o Dc ou null.
    private function layerDc(l as WatchUi.Layer?) as Graphics.Dc? {
        if (l == null) {
            return null;
        }
        var dc = l.getDc();
        if (dc != null) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.clear();
        }
        return dc;
    }

    // Frequencia cardiaca, estrelas de estresse e baloes: cada um na sua camada.
    private function drawSmallLayers(sec as Number) as Void {
        var hr = Activity.getActivityInfo();
        var hrVal = hr != null && hr.currentHeartRate != null ? (hr.currentHeartRate as Number).toString() : "--";
        var style = prop("HudStyle", 0);
        var k = hrVal + style + _scene;
        if (!k.equals(_hrKey)) {
            _hrKey = k;
            var l = _hrL;
            if (l != null) {
                if (style == 1) {
                    l.setLocation(84 + _ox, 324 + _ox);
                } else {
                    l.setLocation(74 + _ox, 276 + _ox);
                }
            }
            var dc = layerDc(l);
            if (dc != null) {
                if (style == 1) {
                    icoHeart(dc, 12, 14, pc(PINK, 0xFF4A1A, FX_HEART));
                    outText(dc, 24, 14, _fTape, hrVal, 0xFFFFFF, Graphics.TEXT_JUSTIFY_LEFT);
                } else {
                    icoHeart(dc, 12, 16, pc(PINK, 0xFF4A1A, FX_HEART));
                    outText(dc, 25, 16, _fHr, hrVal, 0xFFFFFF, Graphics.TEXT_JUSTIFY_LEFT);
                }
            }
        }
        var am = ActivityMonitor.getInfo();
        var stress = stressNow(am);
        var blink = stress >= 75 && sec % 2 == 0;
        k = (1 + stress / 25).toString() + blink + _scene;
        if (!(_evtMode == 1 && _evtStarMask != 0) && !k.equals(_starKey)) {
            _starKey = k;
            var l = _starL;
            var dc = layerDc(l);
            if (dc != null && l != null) {
                drawStarsAt(dc, stress, sec, 128 - 110, 87 - 69);
            }
        }
        if (_scene >= 4) {
            k = (sec % 4).toString();
            if (!k.equals(_ageKey)) {
                _ageKey = k;
                var dc = layerDc(_ageL);
                if (dc != null) {
                    drawAgeAt(dc, sec, -288, -218);
                }
            }
        } else if (!_ageKey.equals("x")) {
            _ageKey = "x";
            layerDc(_ageL);
        }
    }

    // Tudo o que muda o desenho da camada grande; se nada mudou, ela nao e redesenhada.
    // Passos, calorias, bateria e distancia entram no maximo a cada 5 s.
    private function hudKey(timeStr as String) as String {
        if (_dataKey.equals("") || _awakeTicks % 5 == 0) {
            var am = ActivityMonitor.getInfo();
            var dist = am.distance != null ? (am.distance as Number) / 10000 : 0;
            _dataKey = nz(am.steps) + "|" + nz(am.calories) + "|" + System.getSystemStats().battery.toNumber() + "|" + dist;
        }
        return timeStr + "|" + _dataKey + "|" + (_awakeTicks < 6 ? 1 : 0) + "|" + prop("HudStyle", 0) + "|" + _scene + "|" + _hot + "|" + (_evtMode != 0 ? 1 : 0) + "|" + (_evtWish ? 1 : 0);
    }

    private function secPill(dc as Graphics.Dc, cx as Number, cy as Number, sec as Number, col as Number) as Void {
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - 11, cy - 8, 23, 16, 8);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(cx - 11, cy - 8, 23, 16, 8);
        dc.setPenWidth(1);
        var fl = _fSmall;
        if (fl != null) {
            dc.drawText(cx, cy, fl, sec.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // F2: mesmo centro (mapinha + segundos), dados laterais no estilo FUEL/NOS
    private function drawHudSpeedo(dc as Graphics.Dc, sec as Number, stress as Number, hrVal as String, kcal as Number, bat as Number) as Void {
        drawMap(dc, 195, 320, sec, stress);
        var bbc = stress >= 75 ? 0xFF3B30 : pc(0x55E06E, 0xFF9A2E, FX_BB);
        var btc = pc(0x4CC3FF, 0xFFD27A, FX_BAT);
        outText(dc, 88, 280, _fSmall, "FUEL", bbc, Graphics.TEXT_JUSTIFY_CENTER);
        drawMiniBar(dc, 68, 288, _cBB, bbc);
        outText(dc, 88, 308, _fTape, _cBB.toString(), bbc, Graphics.TEXT_JUSTIFY_CENTER);
        outText(dc, 302, 280, _fSmall, "NOS", btc, Graphics.TEXT_JUSTIFY_CENTER);
        drawMiniBar(dc, 282, 288, bat, btc);
        outText(dc, 302, 308, _fTape, bat.toString() + "%", btc, Graphics.TEXT_JUSTIFY_CENTER);
        icoFlame(dc, 262, 338);
        outText(dc, 272, 338, _fTape, formatThousands(kcal), 0xFFFFFF, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawMiniBar(dc as Graphics.Dc, x as Number, y as Number, pct as Number, col as Number) as Void {
        var p = pct < 0 ? 0 : (pct > 100 ? 100 : pct);
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 2, y - 2, 44, 12);
        dc.setColor(0x222233, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, 40, 8);
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, 40 * p / 100, 8);
    }

    private function arcCap(dc as Graphics.Dc, deg as Number, rad as Number) as Void {
        var t = Math.toRadians(deg);
        dc.fillCircle(195 + (176 * Math.cos(t)).toNumber(), 195 - (176 * Math.sin(t)).toNumber(), rad);
    }

    private function curvedBar(dc as Graphics.Dc, a0 as Number, a1 as Number, pct as Number, col as Number, dim as Number, ccw as Boolean) as Void {
        var p = pct < 0 ? 0 : (pct > 100 ? 100 : pct);
        dc.setPenWidth(9);
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(195, 195, 176, Graphics.ARC_COUNTER_CLOCKWISE, a0, a1);
        arcCap(dc, a0, 4);
        arcCap(dc, a1, 4);
        dc.setPenWidth(5);
        dc.setColor(dim, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(195, 195, 176, Graphics.ARC_COUNTER_CLOCKWISE, a0, a1);
        arcCap(dc, a0, 2);
        arcCap(dc, a1, 2);
        var span = (a1 - a0) * p / 100;
        if (span > 0) {
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            if (ccw) {
                dc.drawArc(195, 195, 176, Graphics.ARC_COUNTER_CLOCKWISE, a0, a0 + span);
                arcCap(dc, a0, 2);
                arcCap(dc, a0 + span, 2);
            } else {
                dc.drawArc(195, 195, 176, Graphics.ARC_CLOCKWISE, a1, a1 - span);
                arcCap(dc, a1, 2);
                arcCap(dc, a1 - span, 2);
            }
        }
        dc.setPenWidth(1);
    }

    // H2: mapa + barras curvas na borda
    private function drawHudBars(dc as Graphics.Dc, sec as Number, stress as Number, hrVal as String, kcal as Number, bat as Number) as Void {
        drawMap(dc, 195, 320, sec, stress);
        var bbc = stress >= 75 ? 0xFF3B30 : pc(0x55E06E, 0xFF9A2E, FX_BB);
        var btc = pc(0x4CC3FF, 0xFFD27A, FX_BAT);
        curvedBar(dc, 226, 250, _cBB, bbc, 0x14301C, true);
        curvedBar(dc, 290, 314, bat, btc, 0x12283A, false);
        icoBolt(dc, 102, 324, bbc);
        outText(dc, 113, 324, _fTape, _cBB.toString(), bbc, Graphics.TEXT_JUSTIFY_LEFT);
        var rx = 306;
        var ks = formatThousands(kcal);
        var bs = bat.toString() + "%";
        var fh = _fHr;
        var ft = _fTape;
        var kw = fh != null ? dc.getTextWidthInPixels(ks, fh) : 30;
        var bw = ft != null ? dc.getTextWidthInPixels(bs, ft) : 30;
        icoFlame(dc, rx - kw - 10, 292);
        outText(dc, rx, 292, fh, ks, 0xFFFFFF, Graphics.TEXT_JUSTIFY_RIGHT);
        icoBat(dc, rx - bw - 21, 324, btc);
        outText(dc, rx, 324, ft, bs, btc, Graphics.TEXT_JUSTIFY_RIGHT);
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

    private function drawSkull(dc as Graphics.Dc, cx as Number, cy as Number, lit as Boolean, dim as Boolean) as Void {
        var col = lit ? (dim ? 0xB88A6C : 0xF4E8D8) : 0x4A2E1E;
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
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
    private function drawFxIcon(dc as Graphics.Dc, x as Number, y as Number, on as Boolean, dim as Boolean) as Void {
        var off = 0x34344C;
        if (_scene == 2) {
            dc.setColor(on ? (dim ? 0xAA1C24 : 0xFF3B3B) : 0x3A2A2A, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + 1, 7);
            dc.setColor(on ? (dim ? 0xB89024 : 0xFFD23F) : 0x4A4030, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 2, y - 8, 5, 3);
            if (on && !dim) {
                dc.setColor(0xFFB0B0, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x - 2, y - 1, 2);
            }
            return;
        }
        var pts = [] as Array<[Numeric, Numeric]>;
        for (var i = 0; i < 8; i++) {
            var a = i * Math.PI / 4;
            var r = i % 2 == 1 ? (_scene == 3 ? 2.5 : 2.2) : 8;
            pts.add([x + r * Math.cos(a), y + r * Math.sin(a)]);
        }
        dc.setColor(on ? (dim ? 0xB0861C : 0xFFD23F) : off, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
        if (on && !dim && _scene >= 4) {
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
    // Baloes dourados com a idade; bitmaps carregados uma vez so.
    private function drawAgeAt(dc as Graphics.Dc, sec as Number, ox as Number, oy as Number) as Void {
        var a = age();
        if (a <= 0) {
            return;
        }
        var s = a.toString();
        if (_ageBmp.size() == 0) {
            var ids = [Rez.Drawables.Age0, Rez.Drawables.Age1, Rez.Drawables.Age2, Rez.Drawables.Age3, Rez.Drawables.Age4,
                       Rez.Drawables.Age5, Rez.Drawables.Age6, Rez.Drawables.Age7, Rez.Drawables.Age8, Rez.Drawables.Age9];
            for (var i = 0; i < s.length() && i < 2; i++) {
                _ageBmp.add(WatchUi.loadResource(ids[s.toCharArray()[i].toNumber() - 48]) as WatchUi.BitmapResource);
            }
        }
        var pos = [[318, 262], [348, 254]];
        var bobs = [0, 1, 3, 1];
        for (var i = 0; i < _ageBmp.size(); i++) {
            var bob = bobs[(sec + i * 2) % 4];
            var x = pos[i][0] + ox;
            var y = pos[i][1] + oy + bob;
            dc.setColor(0xC8C8D2, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x, y + 28, x - 1, y + 44);
            dc.drawBitmap(x - 25, y - 31, _ageBmp[i]);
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
        var rot = _tapeRot;
        var wish = _evtWish;
        var showTxt = wish ? ((_evtNewTime.equals("13:37") ? "ELITE · " : "HORA IGUAL · ") + _evtNewTime) : text;
        var key = showTxt + "|" + _scene.toString() + "|" + (wish ? 1 : 0);
        if (rot != null && key.equals(_tapeKey)) {
            dc.drawBitmap(85, 204, rot);
            return;
        }
        var bd = tb.getDc();
        bd.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        bd.clear();
        // sombra
        bd.setColor(tc(INK, 0x000000), Graphics.COLOR_TRANSPARENT);
        bd.fillRectangle(8, 8, 184, 32);
        // borda escura + faixa rosa (ou selo dourado nas horas iguais) + filete interno fino
        bd.fillRectangle(4, 3, 186, 33);
        bd.setColor(wish ? 0x200C3A : pc(PINK, 0x1E0C02, FX_TAPE), Graphics.COLOR_TRANSPARENT);
        bd.fillRectangle(7, 6, 180, 27);
        bd.setColor(wish ? 0xFFD23F : pc(0xFFD6EA, 0xFF7A10, FX_LINE), Graphics.COLOR_TRANSPARENT);
        bd.setPenWidth(1);
        bd.drawRectangle(9, 8, 176, 23);
        if (wish) {
            drawTinyGoldStar(bd, 21, 19, 5);
            drawTinyGoldStar(bd, 173, 19, 5);
        }
        bd.setColor(wish ? 0xFFE26E : pc(Graphics.COLOR_WHITE, 0xFFB347, FX_TXT), Graphics.COLOR_TRANSPARENT);
        bd.drawText(97, 19, ft, showTxt, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var xf = new Graphics.AffineTransform();
        xf.rotate(-0.06);
        xf.translate(-98.0, -21.0);
        if (rot != null) {
            var rd = rot.getDc();
            rd.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
            rd.clear();
            rd.drawBitmap2(110, 30, tb, {:transform => xf, :filterMode => Graphics.FILTER_MODE_BILINEAR});
            _tapeKey = key;
            dc.drawBitmap(85, 204, rot);
        } else {
            dc.drawBitmap2(195, 234, tb, {:transform => xf, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        }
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
        drawStarsAt(dc, stress, sec, 128, 87);
    }

    private function drawStarsAt(dc as Graphics.Dc, stress as Number, sec as Number, x0 as Number, y0 as Number) as Void {
        var lit = 1 + stress / 25;
        if (lit > 5) { lit = 5; }
        // Pulso suave de tom/brilho no estresse alto (nunca apaga todas as estrelas de golpe).
        var dim = stress >= 75 && sec % 2 == 0;
        for (var i = 0; i < 5; i++) {
            var on = i < lit;
            if (_theme) {
                drawSkull(dc, x0 + i * 24, y0, on, on && dim);
            } else if (_scene >= 2) {
                drawFxIcon(dc, x0 + i * 24, y0, on, on && dim);
            } else {
                drawStar(dc, x0 + i * 24, y0, 9, on, on && dim);
            }
        }
    }

    private function drawStar(dc as Graphics.Dc, cx as Number, cy as Number, r as Number, filled as Boolean, dim as Boolean) as Void {
        var pts = [] as Array<[Numeric, Numeric]>;
        for (var i = 0; i < 10; i++) {
            var a = -Math.PI / 2 + i * Math.PI / 5;
            var rr = i % 2 == 1 ? r * 0.45 : r;
            pts.add([cx + rr * Math.cos(a), cy + rr * Math.sin(a)]);
        }
        if (filled) {
            var col = _hot ? (dim ? 0xA81828 : 0xFF3B3B) : tc(Graphics.COLOR_WHITE, 0xFF9A2E);
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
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
        var bb = _cBB;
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

    // Always-on (AMOLED, poucos pixels): contorno da hora em 2 cores do tema, data, skyline e um detalhe do tema.
    // Tudo desloca alguns px por minuto contra burn-in.
    private function drawAod(dc as Graphics.Dc, clock as System.ClockTime, timeStr as String) as Void {
        var sh = (clock.min % 5) * 2 - 4;
        var k = _scene;
        if (k < 0 || k > 5) { k = 0; }
        var tops = [0xC8964A, 0xE07A1E, 0xE8E0D0, 0xE8C46A, 0x5CC8FF, 0xFF9AD0];
        var bots = [0xB0306E, 0x9A3A00, 0xD04848, 0xB0306E, 0x2A62D8, 0xB03080];
        var dims = [0x5A2A5A, 0x5A2C0A, 0x2A4A3A, 0x5A4A2A, 0x23386A, 0x5A2A4A];
        var accs = [0x8A6A2A, 0xA05A10, 0xA03030, 0x9A8040, 0x3A70B0, 0xA04A80];
        var tx = 195 + sh;
        var ty = 178 + sh;
        var f = _fAod;
        if (f != null) {
            // degrade suave: faixas finas de 4 px, cor interpolada de cima para baixo
            var y0 = ty - 46;
            var n = 24;
            for (var b = 0; b < n; b++) {
                dc.setClip(0, y0 + b * 4, 390, 4);
                dc.setColor(mixColor(tops[k], bots[k], b, n - 1), Graphics.COLOR_TRANSPARENT);
                dc.drawText(tx, ty, f, timeStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
            dc.clearClip();
        }
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var ds = DIAS[(info.day_of_week as Number) - 1] + " " + (info.day as Number).toString() + " " + MESES[(info.month as Number) - 1];
        var fs = _fHr;
        if (fs != null) {
            dc.setColor(bots[k], Graphics.COLOR_TRANSPARENT);
            dc.drawText(tx, 246 + sh, fs, ds, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        // skyline em contorno
        var base = 325 + sh;
        var bw = [14, 10, 18, 12, 16, 22, 12, 18, 10, 20, 14, 16];
        var bh = [18, 34, 22, 36, 28, 14, 38, 24, 40, 20, 30, 16];
        var x = 60 + sh;
        dc.setColor(dims[k], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var i = 0; i < bw.size(); i++) {
            var top = base - bh[i];
            dc.drawLine(x, base, x, top);
            dc.drawLine(x, top, x + bw[i], top);
            dc.drawLine(x + bw[i], top, x + bw[i], base);
            dc.drawLine(x + bw[i], base, x + bw[i] + 6, base);
            x += bw[i] + 6;
        }
        // sol/lua no horizonte
        dc.setColor(bots[k], Graphics.COLOR_TRANSPARENT);
        dc.drawArc(195 + sh, base, 22, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        // detalhe do tema, a direita
        var ix = 309 + sh;
        var iy = 289 + sh;
        dc.setColor(accs[k], Graphics.COLOR_TRANSPARENT);
        if (k == 0) {
            dc.drawRectangle(ix - 13, iy - 7, 26, 14);
            var fl = _fSmall;
            if (fl != null) { dc.drawText(ix, iy, fl, "VI", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER); }
        } else if (k == 1) {
            dc.drawCircle(ix, iy - 4, 9);
            dc.drawArc(ix + 4, iy - 7, 8, Graphics.ARC_COUNTER_CLOCKWISE, 90, 270);
        } else if (k == 2) {
            dc.drawLine(ix, iy - 14, ix - 9, iy + 4);
            dc.drawLine(ix - 9, iy + 4, ix + 9, iy + 4);
            dc.drawLine(ix + 9, iy + 4, ix, iy - 14);
            dc.drawLine(ix, iy + 4, ix, iy + 9);
        } else if (k == 3) {
            for (var a = 0; a < 8; a++) {
                var r = Math.toRadians(a * 45);
                dc.drawLine(ix + (4 * Math.cos(r)).toNumber(), iy - 4 + (4 * Math.sin(r)).toNumber(), ix + (11 * Math.cos(r)).toNumber(), iy - 4 + (11 * Math.sin(r)).toNumber());
            }
        } else {
            dc.drawEllipse(ix, iy - 6, 7, 9);
            dc.drawLine(ix, iy + 3, ix - 2, iy + 12);
        }
    }

    private function mixColor(a as Number, b as Number, i as Number, n as Number) as Number {
        var r = ((a >> 16) & 0xFF) + (((b >> 16) & 0xFF) - ((a >> 16) & 0xFF)) * i / n;
        var g = ((a >> 8) & 0xFF) + (((b >> 8) & 0xFF) - ((a >> 8) & 0xFF)) * i / n;
        var bl = (a & 0xFF) + ((b & 0xFF) - (a & 0xFF)) * i / n;
        return (r << 16) | (g << 8) | bl;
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
