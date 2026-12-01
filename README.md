<p align="center">
  <img src="docs/loja/banner-vice-neon-vi.svg" alt="Vice Neon VI — Mostrador animado para Garmin vívoactive 6" width="100%" />
</p>

<p align="center">
  <a href="#-galeria-da-loja-v14"><strong>Galeria</strong></a> &nbsp;·&nbsp;
  <a href="#-temas-e-modo-estresse"><strong>Temas & Estresse</strong></a> &nbsp;·&nbsp;
  <a href="#-arquitetura-técnica"><strong>Arquitetura</strong></a> &nbsp;·&nbsp;
  <a href="#-configurações-no-connect-iq"><strong>Configurações</strong></a> &nbsp;·&nbsp;
  <a href="#-ambiente-build-e-pipeline"><strong>Build & Pipeline</strong></a>
</p>

> Mostrador animado Connect IQ feito em **Monkey C** para o **Garmin vívoactive 6** (`vivoactive6` · 390×390 AMOLED). Combina animação fluida a 10 fps, HUD inspirado em jogos de mundo aberto, 6 cenas sazonais automáticas e modo estresse reativo — tudo desenhado em 7 camadas independentes para não drenar a bateria nem engasgar nos tiques de 1 segundo.

---

## 📸 Galeria da loja (v14)

<p align="center">
  <img src="docs/loja/capa-500x500.jpg" alt="Capa oficial da loja v14" width="260" />
</p>

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/loja/1-costa-neon.jpg" alt="Vice Neon — tema diário" width="230" /><br/>
      <strong>Vice Neon</strong><br/>
      <sub>Tema diário · Pôr do sol & minimapa dia/noite</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/2-modo-estresse.jpg" alt="Modo Estresse" width="230" /><br/>
      <strong>Modo Estresse (≥ 75)</strong><br/>
      <sub>Estrelas vermelhas, item no mapa e sirene</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/3-natal.jpg" alt="Tema Natal" width="230" /><br/>
      <strong>Natal</strong><br/>
      <sub>24 e 25/12 · Neve, trenó e bolas natalinas</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/loja/4-reveillon.jpg" alt="Tema Réveillon" width="230" /><br/>
      <strong>Réveillon</strong><br/>
      <sub>31/12 e 01/01 · Fogos e bolhas de champanhe</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/5-aniversario.jpg" alt="Tema Aniversário" width="230" /><br/>
      <strong>Aniversário</strong><br/>
      <sub>Cor pelo perfil Garmin + balões com a idade</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/loja/6-terror.jpg" alt="Tema Terror" width="230" /><br/>
      <strong>Terror</strong><br/>
      <sub>Sexta-feira 13 e 31/10 · Caveiras e sangue</sub>
    </td>
  </tr>
</table>

---

## ✨ Destaques

| Área | O que entrega |
| --- | --- |
| **HUD estilo mundo aberto** | Passos no topo como saldo (`$`), nível de estresse em 5 ícones, faixa inclinada com data + temperatura e minimapa 3D redondo (dia/noite) com arco de segundos e distância diária em km. |
| **Dois layouts de dados** | **Mapa + FUEL/NOS** (barras compactas para Body Battery e bateria) ou **Mapa + barras curvas** (arcos laterais seguindo a borda da tela). |
| **Modo Estresse reativo (≥ 75)** | Estrelas piscam em vermelho, um elemento temático passa a rondar o minimapa e um efeito discreto anima atrás do HUD. |
| **Always-On Display (AOD)** | Hora em contorno com degradê vertical na paleta do tema ativo, silhueta de skyline e deslocamento automático de pixels a cada minuto contra burn-in na AMOLED. |
| **Easter egg** | Às `13:37`, a hora assume o destaque verde neon `FONT_NUMBER_HOT`. |

---

## 🎭 Temas e Modo Estresse

| ID | Tema | Ativação automática | Loop (`.mmm`) | Item no minimapa (estresse ≥ 75) | Efeito de fundo (`_fxL`) |
| :---: | --- | --- | --- | --- | --- |
| `0` | **Vice Neon** | Todos os dias | `costaloop` | Viatura piscando | Luz de sirene atrás do prédio |
| `1` | **Terror** | Sexta-feira 13 e 31/10 | `f13loop` | Fantasma | Filetes de sangue na borda superior |
| `2` | **Natal** | 24 e 25/12 | `natalloop` | Trenó com rena | Flocos de gelo nos cantos superiores |
| `3` | **Réveillon** | 31/12 e 01/01 | `revloop` | Taça de champanhe | Bolhas subindo atrás do HUD |
| `4` / `5` | **Aniversário** | Data configurada (padrão `02/07`) | `nivmloop` / `nivfloop` | Caixa de presente | Cera de vela escorrendo no topo |

---

## ⚙️ Arquitetura técnica

### Pilha de renderização em 7 camadas (`source/CostaView.mc`)

Para manter a animação de fundo rodando lisa a **10 fps** sem repintar 390×390 pixels a cada segundo, o mostrador separa o desenho por frequência de atualização:

```mermaid
graph BT
  L1["1 · _anim (WatchUi.AnimationLayer · 390×390)<br/>Loop .mmm de 10 s a 10 fps reiniciado por CostaAnimDelegate"]
  L2["2 · _fxL (Layer · 320×150)<br/>Efeito discreto do modo estresse · 1 Hz só quando estresse ≥ 75"]
  L3["3 · _hud (Layer · 390×390)<br/>Hora, passos, faixa inclinada, minimapa e barras · redraw só quando hudKey muda"]
  L4["4 · Camadas leves de alta frequência<br/>_sec (90×90 · 1 Hz) · _hrL (90×34) · _starL (134×36) · _ageL (92×96)"]

  L1 --> L2 --> L3 --> L4
```

### Decisões de performance e memória

- **Dirty-check no HUD (`hudKey`)**: o layer principal de 390×390 nunca é redesenhado a cada tique de 1 s; passos, calorias, bateria e distância são reavaliados no máximo a cada 5 s (`_awakeTicks % 5 == 0`).
- **Faixa inclinada pré-renderizada (`_tapeBmp` / `_tapeRot`)**: a rotação de `-3,4°` (`AffineTransform.rotate(-0.06)`) é gerada em `Graphics.BufferedBitmap` com filtro bilinear e reutilizada em cache enquanto data, temperatura e cena não mudam.
- **Lazy-loading de recursos por tema**: dígitos sazonais (`_hal`, `_fxd`, `_fxc`), balões da idade (`_ageBmp`), sirene (`_sirR`/`_sirB`) e textura do minimapa (`_map`) só entram na RAM quando o tema ou estado correspondente fica ativo.
- **Permissões mínimas (`manifest.xml`)**: requer apenas `SensorHistory` (Body Battery) e `UserProfile` (gênero e ano de nascimento para o tema de aniversário), com `minApiLevel="5.0.0"`.

### Estrutura do repositório

| Caminho | Responsabilidade |
| --- | --- |
| `source/CostaView.mc` | Núcleo completo do mostrador (camadas, HUD, temas, estresse e AOD) |
| `source/PainelApp.mc` | `Application.AppBase` — instancia `CostaView` e propaga `onSettingsChanged()` |
| `resources/animations/` | Loops `.mmm` compilados via `monkeym` para `vivoactive6` |
| `resources/drawables/` | Dígitos bitmap por tema, minimapas (`map_0..6`), sirene e balões (`age_0..9`) |
| `resources/settings/` | `properties.xml` (valores padrão) e `settings.xml` (interface no Connect IQ) |
| `resources/strings/strings.xml` | Textos do app em português |
| `tools/gen_assets.py` | Gera dígitos e fontes bitmap a partir de Anton e Barlow Condensed (`tools/fonts/`) |
| `tools/anim/*.gif` | GIFs-fonte dos 6 loops de 10 s |
| `docs/loja/` | Banner, capa 500×500 e 6 telas finais para a Connect IQ Store |

---

## 🎛️ Configurações no Connect IQ

<details>
<summary><strong>Ver todas as propriedades configuráveis no celular</strong></summary>

| Propriedade | Tipo | Padrão | Descrição |
| --- | --- | :---: | --- |
| `SpecialDates` | `boolean` | `true` | Liga/desliga temas de Natal, Réveillon e Aniversário |
| `BirthDay` | `number` | `2` | Dia do aniversário (1–31) |
| `BirthMonth` | `number` | `7` | Mês do aniversário (1–12) |
| `HudStyle` | `number` | `1` | `1` = Mapa + FUEL/NOS · `0` = Mapa + barras curvas |
| `PreviewScene` | `number` | `-1` | `-1` = automático · `0`–`5` = força um tema para prévia |
| `ForceStress` | `boolean` | `false` | Força estresse em 90 para testar o modo estresse |

</details>

---

## 🛠️ Ambiente, build e pipeline

<details>
<summary><strong>Requisitos e comandos de build, simulador, export e monkeym</strong></summary>

### Requisitos no Mac
- Connect IQ SDK 9.3.0 (`~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg`)
- `ciqkit` em `~/.local/bin/ciqkit` e `simshot` em `~/.local/bin/simshot`
- Developer key em `~/.garmin/developer_key.der` (**nunca commitar**)

### Build, simulador e pacote da loja
```sh
# Build estrito (typecheck 3)
~/.local/bin/ciqkit build vivoactive6

# Abrir no simulador
~/.local/bin/ciqkit sim launch vivoactive6

# Gerar pacote .iq para envio na Connect IQ Store
~/.local/bin/ciqkit export dist/costa-neon.iq
```

### Converter um GIF em animação `.mmm`
```sh
SDK=$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")
bash "$SDK/bin/monkeym" -v tools/anim/costa_loop.gif -d vivoactive6 -f 10 -c 5 -p 3 -e costaloop -o /tmp/mm_costa/costa_loop.mmm
cp -R /tmp/mm_costa/costa_loop.mmm/ resources/animations/
```

### Checklist antes de gerar versão
- `DEBUG_SCENE = -1` e `DEBUG_KEY = false` em `source/CostaView.mc`
- `PreviewScene = -1` e `ForceStress = false` em `resources/settings/properties.xml`
- Sideload direto no relógio: copie o `.prg` de `bin/` para `GARMIN/APPS` via OpenMTP

</details>
